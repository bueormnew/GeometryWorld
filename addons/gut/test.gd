## Base class for all GUT test scripts.
## Extend this class to write unit tests and property-based tests.
##
## Usage:
##   extends "res://addons/gut/test.gd"
##
##   func test_example():
##       assert_eq(1 + 1, 2, "Basic math works")
class_name GutTest
extends Node


# --- Signals ---
signal test_completed(test_name: String, passed: bool)


# --- Internal State ---
var _gut: Node = null
var _test_name: String = ""
var _failed: bool = false
var _assertions_count: int = 0
var _failures: Array[String] = []
var _logger: RefCounted = null


# --- Lifecycle Hooks ---

## Called before each test method.
func before_each() -> void:
	pass


## Called after each test method.
func after_each() -> void:
	pass


## Called once before all tests in this script.
func before_all() -> void:
	pass


## Called once after all tests in this script.
func after_all() -> void:
	pass


# --- Assertion Methods ---

## Assert that two values are equal.
func assert_eq(got, expected, text: String = "") -> void:
	_assertions_count += 1
	if got != expected:
		var msg := "Expected '%s' but got '%s'" % [str(expected), str(got)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that two values are not equal.
func assert_ne(got, not_expected, text: String = "") -> void:
	_assertions_count += 1
	if got == not_expected:
		var msg := "Expected value to NOT equal '%s'" % [str(not_expected)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a value is true.
func assert_true(value, text: String = "") -> void:
	_assertions_count += 1
	if not value:
		var msg := "Expected TRUE but got '%s'" % [str(value)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a value is false.
func assert_false(value, text: String = "") -> void:
	_assertions_count += 1
	if value:
		var msg := "Expected FALSE but got '%s'" % [str(value)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a value is null.
func assert_null(value, text: String = "") -> void:
	_assertions_count += 1
	if value != null:
		var msg := "Expected NULL but got '%s'" % [str(value)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a value is not null.
func assert_not_null(value, text: String = "") -> void:
	_assertions_count += 1
	if value == null:
		var msg := "Expected non-NULL value"
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that got is greater than expected.
func assert_gt(got, expected, text: String = "") -> void:
	_assertions_count += 1
	if got <= expected:
		var msg := "Expected '%s' > '%s'" % [str(got), str(expected)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that got is less than expected.
func assert_lt(got, expected, text: String = "") -> void:
	_assertions_count += 1
	if got >= expected:
		var msg := "Expected '%s' < '%s'" % [str(got), str(expected)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that got is greater than or equal to expected.
func assert_gte(got, expected, text: String = "") -> void:
	_assertions_count += 1
	if got < expected:
		var msg := "Expected '%s' >= '%s'" % [str(got), str(expected)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that got is less than or equal to expected.
func assert_lte(got, expected, text: String = "") -> void:
	_assertions_count += 1
	if got > expected:
		var msg := "Expected '%s' <= '%s'" % [str(got), str(expected)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a value is within a range (inclusive).
func assert_between(got, lower, upper, text: String = "") -> void:
	_assertions_count += 1
	if got < lower or got > upper:
		var msg := "Expected '%s' to be between '%s' and '%s'" % [str(got), str(lower), str(upper)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that two float values are approximately equal within a tolerance.
func assert_almost_eq(got: float, expected: float, tolerance: float = 0.001, text: String = "") -> void:
	_assertions_count += 1
	if abs(got - expected) > tolerance:
		var msg := "Expected '%f' to be within '%f' of '%f'" % [got, tolerance, expected]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that an array contains a specific value.
func assert_has(array, value, text: String = "") -> void:
	_assertions_count += 1
	if value not in array:
		var msg := "Expected array to contain '%s'" % [str(value)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that an array does not contain a specific value.
func assert_does_not_have(array, value, text: String = "") -> void:
	_assertions_count += 1
	if value in array:
		var msg := "Expected array to NOT contain '%s'" % [str(value)]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a string contains a substring.
func assert_string_contains(text_value: String, search: String, text: String = "") -> void:
	_assertions_count += 1
	if search not in text_value:
		var msg := "Expected string to contain '%s'" % [search]
		if text != "":
			msg = "%s: %s" % [text, msg]
		_fail(msg)
	else:
		_pass(text)


## Assert that a callable does not produce an error (for testing error handling).
func assert_no_error(callable: Callable, text: String = "") -> void:
	_assertions_count += 1
	callable.call()
	_pass(text)


# --- Utility Methods ---

## Marks the current test as pending (not yet implemented).
func pending(reason: String = "Not implemented") -> void:
	push_warning("[GUT] PENDING: %s - %s" % [_test_name, reason])


## Gets the number of assertions made so far.
func get_assert_count() -> int:
	return _assertions_count


## Returns whether the test has failed.
func is_failing() -> bool:
	return _failed


# --- Internal Methods ---

func _pass(text: String) -> void:
	if text != "":
		print("[GUT] PASS: %s" % text)


func _fail(msg: String) -> void:
	_failed = true
	_failures.append(msg)
	push_error("[GUT] FAIL: %s" % msg)
	print("[GUT] FAIL: %s" % msg)
