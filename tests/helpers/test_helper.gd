## Base test helper for property-based testing in Geometry World.
## Provides random input generation utilities for PBT tests.
##
## Usage:
##   extends "res://addons/gut/test.gd"
##
##   var helper := preload("res://tests/helpers/test_helper.gd").new()
##
##   func test_property_example():
##       for i in range(helper.DEFAULT_ITERATIONS):
##           var data = helper.random_save_dictionary()
##           # ... test property with data ...
class_name TestHelper
extends RefCounted


# --- Constants ---

## Default number of iterations for property-based tests.
const DEFAULT_ITERATIONS: int = 100

## Level IDs used throughout the game.
const LEVEL_IDS: Array[String] = ["colombia", "egypt", "france", "japan", "australia", "space"]

## Geometry topics covered in the game.
const GEOMETRY_TOPICS: Array[String] = [
	"areas", "perimeters", "volumes", "triangles", "circles",
	"rectangles", "squares", "polygons", "units", "conversions",
	"identification"
]

## Question types matching the QuestionResource enum.
const QUESTION_TYPES: Array[String] = ["SINGLE", "TRUE_FALSE", "MULTIPLE_SELECTION"]

## Maximum values for various game parameters.
const MAX_COINS_PER_LEVEL: int = 50
const MAX_KEYS_PER_LEVEL: int = 5
const MAX_ENEMIES_PER_LEVEL: int = 20
const MAX_SCORE: int = 100
const MAX_STARS: int = 3
const MAX_PLAY_TIME: int = 360000  # 100 hours in seconds
const MAX_VOLUME: int = 100
const VOLUME_STEP: int = 5


# --- Internal State ---
var _rng: RandomNumberGenerator


## Creates a new TestHelper with an optional seed.
## If no seed is provided, uses a random seed.
func _init(seed_value: int = -1) -> void:
	_rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## Returns the current RNG seed for reproducibility.
func get_seed() -> int:
	return _rng.seed


## Sets the RNG seed for deterministic test reproduction.
func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


# ===================================================
# PRIMITIVE RANDOM GENERATORS
# ===================================================

## Generates a random integer in the range [min_val, max_val] (inclusive).
func random_int(min_val: int = 0, max_val: int = 100) -> int:
	return _rng.randi_range(min_val, max_val)


## Generates a random float in the range [min_val, max_val].
func random_float(min_val: float = 0.0, max_val: float = 1.0) -> float:
	return _rng.randf_range(min_val, max_val)


## Generates a random boolean value.
func random_bool() -> bool:
	return _rng.randi() % 2 == 0


## Generates a random string of given length using alphanumeric characters.
func random_string(min_length: int = 1, max_length: int = 20) -> String:
	var chars := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 "
	var length := random_int(min_length, max_length)
	var result := ""
	for i in range(length):
		result += chars[_rng.randi() % chars.length()]
	return result


## Generates a random string with word-like structure (words separated by spaces).
func random_word_string(min_words: int = 1, max_words: int = 10) -> String:
	var word_count := random_int(min_words, max_words)
	var words: Array[String] = []
	for i in range(word_count):
		words.append(random_string(2, 8))
	return " ".join(words)


# ===================================================
# ARRAY AND DICTIONARY GENERATORS
# ===================================================

## Generates a random array of integers.
func random_int_array(min_size: int = 0, max_size: int = 10, min_val: int = 0, max_val: int = 100) -> Array[int]:
	var size := random_int(min_size, max_size)
	var result: Array[int] = []
	for i in range(size):
		result.append(random_int(min_val, max_val))
	return result


## Generates a random array of unique integers (no duplicates).
func random_unique_int_array(min_size: int = 0, max_size: int = 5, min_val: int = 0, max_val: int = 10) -> Array[int]:
	var available_range := max_val - min_val + 1
	var target_size := mini(random_int(min_size, max_size), available_range)
	var result: Array[int] = []
	var used: Dictionary = {}
	while result.size() < target_size:
		var val := random_int(min_val, max_val)
		if not used.has(val):
			used[val] = true
			result.append(val)
	return result


## Generates a random array of strings.
func random_string_array(min_size: int = 0, max_size: int = 5) -> Array[String]:
	var size := random_int(min_size, max_size)
	var result: Array[String] = []
	for i in range(size):
		result.append(random_string(3, 15))
	return result


## Generates a random dictionary with string keys and variant values.
func random_dictionary(min_size: int = 1, max_size: int = 5) -> Dictionary:
	var size := random_int(min_size, max_size)
	var result := {}
	for i in range(size):
		var key := random_string(3, 10)
		match random_int(0, 3):
			0: result[key] = random_int()
			1: result[key] = random_float()
			2: result[key] = random_bool()
			3: result[key] = random_string()
	return result


## Picks a random element from an array.
func random_choice(array: Array):
	if array.is_empty():
		return null
	return array[_rng.randi() % array.size()]


## Picks a random level ID.
func random_level_id() -> String:
	return LEVEL_IDS[_rng.randi() % LEVEL_IDS.size()]


# ===================================================
# GAME-SPECIFIC GENERATORS
# ===================================================

## Generates a random valid save dictionary matching the save schema.
func random_save_dictionary() -> Dictionary:
	return {
		"version": 1,
		"levels": _random_levels_data(),
		"statistics": _random_statistics_data(),
		"settings": _random_settings_data()
	}


## Generates random level data for all 6 levels.
func _random_levels_data() -> Dictionary:
	var levels := {}
	for level_id in LEVEL_IDS:
		levels[level_id] = _random_single_level_data()
	return levels


## Generates random data for a single level.
func _random_single_level_data() -> Dictionary:
	var total_coins := random_int(10, MAX_COINS_PER_LEVEL)
	var total_keys := random_int(1, MAX_KEYS_PER_LEVEL)
	var total_enemies := random_int(1, MAX_ENEMIES_PER_LEVEL)

	return {
		"unlocked": random_bool(),
		"completed": random_bool(),
		"star_rating": random_int(0, MAX_STARS),
		"best_score": random_int(0, MAX_SCORE),
		"coins_collected": random_unique_int_array(0, total_coins, 0, total_coins - 1),
		"keys_collected": random_unique_int_array(0, total_keys, 0, total_keys - 1),
		"special_found": random_bool(),
		"enemies_defeated": random_int(0, total_enemies)
	}


## Generates random statistics data.
func _random_statistics_data() -> Dictionary:
	return {
		"total_play_time": random_int(0, MAX_PLAY_TIME),
		"total_coins": random_int(0, 500),
		"total_enemies_defeated": random_int(0, 200),
		"questions_correct": random_int(0, 100),
		"questions_incorrect": random_int(0, 100),
		"levels_completed": random_int(0, 6),
		"total_stars": random_int(0, 18)
	}


## Generates random settings data.
func _random_settings_data() -> Dictionary:
	return {
		"fullscreen": random_bool(),
		"music_volume": random_int(0, MAX_VOLUME / VOLUME_STEP) * VOLUME_STEP,
		"sfx_volume": random_int(0, MAX_VOLUME / VOLUME_STEP) * VOLUME_STEP
	}


## Generates random QuestionResource-like data as a dictionary.
## Useful for testing question evaluation without needing actual Resource instances.
func random_question_data(num_options: int = -1) -> Dictionary:
	# Determine question type
	var q_type: String = random_choice(QUESTION_TYPES)

	# Determine number of options based on type
	var options_count: int
	if num_options > 0:
		options_count = num_options
	elif q_type == "TRUE_FALSE":
		options_count = 2
	else:
		options_count = 4

	# Generate options
	var options: Array[String] = []
	for i in range(options_count):
		options.append(random_string(5, 30))

	# Generate correct indices based on type
	var correct_indices: Array[int] = []
	if q_type == "SINGLE" or q_type == "TRUE_FALSE":
		correct_indices.append(random_int(0, options_count - 1))
	else:  # MULTIPLE_SELECTION
		var num_correct := random_int(2, mini(options_count, 3))
		correct_indices = random_unique_int_array(num_correct, num_correct, 0, options_count - 1)

	return {
		"question_text": random_word_string(5, 15),
		"options": options,
		"correct_indices": correct_indices,
		"question_type": q_type,
		"time_limit": random_choice([0.0, 5.0, 10.0, 15.0, 20.0, 25.0, 30.0]),
		"feedback_correct": random_word_string(3, 8),
		"feedback_incorrect": random_word_string(3, 8),
		"geometry_topic": random_choice(GEOMETRY_TOPICS),
		"difficulty": random_int(1, 3)
	}


## Generates random score inputs for testing the scoring system.
## Returns a dictionary with all parameters needed for calculate_total_score.
func random_score_inputs() -> Dictionary:
	var coins_total := random_int(1, MAX_COINS_PER_LEVEL)
	var enemies_total := random_int(1, MAX_ENEMIES_PER_LEVEL)
	var total_questions := random_int(1, 10)
	var par_time := random_float(60.0, 300.0)

	return {
		"coins_collected": random_int(0, coins_total),
		"coins_total": coins_total,
		"enemies_defeated": random_int(0, enemies_total),
		"enemies_total": enemies_total,
		"correct_answers": random_int(0, total_questions),
		"total_questions": total_questions,
		"completion_time": random_float(30.0, par_time * 3.0),
		"par_time": par_time
	}


## Generates random score inputs where totals can be zero (edge case testing).
func random_score_inputs_with_zeros() -> Dictionary:
	var coins_total := random_int(0, MAX_COINS_PER_LEVEL)
	var enemies_total := random_int(0, MAX_ENEMIES_PER_LEVEL)
	var total_questions := random_int(0, 10)
	var par_time := random_float(1.0, 300.0)

	return {
		"coins_collected": random_int(0, coins_total),
		"coins_total": coins_total,
		"enemies_defeated": random_int(0, enemies_total),
		"enemies_total": enemies_total,
		"correct_answers": random_int(0, total_questions),
		"total_questions": total_questions,
		"completion_time": random_float(0.1, par_time * 3.0),
		"par_time": par_time
	}


## Generates random selected indices for testing question evaluation.
## Can generate both correct and incorrect answers.
func random_selected_indices(num_options: int, max_selections: int = -1) -> Array[int]:
	if max_selections < 0:
		max_selections = num_options
	var num_selected := random_int(0, mini(max_selections, num_options))
	return random_unique_int_array(num_selected, num_selected, 0, num_options - 1)


## Generates a random pair of (new_score, existing_best_score) for best-score gating tests.
func random_score_pair() -> Dictionary:
	return {
		"new_score": random_int(0, MAX_SCORE),
		"existing_best_score": random_int(0, MAX_SCORE)
	}


## Generates a random educational sign content string within word limits.
func random_sign_content(max_words: int = 60) -> String:
	var word_count := random_int(5, max_words)
	return random_word_string(word_count, word_count)


## Generates a random educational sign content string that may exceed word limits.
## Useful for testing the word limit property (some valid, some invalid).
func random_sign_content_unconstrained(min_words: int = 1, max_words: int = 100) -> String:
	var word_count := random_int(min_words, max_words)
	return random_word_string(word_count, word_count)


## Generates a random time and par_time pair for time bonus testing.
func random_time_pair() -> Dictionary:
	var par_time := random_float(30.0, 600.0)
	var completion_time := random_float(0.1, par_time * 3.0)
	return {
		"completion_time": completion_time,
		"par_time": par_time
	}


## Generates random level unlock state (which levels are unlocked).
func random_unlock_state() -> Dictionary:
	var state := {}
	# Colombia is always unlocked
	state["colombia"] = true
	# Other levels have random unlock state (but maintain order consistency)
	var locked_found := false
	for i in range(1, LEVEL_IDS.size()):
		if locked_found:
			state[LEVEL_IDS[i]] = false
		else:
			state[LEVEL_IDS[i]] = random_bool()
			if not state[LEVEL_IDS[i]]:
				locked_found = true
	return state


## Generates a valid sequential unlock state (all unlocked up to a point, rest locked).
func random_valid_unlock_state() -> Dictionary:
	var state := {}
	var unlock_up_to := random_int(0, LEVEL_IDS.size() - 1)
	for i in range(LEVEL_IDS.size()):
		state[LEVEL_IDS[i]] = (i <= unlock_up_to)
	return state
