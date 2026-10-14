# Feature: geometry-world, Property 8: Educational sign word limit
## Validates: Requirements 7.5
##
## For any Educational_Sign content string loaded from game resources,
## the word count (splitting on whitespace) SHALL be less than or equal to 60.
extends "res://tests/helpers/property_test_base.gd"


const ValidatorScript = preload("res://scripts/ui/sign_content_validator.gd")

## The sign content validator under test.
var _validator: RefCounted


func before_all() -> void:
	super.before_all()
	_validator = ValidatorScript.new()


func after_all() -> void:
	_validator = null


## Property: Content with a known word count within the limit passes validation.
func test_valid_content_within_word_limit() -> void:
	run_property(
		"Educational sign content within 60 words passes word limit check",
		func(_i: int):
			# Generate a string with a controlled number of simple words (no spaces in words)
			var target_words: int = helper.random_int(1, 60)
			var words: Array[String] = []
			for _j in range(target_words):
				var word_len: int = helper.random_int(2, 8)
				var chars := "abcdefghijklmnopqrstuvwxyz"
				var word := ""
				for _k in range(word_len):
					word += chars[helper.random_int(0, chars.length() - 1)]
				words.append(word)
			var content: String = " ".join(words)

			var word_count: int = _validator.count_words(content)
			var is_valid: bool = _validator.is_within_word_limit(content)

			assert_eq(
				word_count,
				target_words,
				"Generated %d words but count_words returned %d" % [target_words, word_count]
			)
			assert_true(
				is_valid,
				"Content with %d words should be within limit but was rejected" % word_count
			)
	)


## Property: Content exceeding the word limit (>60 words) fails validation.
func test_content_exceeding_word_limit() -> void:
	run_property(
		"Educational sign content exceeding 60 words fails word limit check",
		func(_i: int):
			# Generate a string with a controlled number of words above the limit
			var target_words: int = helper.random_int(61, 100)
			var words: Array[String] = []
			for _j in range(target_words):
				var word_len: int = helper.random_int(2, 8)
				var chars := "abcdefghijklmnopqrstuvwxyz"
				var word := ""
				for _k in range(word_len):
					word += chars[helper.random_int(0, chars.length() - 1)]
				words.append(word)
			var content: String = " ".join(words)

			var word_count: int = _validator.count_words(content)
			var is_valid: bool = _validator.is_within_word_limit(content)

			assert_eq(
				word_count,
				target_words,
				"Generated %d words but count_words returned %d" % [target_words, word_count]
			)
			assert_false(
				is_valid,
				"Content with %d words should exceed limit but was accepted" % word_count
			)
	)


## Property: Word count function is consistent with validation for any random string.
func test_word_count_consistency() -> void:
	run_property(
		"Word count and is_within_word_limit are consistent for any content",
		func(_i: int):
			# Generate content with a known word count (may be above or below 60)
			var target_words: int = helper.random_int(1, 100)
			var words: Array[String] = []
			for _j in range(target_words):
				var word_len: int = helper.random_int(2, 8)
				var chars := "abcdefghijklmnopqrstuvwxyz"
				var word := ""
				for _k in range(word_len):
					word += chars[helper.random_int(0, chars.length() - 1)]
				words.append(word)
			var content: String = " ".join(words)

			var word_count: int = _validator.count_words(content)
			var is_valid: bool = _validator.is_within_word_limit(content)

			if word_count <= 60:
				assert_true(
					is_valid,
					"Content with %d words (≤60) should pass but failed" % word_count
				)
			else:
				assert_false(
					is_valid,
					"Content with %d words (>60) should fail but passed" % word_count
				)
	)


## Property: Empty and whitespace-only content always passes the word limit.
func test_empty_content_within_limit() -> void:
	run_property(
		"Empty or whitespace-only content always passes word limit check",
		func(_i: int):
			# Generate various empty/whitespace strings
			var spaces := ""
			var num_spaces: int = helper.random_int(0, 20)
			for _j in range(num_spaces):
				spaces += " "

			var word_count: int = _validator.count_words(spaces)
			var is_valid: bool = _validator.is_within_word_limit(spaces)

			assert_eq(
				word_count,
				0,
				"Whitespace-only string should have 0 words but got %d" % word_count
			)
			assert_true(
				is_valid,
				"Whitespace-only string should always pass word limit"
			)
	)
