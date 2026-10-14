## GUT Test Runner - Discovers and executes test scripts.
## Can be run from the editor or via command line.
class_name GutRunner
extends Node


# --- Signals ---
signal all_tests_completed(passed: int, failed: int, pending_count: int)
signal test_script_completed(script_path: String, passed: int, failed: int)


# --- Configuration ---
var test_directories: Array[String] = ["res://tests/"]
var test_prefix: String = "test_"
var test_script_prefix: String = "test_"
var include_subdirs: bool = true
var log_level: int = 1  # 0=errors only, 1=normal, 2=verbose


# --- Results ---
var _total_passed: int = 0
var _total_failed: int = 0
var _total_pending: int = 0
var _test_scripts: Array[String] = []


## Discover and run all test scripts in the configured directories.
func run_all() -> void:
	_total_passed = 0
	_total_failed = 0
	_total_pending = 0
	_test_scripts.clear()

	_discover_tests()
	_log(1, "Found %d test script(s)" % _test_scripts.size())

	for script_path in _test_scripts:
		await _run_script(script_path)

	_log(1, "")
	_log(1, "=== RESULTS ===")
	_log(1, "Passed: %d | Failed: %d | Pending: %d" % [_total_passed, _total_failed, _total_pending])
	all_tests_completed.emit(_total_passed, _total_failed, _total_pending)


## Run a single test script by path.
func run_script(script_path: String) -> void:
	_total_passed = 0
	_total_failed = 0
	_total_pending = 0
	await _run_script(script_path)
	all_tests_completed.emit(_total_passed, _total_failed, _total_pending)


func _discover_tests() -> void:
	for dir_path in test_directories:
		_scan_directory(dir_path)


func _scan_directory(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		_log(0, "Cannot open test directory: %s" % path)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := path.path_join(file_name)
		if dir.current_is_dir() and include_subdirs and not file_name.begins_with("."):
			_scan_directory(full_path)
		elif file_name.begins_with(test_script_prefix) and file_name.ends_with(".gd"):
			_test_scripts.append(full_path)
		file_name = dir.get_next()
	dir.list_dir_end()


func _run_script(script_path: String) -> void:
	_log(1, "")
	_log(1, "--- %s ---" % script_path)

	var script := load(script_path)
	if script == null:
		_log(0, "Failed to load: %s" % script_path)
		return

	var test_instance = script.new()
	if not test_instance is GutTest:
		_log(0, "Script does not extend GutTest: %s" % script_path)
		test_instance.free()
		return

	add_child(test_instance)

	# Run before_all
	test_instance.before_all()

	# Discover test methods
	var methods := _get_test_methods(test_instance)
	var script_passed := 0
	var script_failed := 0

	for method_name in methods:
		test_instance._test_name = method_name
		test_instance._failed = false
		test_instance._assertions_count = 0
		test_instance._failures.clear()

		# Run before_each
		test_instance.before_each()

		# Run the test method
		var callable := Callable(test_instance, method_name)
		if callable.is_valid():
			await callable.call()

		# Run after_each
		test_instance.after_each()

		# Report result
		if test_instance._failed:
			_log(1, "  FAIL: %s" % method_name)
			for failure in test_instance._failures:
				_log(1, "    -> %s" % failure)
			script_failed += 1
			_total_failed += 1
		else:
			_log(2, "  PASS: %s" % method_name)
			script_passed += 1
			_total_passed += 1

	# Run after_all
	test_instance.after_all()

	test_instance.queue_free()
	test_script_completed.emit(script_path, script_passed, script_failed)

	_log(1, "  Results: %d passed, %d failed" % [script_passed, script_failed])


func _get_test_methods(instance: GutTest) -> Array[String]:
	var methods: Array[String] = []
	var method_list := instance.get_method_list()
	for method_info in method_list:
		var method_name: String = method_info["name"]
		if method_name.begins_with(test_prefix):
			methods.append(method_name)
	return methods


func _log(level: int, message: String) -> void:
	if level <= log_level:
		print(message)
