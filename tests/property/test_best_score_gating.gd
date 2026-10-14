# Feature: geometry-world, Property 7: Save best-score gating
## Validates: Requirements 12.5
##
## For any pair of scores (new_score, existing_best_score), the SaveManager
## SHALL persist the new score if and only if new_score > existing_best_score.
## When new_score <= existing_best_score, the stored best_score SHALL remain unchanged.
extends "res://tests/helpers/property_test_base.gd"


var scoring: Scoring


func before_all() -> void:
	super.before_all()
	scoring = Scoring.new()


func test_best_score_gating() -> void:
	run_property(
		"Save best-score gating: new score persists iff new_score > existing_best_score",
		func(_i: int):
			var pair: Dictionary = helper.random_score_pair()
			var new_score: int = pair["new_score"]
			var existing_best: int = pair["existing_best_score"]

			var should_save: bool = scoring.should_save_score(new_score, existing_best)
			var expected: bool = new_score > existing_best

			assert_eq(
				should_save,
				expected,
				"should_save_score(%d, %d) should be %s but got %s" % [
					new_score, existing_best, expected, should_save
				]
			)
	)
