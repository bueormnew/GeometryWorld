## Manages global game state and scene transitions.
## Orchestrates all other managers; last to initialize.
## Process mode is ALWAYS so it keeps working when the tree is paused.
extends Node

# --- Signals ---

## Emitted when the game state changes. Provides the new state.
signal game_state_changed(new_state: GameState)

## Emitted when a scene transition begins. Provides the target scene path.
signal scene_transition_started(target_scene: String)

## Emitted when a scene transition completes successfully.
signal scene_transition_completed

# --- Enums ---

## Represents the possible high-level states of the game.
enum GameState { MENU, WORLD_MAP, PLAYING, PAUSED, QUESTION, SUMMARY }

# --- Private Variables ---

## The current game state, initialized to MENU.
var _current_state: GameState = GameState.MENU

## Stores the state before PAUSED or QUESTION so we can restore it.
var _previous_state: GameState = GameState.MENU

## Stores level completion data to pass between scenes during transition.
var level_completion_data: Dictionary = {}


# --- Lifecycle ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# --- Public Functions ---

## Changes the current game state and emits the game_state_changed signal.
## Parameters:
##   new_state: GameState - the state to transition to.
func change_state(new_state: GameState) -> void:
	if new_state == _current_state:
		return

	_previous_state = _current_state
	_current_state = new_state
	game_state_changed.emit(_current_state)


## Transitions to a new scene by path. Emits scene_transition_started before
## the change and scene_transition_completed after success.
## Parameters:
##   scene_path: String - resource path to the target scene (e.g., "res://scenes/levels/egypt.tscn").
func transition_to_scene(scene_path: String) -> void:
	scene_transition_started.emit(scene_path)

	var error: int = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("GameManager: Failed to transition to scene: " + scene_path + " (Error: " + str(error) + ")")
		return

	# Emit completion on the next frame after the scene tree has updated.
	await get_tree().process_frame
	scene_transition_completed.emit()


## Pauses gameplay by pausing the scene tree and changing state to PAUSED.
## Stores the previous state so resume_gameplay can restore it.
func pause_gameplay() -> void:
	if _current_state == GameState.PAUSED:
		return

	_previous_state = _current_state
	get_tree().paused = true
	_current_state = GameState.PAUSED
	game_state_changed.emit(_current_state)


## Resumes gameplay by unpausing the scene tree and restoring the previous state.
## Defaults to PLAYING if the previous state was not a valid resume target.
func resume_gameplay() -> void:
	if _current_state != GameState.PAUSED and _current_state != GameState.QUESTION:
		return

	get_tree().paused = false

	# Restore to PLAYING (the expected state during active gameplay).
	_current_state = GameState.PLAYING
	game_state_changed.emit(_current_state)


## Restarts the current level by getting the level info from LevelManager,
## restarting its music via AudioManager (no crossfade), and reloading the scene.
func restart_current_level() -> void:
	var level_manager: Node = _get_level_manager()
	if level_manager == null:
		push_error("GameManager: LevelManager not found. Cannot restart level.")
		return

	var current_level_id: String = ""
	if level_manager.has_method("get_current_level_id"):
		current_level_id = level_manager.get_current_level_id()
	else:
		push_warning("GameManager: LevelManager.get_current_level_id() not available.")

	# Restart the music for the current level without crossfade.
	var audio_manager: Node = _get_audio_manager()
	if audio_manager and audio_manager.has_method("play_music"):
		# Get music track path from LevelManager if available, otherwise just
		# rely on the scene to set its own music on _ready.
		var music_track: String = _get_level_music_track(level_manager, current_level_id)
		if not music_track.is_empty():
			audio_manager.play_music(music_track, false)

	# Unpause if currently paused so the reload can proceed.
	if get_tree().paused:
		get_tree().paused = false

	# Reload the current scene.
	get_tree().reload_current_scene()
	change_state(GameState.PLAYING)


## Enters the QUESTION state, pausing the tree so physics/enemies stop
## while the question panel is displayed.
func enter_question_state() -> void:
	if _current_state == GameState.QUESTION:
		return

	_previous_state = _current_state
	get_tree().paused = true
	_current_state = GameState.QUESTION
	game_state_changed.emit(_current_state)


## Exits the QUESTION state, unpausing the tree and restoring previous state.
func exit_question_state() -> void:
	if _current_state != GameState.QUESTION:
		return

	get_tree().paused = false
	_current_state = GameState.PLAYING
	game_state_changed.emit(_current_state)


# --- Getters ---

## Returns the current game state.
func get_current_state() -> GameState:
	return _current_state


## Returns the previous game state (before the last transition).
func get_previous_state() -> GameState:
	return _previous_state


# --- Private Functions ---

## Safely retrieves the LevelManager autoload.
func _get_level_manager() -> Node:
	if Engine.has_singleton("LevelManager"):
		return Engine.get_singleton("LevelManager")
	# Fallback: try getting it from the tree root.
	var root: Node = get_tree().root
	if root.has_node("LevelManager"):
		return root.get_node("LevelManager")
	return null


## Safely retrieves the AudioManager autoload.
func _get_audio_manager() -> Node:
	if Engine.has_singleton("AudioManager"):
		return Engine.get_singleton("AudioManager")
	var root: Node = get_tree().root
	if root.has_node("AudioManager"):
		return root.get_node("AudioManager")
	return null


## Attempts to get the music track path for a given level from LevelManager.
## Returns an empty string if not available.
func _get_level_music_track(level_manager: Node, level_id: String) -> String:
	# Check if LevelManager has level data with music info.
	if level_id.is_empty():
		return ""

	# Try accessing LEVEL_SCENES or a music track mapping if available.
	if "LEVEL_MUSIC" in level_manager:
		var music_map: Dictionary = level_manager.LEVEL_MUSIC
		if music_map.has(level_id):
			return music_map[level_id]

	return ""
