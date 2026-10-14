# Feature: geometry-world, Property 4: Star rating threshold mapping
## Validates: Requirements 12.4
##
## For any integer score percentage in the range [0, 100], the calculate_star_rating
## function SHALL return: 0 when score is in [0, 49], 1 when score is in [50, 69],
## 2 when score is in [70, 89], and 3 when score is in [90, 100].
extends "res://tests/helpers/property_test_base.gd"


const ScoringScript = preload("res://scripts/levels/scoring.gd")

## Scoring instance under test.
var _scoring: RefCounted


func before_all() -> void:
	super.before_all()
	_scoring = ScoringScript.new()


func after_all() -> void:
	_scoring = null


func test_star_rating_threshold_mapping() -> void:
	run_property(
		"calculate_star_rating maps score to correct star band",
		func(_i: int):
			# Generate a random score percentage in [0, 100]
			var score: int = helper.random_int(0, 100)

			# Get the actual star rating from the scoring system
			var actual_stars: int = _scoring.calculate_star_rating(score)

			# Compute expected star rating based on threshold bands
			var expected_stars: int = _expected_star_rating(score)

			assert_eq(actual_stars, expected_stars,
				"calculate_star_rating(%d) should be %d but got %d" % [
					score, expected_stars, actual_stars])
	)


## Computes the expected star rating based on the defined threshold bands.
func _expected_star_rating(score_percentage: int) -> int:
	if score_percentage >= 90:
		return 3
	elif score_percentage >= 70:
		return 2
	elif score_percentage >= 50:
		return 1
	else:
		return 0
