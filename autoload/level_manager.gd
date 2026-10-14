## Manages level loading, unlocking, and completion.
## Reads level unlock states from save data on startup.
## Emits signals when levels are started, completed, or unlocked.
extends Node

# --- Signals ---

## Emitted when a level begins loading and is about to start.
signal level_started(level_id: String)

## Emitted when the active level is completed with score data.
signal level_completed(level_id: String, score_data: Dictionary)

## Emitted when a previously locked level becomes unlocked.
signal level_unlocked(level_id: String)

# --- Constants ---

## The ordered sequence of level identifiers from first to last.
const LEVEL_ORDER: Array[String] = [
	"egypt",
	"rome",
	"mexico",
	"china",
	"sydney",
]

## Maps each level_id to its scene file path.
const LEVEL_SCENES: Dictionary = {
	"egypt":  "res://scenes/levels/egypt.tscn",
	"rome":   "res://scenes/levels/rome.tscn",
	"mexico": "res://scenes/levels/mexico.tscn",
	"china":  "res://scenes/levels/china.tscn",
	"sydney": "res://scenes/levels/sydney.tscn",
}

# --- Private Variables ---

## Tracks the currently active level id, or empty string if none.
var _current_level_id: String = ""

## Dictionary mapping level_id -> bool indicating unlock state.
var _unlock_states: Dictionary = {}

## En modo sala, almacena los IDs de los niveles que están activos según las preguntas del profesor.
var _sala_active_level_ids: Array[String] = []

## Indica si LevelManager está operando con niveles de sala de clase.
var _is_in_sala_mode: bool = false


# --- Lifecycle ---

func _ready() -> void:
	_load_unlock_states()


# --- Public Functions ---

## Returns the current active level id.
## Returns: String - the level_id of the active level, or "" if no level is active.
func get_current_level_id() -> String:
	return _current_level_id


## Loads and starts the specified level by changing the scene.
## Emits level_started signal.
## Parameters:
##   level_id: String - the identifier of the level to load (must be in LEVEL_ORDER).
func load_level(level_id: String) -> void:
	if not level_id in LEVEL_SCENES:
		push_error("LevelManager: Unknown level_id '%s'." % level_id)
		return

	if not is_level_unlocked(level_id):
		push_warning("LevelManager: Level '%s' is locked. Cannot load." % level_id)
		return

	_current_level_id = level_id
	level_started.emit(level_id)

	var scene_path: String = LEVEL_SCENES[level_id]
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("LevelManager: Failed to load level scene '%s': %s" % [scene_path, error_string(err)])
		_current_level_id = ""


## Completes the current level with the given score data.
## Emits level_completed, unlocks the next level, and persists via SaveManager.
## Parameters:
##   score_data: Dictionary - performance data (e.g., score, stars, coins, etc.).
func complete_level(score_data: Dictionary) -> void:
	if _current_level_id == "":
		push_warning("LevelManager: No active level to complete.")
		return

	var completed_id: String = _current_level_id
	level_completed.emit(completed_id, score_data)

	# Notificar a NetworkManager para guardar el progreso en MySQL si estamos en modo sala
	if has_node("/root/NetworkManager"):
		var net = get_node("/root/NetworkManager")
		if net.is_in_sala:
			net.send_level_progress(completed_id, score_data)

	# Unlock the next level in sequence
	unlock_next_level(completed_id)

	# Persist completion and unlock states via SaveManager (solo persistir en save local si no es sala)
	if not _is_in_sala_mode:
		_persist_level_completion(completed_id, score_data)


## Checks whether a specific level is unlocked.
## Parameters:
##   level_id: String - the identifier of the level to check.
## Returns: bool - true if the level is unlocked, false otherwise.
func is_level_unlocked(level_id: String) -> bool:
	if _is_in_sala_mode and not _sala_active_level_ids.has(level_id):
		return false
	if _unlock_states.has(level_id):
		return _unlock_states[level_id]
	return false


## Retorna si un nivel está activo y habilitado en la sala actual.
func is_level_active_in_sala(level_id: String) -> bool:
	if not _is_in_sala_mode:
		return true
	return _sala_active_level_ids.has(level_id)


## Returns the next level_id in the sequence after the given one.
## Parameters:
##   current_id: String - the current level identifier.
## Returns: String - the next level_id, or "" if current_id is the final level or not found.
func get_next_level_id(current_id: String) -> String:
	var list := _sala_active_level_ids if _is_in_sala_mode else LEVEL_ORDER
	var index: int = list.find(current_id)
	if index == -1:
		push_warning("LevelManager: Level '%s' not found in sequence." % current_id)
		return ""
	if index >= list.size() - 1:
		# Already at the final level
		return ""
	return list[index + 1]


## Unlocks the next level in sequence after the given level.
## Emits level_unlocked for the newly unlocked level.
func unlock_next_level(current_id: String) -> void:
	var next_id: String = get_next_level_id(current_id)
	if next_id == "":
		return

	if not _unlock_states.get(next_id, false):
		_unlock_states[next_id] = true
		level_unlocked.emit(next_id)


## Configura los niveles disponibles según la cantidad de preguntas del profesor en la sala.
## Regla: Si sube 8 preguntas -> 4 niveles (2 preguntas por nivel).
## Si sube 20 o más -> 5 niveles completos.
func configure_sala_levels(questions_by_level: Dictionary, total_questions: int) -> Array[String]:
	_is_in_sala_mode = true
	_sala_active_level_ids.clear()

	var num_levels: int = 5
	if total_questions >= 20:
		num_levels = 5
	elif total_questions > 0:
		# Calcular según 2 preguntas por nivel
		num_levels = clampi(int(ceil(float(total_questions) / 2.0)), 1, 5)
	else:
		num_levels = 1

	for i in range(num_levels):
		_sala_active_level_ids.append(LEVEL_ORDER[i])

	# Resetear estados de desbloqueo para la sala
	for id in LEVEL_ORDER:
		_unlock_states[id] = false

	# El primer nivel de la sala siempre arranca desbloqueado
	if _sala_active_level_ids.size() > 0:
		_unlock_states[_sala_active_level_ids[0]] = true

	return _sala_active_level_ids


## Restaura los niveles y estados de desbloqueo originales del juego.
func restore_default_levels() -> void:
	_is_in_sala_mode = false
	_sala_active_level_ids.clear()
	_load_unlock_states()


# --- Private Functions ---

## Loads unlock states from SaveManager's persisted data.
## Egypt is always unlocked; other levels depend on save data.
func _load_unlock_states() -> void:
	# Initialize all levels as locked
	for level_id in LEVEL_ORDER:
		_unlock_states[level_id] = false

	# Egypt is always unlocked
	_unlock_states["egypt"] = true

	# Read saved unlock states
	var save_mgr := _get_save_manager()
	if save_mgr == null:
		push_warning("LevelManager: SaveManager not available. Using defaults.")
		return

	var save_data: Dictionary = save_mgr.get_save_data()
	if not save_data.has("levels") or not save_data["levels"] is Dictionary:
		return

	var levels_data: Dictionary = save_data["levels"]
	for level_id in LEVEL_ORDER:
		if levels_data.has(level_id) and levels_data[level_id] is Dictionary:
			var level_info: Dictionary = levels_data[level_id]
			if level_info.has("unlocked") and level_info["unlocked"] is bool:
				_unlock_states[level_id] = level_info["unlocked"]

	# Ensure Egypt is always unlocked regardless of save data
	_unlock_states["egypt"] = true


## Persists level completion and unlock states to SaveManager.
## Parameters:
##   completed_id: String - the level that was completed.
##   score_data: Dictionary - the score data for the completed level.
func _persist_level_completion(completed_id: String, score_data: Dictionary) -> void:
	var save_mgr := _get_save_manager()
	if save_mgr == null:
		push_error("LevelManager: SaveManager not available. Cannot persist.")
		return

	var save_data: Dictionary = save_mgr.get_save_data()
	if not save_data.has("levels") or not save_data["levels"] is Dictionary:
		push_error("LevelManager: Save data missing 'levels' key.")
		return

	var levels_data: Dictionary = save_data["levels"]

	# Mark the completed level
	if levels_data.has(completed_id) and levels_data[completed_id] is Dictionary:
		levels_data[completed_id]["completed"] = true
		# Update score data if provided
		if score_data.has("best_score") and score_data["best_score"] is int:
			var current_best: int = levels_data[completed_id].get("best_score", 0)
			if score_data["best_score"] > current_best:
				levels_data[completed_id]["best_score"] = score_data["best_score"]
		if score_data.has("star_rating") and score_data["star_rating"] is int:
			var current_stars: int = levels_data[completed_id].get("star_rating", 0)
			if score_data["star_rating"] > current_stars:
				levels_data[completed_id]["star_rating"] = score_data["star_rating"]

	# Persist unlock states for all levels
	for level_id in LEVEL_ORDER:
		if levels_data.has(level_id) and levels_data[level_id] is Dictionary:
			levels_data[level_id]["unlocked"] = _unlock_states.get(level_id, false)

	save_mgr.update_save_data("levels", levels_data)
	save_mgr.save_game()


## Gets the SaveManager autoload safely.
## Returns: Node - the SaveManager node, or null if not available.
func _get_save_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("SaveManager"):
		return root.get_node("SaveManager")
	return null
