## Smoke test to verify GUT framework and test helpers are properly configured.
## This test validates that the testing infrastructure works correctly.
extends GutTest


var _helper: TestHelper


func before_all() -> void:
	_helper = TestHelper.new(42)  # Fixed seed for reproducibility


## Verify TestHelper can generate random integers within bounds.
func test_random_int_within_bounds() -> void:
	for i in range(100):
		var val := _helper.random_int(0, 50)
		assert_gte(val, 0, "Random int should be >= 0")
		assert_lte(val, 50, "Random int should be <= 50")


## Verify TestHelper can generate random floats within bounds.
func test_random_float_within_bounds() -> void:
	for i in range(100):
		var val := _helper.random_float(0.0, 1.0)
		assert_gte(val, 0.0, "Random float should be >= 0.0")
		assert_lte(val, 1.0, "Random float should be <= 1.0")


## Verify TestHelper generates non-empty strings.
func test_random_string_not_empty() -> void:
	for i in range(50):
		var val := _helper.random_string(1, 20)
		assert_gt(val.length(), 0, "Random string should not be empty")


## Verify TestHelper generates valid save dictionaries.
func test_random_save_dictionary_structure() -> void:
	var save_data := _helper.random_save_dictionary()
	assert_true(save_data.has("version"), "Save data should have 'version' key")
	assert_true(save_data.has("levels"), "Save data should have 'levels' key")
	assert_true(save_data.has("statistics"), "Save data should have 'statistics' key")
	assert_true(save_data.has("settings"), "Save data should have 'settings' key")
	assert_eq(save_data["version"], 1, "Save version should be 1")


## Verify TestHelper generates valid question data.
func test_random_question_data_structure() -> void:
	for i in range(50):
		var q_data := _helper.random_question_data()
		assert_true(q_data.has("question_text"), "Should have question_text")
		assert_true(q_data.has("options"), "Should have options")
		assert_true(q_data.has("correct_indices"), "Should have correct_indices")
		assert_true(q_data.has("question_type"), "Should have question_type")
		assert_gt(q_data["options"].size(), 0, "Should have at least 1 option")
		assert_gt(q_data["correct_indices"].size(), 0, "Should have at least 1 correct index")


## Verify TestHelper generates valid score inputs.
func test_random_score_inputs_valid() -> void:
	for i in range(100):
		var inputs := _helper.random_score_inputs()
		assert_lte(inputs["coins_collected"], inputs["coins_total"],
			"Coins collected should be <= total")
		assert_lte(inputs["enemies_defeated"], inputs["enemies_total"],
			"Enemies defeated should be <= total")
		assert_lte(inputs["correct_answers"], inputs["total_questions"],
			"Correct answers should be <= total questions")
		assert_gt(inputs["par_time"], 0.0, "Par time should be positive")
		assert_gt(inputs["completion_time"], 0.0, "Completion time should be positive")


## Verify settings volume values are in valid increments of 5.
func test_random_settings_volume_increments() -> void:
	for i in range(100):
		var settings := _helper._random_settings_data()
		assert_eq(settings["music_volume"] % 5, 0,
			"Music volume should be in increments of 5")
		assert_eq(settings["sfx_volume"] % 5, 0,
			"SFX volume should be in increments of 5")
		assert_between(settings["music_volume"], 0, 100,
			"Music volume should be 0-100")
		assert_between(settings["sfx_volume"], 0, 100,
			"SFX volume should be 0-100")
