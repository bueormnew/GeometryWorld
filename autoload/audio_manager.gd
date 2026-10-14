## Manages music and SFX playback with crossfading.
## Uses two AudioStreamPlayer nodes for music crossfading and a pool for SFX.
## Routes music through Music bus and SFX through SFX bus.
extends Node

# --- Signals ---

## Emitted when the music track changes. Provides the track name (filename without extension).
signal music_changed(track_name: String)

# --- Constants ---

const CROSSFADE_DURATION: float = 1.0
const MUSIC_BUS_NAME: String = "Music"
const SFX_BUS_NAME: String = "SFX"
const SFX_BASE_PATH: String = "res://assets/audio/sfx/"
const SFX_POOL_SIZE: int = 8

# --- Private Variables ---

var _music_player_a: AudioStreamPlayer = null
var _music_player_b: AudioStreamPlayer = null
var _active_music_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _crossfade_tween: Tween = null
var _current_track_path: String = ""
var _sfx_cache: Dictionary = {}


# --- Lifecycle ---

func _ready() -> void:
	_setup_music_players()
	_setup_sfx_pool()


# --- Public Functions ---

## Plays a music track from the given resource path.
## Parameters:
##   track_path: String - resource path to the audio file (e.g., "res://assets/audio/music/menu.wav").
##   crossfade: bool - if true, crossfades from current track over 1 second;
##                      if false, stops current immediately and plays new track from start.
func play_music(track_path: String, crossfade: bool = true) -> void:
	if track_path == _current_track_path and _active_music_player and _active_music_player.playing:
		return

	if not ResourceLoader.exists(track_path):
		push_warning("AudioManager: Music file not found at path: " + track_path)
		return

	var stream: AudioStream = load(track_path)
	if stream == null:
		push_warning("AudioManager: Failed to load music stream: " + track_path)
		return
	_current_track_path = track_path

	# Scene transitions must never leave two music tracks audible. The previous
	# crossfade could remain alive while a paused intro overlay was shown.
	# Start every new track cleanly; SFX still retains its independent pool.
	_play_immediately(stream)

	var track_name: String = track_path.get_file().get_basename()
	music_changed.emit(track_name)


## Stops the currently playing music immediately.
func stop_music() -> void:
	_kill_crossfade_tween()

	if _music_player_a.playing:
		_music_player_a.stop()
	if _music_player_b.playing:
		_music_player_b.stop()
	_music_player_a.volume_db = 0.0
	_music_player_b.volume_db = 0.0

	_active_music_player = null
	_current_track_path = ""


## Plays a sound effect by name. Looks for the file at res://assets/audio/sfx/{sfx_name}.wav
## or res://assets/audio/sfx/{sfx_name}.wav.
## Parameters:
##   sfx_name: String - the name of the sound effect (without extension).
func play_sfx(sfx_name: String) -> void:
	var sfx_path: String = _resolve_sfx_path(sfx_name)
	if sfx_path.is_empty():
		push_warning("AudioManager: SFX file not found for: " + sfx_name)
		return

	var stream: AudioStream = _sfx_cache.get(sfx_path)
	if stream == null:
		stream = load(sfx_path)
		_sfx_cache[sfx_path] = stream
	if stream == null:
		push_warning("AudioManager: Failed to load SFX stream: " + sfx_path)
		return

	var player: AudioStreamPlayer = _get_available_sfx_player()
	if player == null:
		push_warning("AudioManager: No available SFX player in pool.")
		return

	player.stream = stream
	player.play()


## Sets the music bus volume from a percentage (0.0 to 100.0).
## Parameters:
##   volume_percent: float - volume level as a percentage.
func set_music_volume(volume_percent: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(MUSIC_BUS_NAME)
	if bus_index == -1:
		push_warning("AudioManager: Music bus not found.")
		return
	AudioServer.set_bus_volume_db(bus_index, _percent_to_db(volume_percent))


## Sets the SFX bus volume from a percentage (0.0 to 100.0).
## Parameters:
##   volume_percent: float - volume level as a percentage.
func set_sfx_volume(volume_percent: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(SFX_BUS_NAME)
	if bus_index == -1:
		push_warning("AudioManager: SFX bus not found.")
		return
	AudioServer.set_bus_volume_db(bus_index, _percent_to_db(volume_percent))


# --- Private Functions ---

## Creates two AudioStreamPlayer nodes for music crossfading.
func _setup_music_players() -> void:
	_music_player_a = AudioStreamPlayer.new()
	_music_player_a.name = "MusicPlayerA"
	_music_player_a.bus = MUSIC_BUS_NAME
	add_child(_music_player_a)
	_music_player_a.finished.connect(_on_music_player_finished.bind(_music_player_a))

	_music_player_b = AudioStreamPlayer.new()
	_music_player_b.name = "MusicPlayerB"
	_music_player_b.bus = MUSIC_BUS_NAME
	add_child(_music_player_b)
	_music_player_b.finished.connect(_on_music_player_finished.bind(_music_player_b))

	_active_music_player = _music_player_a


## Creates a pool of AudioStreamPlayer nodes for overlapping SFX.
func _setup_sfx_pool() -> void:
	for i in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_" + str(i)
		player.bus = SFX_BUS_NAME
		add_child(player)
		_sfx_players.append(player)


## Crossfades from the active music player to the inactive one with a new stream.
func _crossfade_to(new_stream: AudioStream) -> void:
	_kill_crossfade_tween()

	var outgoing: AudioStreamPlayer = _active_music_player
	var incoming: AudioStreamPlayer = _get_inactive_music_player()

	incoming.stream = new_stream
	incoming.volume_db = -80.0
	incoming.play()

	_crossfade_tween = create_tween()
	_crossfade_tween.set_parallel(true)
	_crossfade_tween.tween_property(outgoing, "volume_db", -80.0, CROSSFADE_DURATION)
	_crossfade_tween.tween_property(incoming, "volume_db", 0.0, CROSSFADE_DURATION)
	_crossfade_tween.set_parallel(false)
	_crossfade_tween.tween_callback(_on_crossfade_finished.bind(outgoing))

	_active_music_player = incoming


## Stops current music immediately and plays a new stream from the beginning (no crossfade).
func _play_immediately(stream: AudioStream) -> void:
	_kill_crossfade_tween()

	if _music_player_a.playing:
		_music_player_a.stop()
	if _music_player_b.playing:
		_music_player_b.stop()

	_active_music_player = _music_player_a
	_active_music_player.stream = stream
	_active_music_player.volume_db = 0.0
	_active_music_player.play()


## Returns the music player that is NOT currently active.
func _get_inactive_music_player() -> AudioStreamPlayer:
	if _active_music_player == _music_player_a:
		return _music_player_b
	return _music_player_a


## Called when a crossfade finishes to stop the outgoing player.
func _on_crossfade_finished(outgoing: AudioStreamPlayer) -> void:
	outgoing.stop()
	outgoing.volume_db = 0.0


## Replays the active complete WAV phrase when it ends.  We intentionally use
## this instead of AudioStreamWAV's loop range, which can be empty on imported
## WAV assets and causes silent playback on some Godot versions.
func _on_music_player_finished(player: AudioStreamPlayer) -> void:
	if player == _active_music_player and player.stream != null and not _current_track_path.is_empty():
		player.play()


## Kills any active crossfade tween to prevent conflicts.
func _kill_crossfade_tween() -> void:
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = null


## Resolves an SFX name to a full resource path, checking .wav then .wav.
## Returns an empty string if neither file exists.
func _resolve_sfx_path(sfx_name: String) -> String:
	var wav_path: String = SFX_BASE_PATH + sfx_name + ".wav"
	if ResourceLoader.exists(wav_path):
		return wav_path

	var ogg_path: String = SFX_BASE_PATH + sfx_name + ".ogg"
	if ResourceLoader.exists(ogg_path):
		return ogg_path

	return ""


## Returns the first available (not playing) SFX player from the pool.
## Returns null if all players are currently in use.
func _get_available_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_players:
		if not player.playing:
			return player
	return null


## Converts a percentage (0.0-100.0) to decibels for AudioServer.
## 0% maps to -80 dB (effectively silent), 100% maps to 0 dB.
func _percent_to_db(percent: float) -> float:
	if percent <= 0.0:
		return -80.0
	return linear_to_db(percent / 100.0)
