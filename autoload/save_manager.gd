## Handles persistence with atomic writes (temp file + rename).
## Loads persisted data so other managers can read from it.
## On corrupted/missing save: creates defaults and notifies player.
## On write failure: retains previous valid save, retries once after 1s, emits save_failed.
extends Node

# --- Signals ---

## Emitted after a save operation completes. success is true if file was written.
signal save_completed(success: bool)

## Emitted after a load operation completes. success is true if data was loaded.
signal load_completed(success: bool)

## Emitted when a save write operation fails, with a descriptive error message.
signal save_failed(error_message: String)

# --- Constants ---

const SAVE_PATH: String = "user://save_data.json"
const TEMP_SAVE_PATH: String = "user://save_data.tmp.json"
const RETRY_DELAY: float = 1.0
const SAVE_VERSION: int = 1

const LEVEL_IDS: Array[String] = ["egypt", "rome", "mexico", "china", "sydney"]

const DEFAULT_LEVEL_DATA: Dictionary = {
	"unlocked": false,
	"completed": false,
	"star_rating": 0,
	"best_score": 0,
	"coins_collected": [],
	"keys_collected": [],
	"special_found": false,
	"enemies_defeated": 0,
	"controls_seen": false,
}

const DEFAULT_STATISTICS: Dictionary = {
	"total_play_time": 0,
	"total_coins": 0,
	"total_enemies_defeated": 0,
	"questions_correct": 0,
	"questions_incorrect": 0,
	"levels_completed": 0,
	"total_stars": 0,
}

const DEFAULT_SETTINGS: Dictionary = {
	"fullscreen": false,
	"music_volume": 95,
	"sfx_volume": 100,
	"character_gender": "boy",
	"character_selected": false,
}

# --- Private Variables ---

var _save_data: Dictionary = {}
var _is_retrying: bool = false


# --- Lifecycle ---

func _ready() -> void:
	load_game()


# --- Public Functions ---

## Saves the current game data to disk using atomic write (temp file + rename).
## Returns: bool - true if the save completed successfully, false otherwise.
func save_game() -> bool:
	var json_string: String = JSON.stringify(_save_data, "\t")

	# Write to temporary file first
	var file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		var error_msg: String = "Failed to open temp save file: %s" % error_string(FileAccess.get_open_error())
		push_error("SaveManager: %s" % error_msg)
		_handle_write_failure(error_msg)
		return false

	file.store_string(json_string)
	file.close()

	# Atomic rename: replace target with temp file
	var dir := DirAccess.open("user://")
	if dir == null:
		var error_msg: String = "Failed to access user:// directory."
		push_error("SaveManager: %s" % error_msg)
		_handle_write_failure(error_msg)
		return false

	# Remove existing save file before rename (rename fails if target exists on some OS)
	if dir.file_exists("save_data.json"):
		var remove_err := dir.remove("save_data.json")
		if remove_err != OK:
			var error_msg: String = "Failed to remove old save file: %s" % error_string(remove_err)
			push_error("SaveManager: %s" % error_msg)
			_handle_write_failure(error_msg)
			return false

	var rename_err := dir.rename("save_data.tmp.json", "save_data.json")
	if rename_err != OK:
		var error_msg: String = "Failed to rename temp save to target: %s" % error_string(rename_err)
		push_error("SaveManager: %s" % error_msg)
		_handle_write_failure(error_msg)
		return false

	save_completed.emit(true)
	return true


## Loads game data from the save file. Creates defaults if missing or corrupted.
## Returns: bool - true if data was loaded from file, false if defaults were created.
func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		push_warning("SaveManager: Save file not found. Creating defaults.")
		reset_to_defaults()
		load_completed.emit(false)
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Failed to open save file: %s" % error_string(FileAccess.get_open_error()))
		reset_to_defaults()
		load_completed.emit(false)
		return false

	var json_string: String = file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_result := json.parse(json_string)
	if parse_result != OK:
		push_error("SaveManager: Save file corrupted (JSON parse error). Creating defaults.")
		reset_to_defaults()
		load_completed.emit(false)
		return false

	var data: Variant = json.data
	if not data is Dictionary:
		push_error("SaveManager: Save file corrupted (not a Dictionary). Creating defaults.")
		reset_to_defaults()
		load_completed.emit(false)
		return false

	_save_data = _validate_and_merge(data as Dictionary)
	_apply_loaded_settings()
	load_completed.emit(true)
	return true


## Returns a deep duplicate of the current save data dictionary.
## Returns: Dictionary - the full save data (version, levels, statistics, settings).
func get_save_data() -> Dictionary:
	return _save_data.duplicate(true)


## Updates a top-level key in the save data with the given value.
## Parameters:
##   key: String - the top-level key to update (e.g., "levels", "statistics", "settings").
##   value: Variant - the new value to assign to that key.
func update_save_data(key: String, value: Variant) -> void:
	_save_data[key] = value


## Resets all save data to default values. Colombia is unlocked; all else is fresh.
func reset_to_defaults() -> void:
	_save_data = _create_default_save_data()
	_apply_loaded_settings()


# --- Private Functions ---

## Creates a default save data dictionary with Egypt unlocked.
func _create_default_save_data() -> Dictionary:
	var levels: Dictionary = {}
	for level_id in LEVEL_IDS:
		var level_data: Dictionary = DEFAULT_LEVEL_DATA.duplicate(true)
		if level_id == "egypt":
			level_data["unlocked"] = true
		levels[level_id] = level_data

	return {
		"version": SAVE_VERSION,
		"levels": levels,
		"statistics": DEFAULT_STATISTICS.duplicate(true),
		"settings": DEFAULT_SETTINGS.duplicate(true),
	}


## Validates loaded data against the expected schema and fills in missing fields.
## Parameters:
##   data: Dictionary - the raw parsed data from the save file.
## Returns: Dictionary - a validated save data dictionary with all required fields.
func _validate_and_merge(data: Dictionary) -> Dictionary:
	var result: Dictionary = _create_default_save_data()

	# Version
	if data.has("version") and data["version"] is float:
		result["version"] = int(data["version"])
	elif data.has("version") and data["version"] is int:
		result["version"] = data["version"]

	# Levels
	if data.has("levels") and data["levels"] is Dictionary:
		var loaded_levels: Dictionary = data["levels"]
		for level_id in LEVEL_IDS:
			if loaded_levels.has(level_id) and loaded_levels[level_id] is Dictionary:
				var loaded_level: Dictionary = loaded_levels[level_id]
				var merged_level: Dictionary = result["levels"][level_id]

				if loaded_level.has("unlocked") and loaded_level["unlocked"] is bool:
					merged_level["unlocked"] = loaded_level["unlocked"]
				if loaded_level.has("completed") and loaded_level["completed"] is bool:
					merged_level["completed"] = loaded_level["completed"]
				if loaded_level.has("star_rating") and (loaded_level["star_rating"] is int or loaded_level["star_rating"] is float):
					merged_level["star_rating"] = int(loaded_level["star_rating"])
				if loaded_level.has("best_score") and (loaded_level["best_score"] is int or loaded_level["best_score"] is float):
					merged_level["best_score"] = int(loaded_level["best_score"])
				if loaded_level.has("coins_collected") and loaded_level["coins_collected"] is Array:
					merged_level["coins_collected"] = loaded_level["coins_collected"]
				if loaded_level.has("keys_collected") and loaded_level["keys_collected"] is Array:
					merged_level["keys_collected"] = loaded_level["keys_collected"]
				if loaded_level.has("special_found") and loaded_level["special_found"] is bool:
					merged_level["special_found"] = loaded_level["special_found"]
				if loaded_level.has("enemies_defeated") and (loaded_level["enemies_defeated"] is int or loaded_level["enemies_defeated"] is float):
					merged_level["enemies_defeated"] = int(loaded_level["enemies_defeated"])
				if loaded_level.has("controls_seen") and loaded_level["controls_seen"] is bool:
					merged_level["controls_seen"] = loaded_level["controls_seen"]

				result["levels"][level_id] = merged_level

	# Statistics
	if data.has("statistics") and data["statistics"] is Dictionary:
		var loaded_stats: Dictionary = data["statistics"]
		for stat_key in DEFAULT_STATISTICS.keys():
			if loaded_stats.has(stat_key) and (loaded_stats[stat_key] is int or loaded_stats[stat_key] is float):
				result["statistics"][stat_key] = int(loaded_stats[stat_key])

	# Settings
	if data.has("settings") and data["settings"] is Dictionary:
		var loaded_settings: Dictionary = data["settings"]
		if loaded_settings.has("fullscreen") and loaded_settings["fullscreen"] is bool:
			result["settings"]["fullscreen"] = loaded_settings["fullscreen"]
		if loaded_settings.has("music_volume") and (loaded_settings["music_volume"] is int or loaded_settings["music_volume"] is float):
			result["settings"]["music_volume"] = int(loaded_settings["music_volume"])
		if loaded_settings.has("sfx_volume") and (loaded_settings["sfx_volume"] is int or loaded_settings["sfx_volume"] is float):
			result["settings"]["sfx_volume"] = int(loaded_settings["sfx_volume"])
		if loaded_settings.has("character_gender") and loaded_settings["character_gender"] is String:
			result["settings"]["character_gender"] = loaded_settings["character_gender"]
		if loaded_settings.has("character_selected") and loaded_settings["character_selected"] is bool:
			result["settings"]["character_selected"] = loaded_settings["character_selected"]

	return result


## Handles a write failure: retains previous save, retries once after 1s, emits save_failed.
## Parameters:
##   error_msg: String - the error message describing the failure.
func _handle_write_failure(error_msg: String) -> void:
	save_completed.emit(false)
	save_failed.emit(error_msg)

	if not _is_retrying:
		_is_retrying = true
		# Retry once after RETRY_DELAY seconds
		var timer := get_tree().create_timer(RETRY_DELAY)
		timer.timeout.connect(_retry_save)


## Retries a failed save operation once.
func _retry_save() -> void:
	_is_retrying = false
	var success := save_game()
	if not success:
		push_error("SaveManager: Retry save also failed.")


## Applies the loaded settings to SettingsManager after loading save data.
func _apply_loaded_settings() -> void:
	if _save_data.has("settings") and _save_data["settings"] is Dictionary:
		var settings_mgr := _get_settings_manager()
		if settings_mgr != null:
			settings_mgr.load_from_data(_save_data["settings"])


## Gets the SettingsManager autoload safely (avoids crash if not yet registered).
## Returns: Node - the SettingsManager node, or null if not available.
func _get_settings_manager() -> Node:
	if Engine.has_singleton("SettingsManager"):
		return Engine.get_singleton("SettingsManager")
	# Fallback: try to get it from the tree
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("SettingsManager"):
		return root.get_node("SettingsManager")
	return null
