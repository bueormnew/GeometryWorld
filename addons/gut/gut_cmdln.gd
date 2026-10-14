## GUT Command Line Runner - Entry point for running tests via command line.
##
## Usage:
##   godot --headless -s addons/gut/gut_cmdln.gd
##
## This script reads configuration from .gutconfig.json and executes all
## discovered test scripts, printing results to stdout.
extends SceneTree


var _runner: GutRunner = null


func _init() -> void:
	_runner = GutRunner.new()
	_load_config()
	root.add_child(_runner)
	_runner.all_tests_completed.connect(_on_tests_completed)
	_runner.run_all()


func _load_config() -> void:
	var config_path := "res://.gutconfig.json"
	if not FileAccess.file_exists(config_path):
		push_warning("[GUT] No .gutconfig.json found, using defaults")
		return

	var file := FileAccess.open(config_path, FileAccess.READ)
	if file == null:
		push_warning("[GUT] Could not read .gutconfig.json")
		return

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()

	if error != OK:
		push_warning("[GUT] Failed to parse .gutconfig.json: %s" % json.get_error_message())
		return

	var config: Dictionary = json.data

	if config.has("dirs"):
		_runner.test_directories.clear()
		for dir_path in config["dirs"]:
			_runner.test_directories.append(dir_path)

	if config.has("prefix"):
		_runner.test_prefix = config["prefix"]

	if config.has("include_subdirs"):
		_runner.include_subdirs = config["include_subdirs"]

	if config.has("log_level"):
		_runner.log_level = config["log_level"]


func _on_tests_completed(passed: int, failed: int, _pending: int) -> void:
	if failed > 0:
		quit(1)
	else:
		quit(0)
