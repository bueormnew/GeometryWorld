## Manages user configuration preferences (fullscreen, volume settings, character selection).
## Loads and applies settings before any other system needs them.
## Applies defaults on first launch: windowed mode, music 95%, sfx 100%, character boy.
extends Node

# --- Signals ---

## Emitted when any setting value changes. Provides the key name and new value.
signal settings_changed(setting_key: String, value: Variant)

# --- Constants ---

const DEFAULT_SETTINGS: Dictionary = {
	"fullscreen": false,
	"music_volume": 95,
	"sfx_volume": 100,
	"character_gender": "boy",
	"character_selected": false,
}

const VOLUME_MIN: int = 0
const VOLUME_MAX: int = 100
const VOLUME_STEP: int = 5

const MUSIC_BUS_NAME: String = "Music"
const SFX_BUS_NAME: String = "SFX"

# --- Private Variables ---

var _settings: Dictionary = {}


# --- Lifecycle ---

func _ready() -> void:
	_settings = DEFAULT_SETTINGS.duplicate()
	apply_all_settings()


# --- Public Functions ---

## Sets the display mode to fullscreen or windowed.
## Parameters:
##   enabled: bool - true for fullscreen, false for windowed mode.
func set_fullscreen(enabled: bool) -> void:
	_settings["fullscreen"] = enabled
	_apply_fullscreen(enabled)
	_persist_settings()
	settings_changed.emit("fullscreen", enabled)


## Sets the music volume percentage, clamped to 0-100 in increments of 5.
## Parameters:
##   percent: int - desired volume percentage (0 to 100).
func set_music_volume(percent: int) -> void:
	var clamped: int = _clamp_and_snap_volume(percent)
	_settings["music_volume"] = clamped
	_apply_music_volume(clamped)
	_persist_settings()
	settings_changed.emit("music_volume", clamped)


## Sets the sound effects volume percentage, clamped to 0-100 in increments of 5.
## Parameters:
##   percent: int - desired volume percentage (0 to 100).
func set_sfx_volume(percent: int) -> void:
	var clamped: int = _clamp_and_snap_volume(percent)
	_settings["sfx_volume"] = clamped
	_apply_sfx_volume(clamped)
	_persist_settings()
	settings_changed.emit("sfx_volume", clamped)


## Sets the active character gender ("boy" or "girl").
func set_character_gender(gender: String) -> void:
	if gender != "boy" and gender != "girl":
		gender = "boy"
	_settings["character_gender"] = gender
	_persist_settings()
	settings_changed.emit("character_gender", gender)


## Returns the active character gender ("boy" or "girl").
func get_character_gender() -> String:
	if _settings.has("character_gender"):
		return str(_settings["character_gender"])
	return "boy"


## Marks whether the player has performed their initial character selection.
func set_character_selected(selected: bool) -> void:
	_settings["character_selected"] = selected
	_persist_settings()
	settings_changed.emit("character_selected", selected)


## Returns whether the player has chosen their character at least once.
func is_character_selected() -> bool:
	if _settings.has("character_selected"):
		return bool(_settings["character_selected"])
	return false


## Returns the current value of a setting by key.
## Parameters:
##   key: String - the setting key (e.g., "fullscreen", "music_volume", "sfx_volume").
## Returns: the setting value, or null if the key does not exist.
func get_setting(key: String) -> Variant:
	if _settings.has(key):
		return _settings[key]
	return null


## Applies all current settings immediately. Called on game start and when
## loading saved settings.
func apply_all_settings() -> void:
	_apply_fullscreen(_settings["fullscreen"])
	_apply_music_volume(_settings["music_volume"])
	_apply_sfx_volume(_settings["sfx_volume"])


## Loads settings from a dictionary (used by SaveManager when loading save data).
## Parameters:
##   data: Dictionary - settings dictionary with keys matching the settings schema.
func load_from_data(data: Dictionary) -> void:
	if data.has("fullscreen"):
		_settings["fullscreen"] = data["fullscreen"]
	if data.has("music_volume"):
		_settings["music_volume"] = _clamp_and_snap_volume(data["music_volume"])
	if data.has("sfx_volume"):
		_settings["sfx_volume"] = _clamp_and_snap_volume(data["sfx_volume"])
	if data.has("character_gender"):
		_settings["character_gender"] = str(data["character_gender"])
	if data.has("character_selected"):
		_settings["character_selected"] = bool(data["character_selected"])
	apply_all_settings()


## Returns the full settings dictionary for save serialization.
## Returns: Dictionary with keys "fullscreen", "music_volume", "sfx_volume", "character_gender", "character_selected".
func get_all_settings() -> Dictionary:
	return _settings.duplicate()


# --- Private Functions ---

## Clamps a volume value to the valid range and snaps to the nearest increment of 5.
func _clamp_and_snap_volume(value: int) -> int:
	var clamped: int = clampi(value, VOLUME_MIN, VOLUME_MAX)
	# Snap to nearest multiple of VOLUME_STEP
	var snapped_value: int = int(snapped(float(clamped), float(VOLUME_STEP)))
	# Ensure the snapped value stays within bounds
	return clampi(snapped_value, VOLUME_MIN, VOLUME_MAX)


## Applies the fullscreen or windowed display mode via DisplayServer.
func _apply_fullscreen(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## Keeps every setting synchronized and writes it immediately to disk.
func _persist_settings() -> void:
	var root := get_tree().root if get_tree() else null
	if root and root.has_node("SaveManager"):
		var save_manager := root.get_node("SaveManager")
		save_manager.update_save_data("settings", get_all_settings())
		if save_manager.is_node_ready():
			save_manager.save_game()


## Applies the music volume to the Music audio bus.
func _apply_music_volume(percent: int) -> void:
	var bus_index: int = AudioServer.get_bus_index(MUSIC_BUS_NAME)
	if bus_index == -1:
		push_warning("SettingsManager: Music bus not found.")
		return
	AudioServer.set_bus_volume_db(bus_index, _percent_to_db(percent))


## Applies the SFX volume to the SFX audio bus.
func _apply_sfx_volume(percent: int) -> void:
	var bus_index: int = AudioServer.get_bus_index(SFX_BUS_NAME)
	if bus_index == -1:
		push_warning("SettingsManager: SFX bus not found.")
		return
	AudioServer.set_bus_volume_db(bus_index, _percent_to_db(percent))


## Converts a percentage (0-100) to decibels for AudioServer.
## 0% maps to -80 dB (effectively silent), 100% maps to 0 dB.
func _percent_to_db(percent: int) -> float:
	if percent <= 0:
		return -80.0
	return linear_to_db(float(percent) / 100.0)
