# Feature: geometry-world, Property 5: Time bonus piecewise linear function
## Validates: Requirements 12.7
##
## For any positive completion_time and positive par_time:
## if completion_time <= par_time, time bonus SHALL be 1.0;
## if completion_time >= 2 * par_time, time bonus SHALL be 0.0;
## otherwise, time bonus SHALL equal 1.0 - (completion_time - par_time) / par_time,
## producing a value strictly between 0.0 and 1.0.
extends "res://tests/helpers/property_test_base.gd"


const ScoringScript = preload("res://scripts/levels/scoring.gd")

## Scoring instance under test.
var _scoring: RefCounted


func before_all() -> void:
	super.before_all()
	_scoring = ScoringScript.new()


func after_all() -> void:
	_scoring = null


func test_time_bonus_piecewise_linear() -> void:
	run_property(
		"time bonus follows piecewise linear formula",
		func(_i: int):
			var pair: Dictionary = helper.random_time_pair()
			var completion_time: float = pair["completion_time"]
			var par_time: float = pair["par_time"]

			var result: float = _scoring.calculate_time_bonus(completion_time, par_time)

			# Check piecewise correctness
			if completion_time <= par_time:
				assert_eq(result, 1.0,
					"completion_time (%.4f) <= par_time (%.4f) should give 1.0, got %.6f" % [
						completion_time, par_time, result])
			elif completion_time >= 2.0 * par_time:
				assert_eq(result, 0.0,
					"completion_time (%.4f) >= 2*par_time (%.4f) should give 0.0, got %.6f" % [
						completion_time, par_time, result])
			else:
				var expected: float = 1.0 - (completion_time - par_time) / par_time
				assert_almost_eq(result, expected, 0.0001,
					"linear region: expected %.6f, got %.6f (ct=%.4f, pt=%.4f)" % [
						expected, result, completion_time, par_time])

			# Result is always in [0.0, 1.0]
			assert_true(result >= 0.0 and result <= 1.0,
				"time bonus must be in [0.0, 1.0], got %.6f (ct=%.4f, pt=%.4f)" % [
					result, completion_time, par_time])
	)
