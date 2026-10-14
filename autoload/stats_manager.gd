## Tracks and provides gameplay statistics.
## Initializes statistics from save data on _ready.
## Emits stat_updated whenever a statistic value changes.
extends Node


# --- Signals ---

## Emitted whenever a statistic value is updated.
## @param stat_name: String — the name of the statistic that changed.
## @param new_value: int — the new value of the statistic.
signal stat_updated(stat_name: String, new_value: int)


# --- Constants ---

## Default statistics dictionary used for initialization and reset.
const DEFAULT_STATS: Dictionary = {
	"total_play_time": 0,
	"total_coins": 0,
	"total_enemies_defeated": 0,
	"questions_correct": 0,
	"questions_incorrect": 0,
	"levels_completed": 0,
	"total_stars": 0,
}


# --- Private Variables ---

var _stats: Dictionary = {}


# --- Lifecycle ---

func _ready() -> void:
	_initialize_stats()


# --- Public Functions ---

## Increments a tracked statistic by the given amount and emits stat_updated.
## @param stat_name: String — the name of the statistic to increment.
## @param amount: int — the value to add (defaults to 1).
func increment_stat(stat_name: String, amount: int = 1) -> void:
	if not _stats.has(stat_name):
		_stats[stat_name] = 0
	_stats[stat_name] += amount
	stat_updated.emit(stat_name, _stats[stat_name])


## Returns the current value of a tracked statistic.
## Returns 0 for unknown stat names.
## @param stat_name: String — the name of the statistic to retrieve.
## @return int — the current value of the statistic.
func get_stat(stat_name: String) -> int:
	if _stats.has(stat_name):
		return _stats[stat_name]
	return 0


## Returns a copy of the full statistics dictionary for serialization.
## @return Dictionary — all tracked statistics as key-value pairs.
func get_all_stats() -> Dictionary:
	return _stats.duplicate()


## Resets all tracked statistics to zero and emits stat_updated for each.
func reset_stats() -> void:
	for key in _stats.keys():
		_stats[key] = 0
		stat_updated.emit(key, 0)


## Loads statistics from an external data dictionary.
## Used by SaveManager integration to restore persisted statistics.
## Unknown keys in the data are ignored; missing keys default to zero.
## @param data: Dictionary — a dictionary of stat_name to int values.
func load_from_data(data: Dictionary) -> void:
	# Start from defaults to ensure all keys exist
	_stats = DEFAULT_STATS.duplicate()
	if data == null:
		return
	# Only load keys that are part of the known stats schema
	for key in DEFAULT_STATS.keys():
		if data.has(key):
			var value = data[key]
			if value is int or value is float:
				_stats[key] = int(value)


# --- Private Functions ---

## Attempts to load statistics from SaveManager save data.
## Falls back to default zero values if loading fails.
func _initialize_stats() -> void:
	_stats = DEFAULT_STATS.duplicate()

	# Attempt to read from SaveManager if it is available
	var save_manager = _get_save_manager()
	if save_manager == null:
		push_warning("StatsManager: SaveManager not available. Initializing stats to zero.")
		return

	var save_data: Dictionary = save_manager.get_save_data()
	if save_data == null or not save_data.has("statistics"):
		push_warning("StatsManager: No statistics found in save data. Initializing to zero.")
		return

	var statistics_data = save_data["statistics"]
	if statistics_data == null or not (statistics_data is Dictionary):
		push_warning("StatsManager: Statistics data is invalid. Initializing to zero.")
		return

	load_from_data(statistics_data)


## Returns a reference to the SaveManager autoload, or null if not available.
## @return Node — the SaveManager node or null.
func _get_save_manager() -> Node:
	if Engine.has_singleton("SaveManager"):
		return Engine.get_singleton("SaveManager")
	# Fallback: try to access via the scene tree autoload path
	if has_node("/root/SaveManager"):
		return get_node("/root/SaveManager")
	return null
