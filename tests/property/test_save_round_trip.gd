# Feature: geometry-world, Property 1: Save data serialization round-trip
## Validates: Requirements 5.5, 13.2, 17.3
##
## For any valid save data dictionary (containing levels, statistics, and settings
## with values within their specified ranges), serializing the dictionary to JSON
## and then deserializing the JSON back to a dictionary SHALL produce a value
## equal to the original dictionary.
extends "res://tests/helpers/property_test_base.gd"


func test_save_data_round_trip() -> void:
	run_property_with_generator(
		"Save data serialization round-trip",
		func(): return helper.random_save_dictionary(),
		func(save_data: Dictionary):
			# Serialize to JSON
			var json_string: String = JSON.stringify(save_data)

			# Deserialize back
			var json := JSON.new()
			var parse_result := json.parse(json_string)
			assert_eq(parse_result, OK, "JSON parse should succeed")

			var restored: Dictionary = json.data

			# JSON in Godot converts all integers to floats and may reorder
			# dictionary keys. We use a deep comparison that treats numeric
			# equivalence (int vs float with same value) as equal.
			var are_equal := _deep_equal(save_data, restored)
			assert_true(are_equal,
				"Round-trip should preserve all data (with int/float coercion)")
	)


## Deep comparison that treats int/float equivalence as equal.
## For example, 42 (int) == 42.0 (float) returns true.
## Handles nested Dictionaries and Arrays recursively.
func _deep_equal(a: Variant, b: Variant) -> bool:
	# Both are numbers: compare as float
	if _is_number(a) and _is_number(b):
		return float(a) == float(b)

	# Both are booleans
	if a is bool and b is bool:
		return a == b

	# Both are strings
	if a is String and b is String:
		return a == b

	# Both are Arrays
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in range(a.size()):
			if not _deep_equal(a[i], b[i]):
				return false
		return true

	# Both are Dictionaries
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key in a.keys():
			if not b.has(key):
				return false
			if not _deep_equal(a[key], b[key]):
				return false
		return true

	# Fallback: direct comparison
	return a == b


## Returns true if the value is a numeric type (int or float).
func _is_number(value: Variant) -> bool:
	return value is int or value is float
