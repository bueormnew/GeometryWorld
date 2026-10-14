# Feature: geometry-world, Property 3: Score calculation produces valid weighted percentage
## Validates: Requirements 9.5, 12.3
##
## For any non-negative integers coins_collected ≤ coins_total,
## enemies_defeated ≤ enemies_total, correct_answers ≤ total_questions,
## and for any positive completion_time and par_time, the calculate_total_score
## function SHALL return an integer between 0 and 100 inclusive, computed as
## the weighted sum of four components each at 25% weight.
extends "res://tests/helpers/property_test_base.gd"


const ScoringScript = preload("res://scripts/levels/scoring.gd")

## Scoring utility instance.
var _scoring: RefCounted


func before_all() -> void:
	super.before_all()
	_scoring = ScoringScript.new()


func after_all() -> void:
	_scoring = null


func test_score_calculation_produces_valid_weighted_percentage() -> void:
	run_property_with_generator(
		"calculate_total_score returns integer in [0, 100] matching weighted formula",
		func() -> Dictionary:
			return helper.random_score_inputs(),
		func(inputs: Dictionary):
			var result: int = _scoring.calculate_total_score(
				inputs["coins_collected"], inputs["coins_total"],
				inputs["enemies_defeated"], inputs["enemies_total"],
				inputs["correct_answers"], inputs["total_questions"],
				inputs["completion_time"], inputs["par_time"]
			)

			# Property 1: Result is an integer in [0, 100]
			assert_true(result >= 0 and result <= 100,
				"Score %d should be in [0, 100] for inputs: %s" % [result, str(inputs)])

			# Property 2: Result matches the expected formula
			# (4 components at 25% each)
			var coin_pct := _safe_pct(inputs["coins_collected"], inputs["coins_total"])
			var enemy_pct := _safe_pct(inputs["enemies_defeated"], inputs["enemies_total"])
			var question_pct := _safe_pct(inputs["correct_answers"], inputs["total_questions"])
			var time_pct := _expected_time_bonus(inputs["completion_time"], inputs["par_time"])

			var expected_raw := (coin_pct * 0.25 + enemy_pct * 0.25 + question_pct * 0.25 + time_pct * 0.25)
			var expected: int = int(clamp(expected_raw * 100, 0, 100))

			assert_eq(result, expected,
				"Score %d should equal expected %d for inputs: %s" % [result, expected, str(inputs)])
	)


## Safely calculates percentage matching the Scoring class logic.
func _safe_pct(collected: int, total: int) -> float:
	if total <= 0:
		return 0.0
	return float(collected) / float(total)


## Calculates expected time bonus matching the Scoring class piecewise logic.
func _expected_time_bonus(completion_time: float, par_time: float) -> float:
	if par_time <= 0.0:
		return 0.0
	if completion_time <= par_time:
		return 1.0
	elif completion_time >= par_time * 2.0:
		return 0.0
	else:
		return 1.0 - (completion_time - par_time) / par_time
