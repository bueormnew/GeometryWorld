# Feature: geometry-world, Property 2: Question evaluation correctness
## Validates: Requirements 6.8
##
## For any QuestionResource with a valid correct_indices array and for any array
## of selected option indices, the evaluate_answer function SHALL return true if
## and only if the selected indices match the correct_indices exactly (same elements
## regardless of order, no extra, no missing).
extends "res://tests/helpers/property_test_base.gd"


## Reference to a QuestionManager instance for calling evaluate_answer.
var _qm: Node


func before_all() -> void:
	super.before_all()
	# Instantiate QuestionManager directly as a Node with its script.
	# We skip _ready() scanning (no real question files needed for this test).
	var qm_script = load("res://autoload/question_manager.gd")
	_qm = Node.new()
	_qm.set_script(qm_script)
	_qm.name = "QuestionManagerTest"
	# Add as child so it has access to the tree (but _ready won't re-scan
	# since the node was already initialized before add_child).
	add_child(_qm)


func after_all() -> void:
	if _qm != null:
		_qm.queue_free()
		_qm = null


func test_evaluate_answer_correctness() -> void:
	run_property(
		"evaluate_answer returns true iff selected matches correct_indices as sets",
		func(_i: int):
			# Generate random question data
			var q_data: Dictionary = helper.random_question_data()

			# Create a QuestionResource instance from the generated data
			var question := QuestionResource.new()
			question.question_text = q_data["question_text"]
			question.options = q_data["options"]
			question.correct_indices = q_data["correct_indices"]

			var num_options: int = q_data["options"].size()

			# Generate random selected indices
			var selected: Array[int] = helper.random_selected_indices(num_options)

			# Evaluate the answer using QuestionManager
			var result: bool = _qm.evaluate_answer(question, selected)

			# Compute expected result: true iff selected and correct_indices are
			# equal as sets (same elements regardless of order)
			var expected: bool = _sets_equal(selected, question.correct_indices)

			assert_eq(result, expected,
				"evaluate_answer(%s, %s) should be %s but got %s" % [
					str(question.correct_indices), str(selected),
					str(expected), str(result)])
	)


## Compares two int arrays as sets (same elements, order-independent).
func _sets_equal(a: Array[int], b: Array[int]) -> bool:
	if a.size() != b.size():
		return false

	var sorted_a := a.duplicate()
	sorted_a.sort()
	var sorted_b := b.duplicate()
	sorted_b.sort()

	for i in range(sorted_a.size()):
		if sorted_a[i] != sorted_b[i]:
			return false

	return true
