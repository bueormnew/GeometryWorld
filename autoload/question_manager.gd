## Loads and evaluates geometry questions from bundled resources.
## The explicit preloads are essential: dynamic directory scans can omit these
## resources from a packaged Windows export.
extends Node

# --- Signals ---

## Emitted after a question is evaluated via evaluate_answer.
signal question_answered(correct: bool, question_data: QuestionResource)

# --- Constants ---

## Level IDs that the manager will attempt to load questions for.
const LEVEL_IDS: Array[String] = [
	"egypt", "rome", "mexico", "china", "sydney"
]

## Each active campaign question is referenced directly so Godot packs it.
const QUESTION_BANK: Dictionary = {
	"egypt": [
		preload("res://resources/questions/egypt/question_1.tres"),
		preload("res://resources/questions/egypt/question_2.tres"),
	],
	"rome": [
		preload("res://resources/questions/rome/question_1.tres"),
		preload("res://resources/questions/rome/question_2.tres"),
	],
	"mexico": [
		preload("res://resources/questions/mexico/question_1.tres"),
		preload("res://resources/questions/mexico/question_2.tres"),
	],
	"china": [
		preload("res://resources/questions/china/question_1.tres"),
		preload("res://resources/questions/china/question_2.tres"),
	],
	"sydney": [
		preload("res://resources/questions/sydney/question_1.tres"),
		preload("res://resources/questions/sydney/question_2.tres"),
	],
}

# --- Private Variables ---

## Internal cache: level_id -> Array[QuestionResource]
var _questions_cache: Dictionary = {}


# --- Lifecycle ---


func _ready() -> void:
	_scan_all_levels()


# --- Public Functions ---

## Returns all cached questions for the given level.
## Returns an empty array if the level_id is unknown.
## Parameters:
##   level_id: String - the level identifier to look up questions for.
func get_questions_for_level(level_id: String) -> Array[QuestionResource]:
	if _questions_cache.has(level_id):
		return _questions_cache[level_id]

	push_warning("QuestionManager: No questions cached for level '%s'" % level_id)
	var empty: Array[QuestionResource] = []
	return empty


## Evaluates whether the selected indices match the question's correct_indices.
## Comparison is order-independent (set equality).
## Emits question_answered signal with the result.
## Parameters:
##   question: QuestionResource - the question being evaluated.
##   selected: Array[int] - the indices of the options the player selected.
## Returns: bool - true if the answer is correct.
func evaluate_answer(question: QuestionResource, selected: Array[int]) -> bool:
	var correct := _arrays_equal_as_sets(selected, question.correct_indices)
	question_answered.emit(correct, question)
	return correct


## Returns the question at the given index for the specified level.
## Returns null if the level has no questions or the index is out of bounds.
## Parameters:
##   level_id: String - the level identifier.
##   index: int - the zero-based index of the question.
## Returns: QuestionResource or null.
func get_question_at_index(level_id: String, index: int) -> QuestionResource:
	var questions := get_questions_for_level(level_id)
	if index < 0 or index >= questions.size():
		return null
	return questions[index]


## Carga preguntas dinámicas recibidas desde la base de datos para una sala de clase.
## Convierte los diccionarios en QuestionResource y aplica la regla pedagógica:
## si hay 20 preguntas o más, las baraja aleatoriamente para que cada alumno reciba preguntas distintas.
## Retorna la cantidad total de preguntas cargadas.
func load_sala_questions(questions_by_level: Dictionary) -> int:
	_questions_cache.clear()
	var total_count: int = 0

	# 1. Contar total de preguntas
	for lkey in questions_by_level.keys():
		var q_list: Array = questions_by_level.get(lkey, [])
		total_count += q_list.size()

	var should_shuffle: bool = (total_count >= 20)

	# 2. Convertir cada pregunta a QuestionResource
	for level_id in LEVEL_IDS:
		var q_list: Array = questions_by_level.get(level_id, [])
		var resources: Array[QuestionResource] = []

		for q_data in q_list:
			if not q_data is Dictionary:
				continue
			var qr := QuestionResource.new()
			qr.question_text = str(q_data.get("question_text", ""))
			
			var opts: Array = q_data.get("options", [])
			var str_opts: Array[String] = []
			for opt in opts:
				str_opts.append(str(opt))
			qr.options = str_opts

			var corr: Array = q_data.get("correct_indices", [])
			var int_corr: Array[int] = []
			for c in corr:
				int_corr.append(int(c))
			qr.correct_indices = int_corr

			qr.feedback_correct = str(q_data.get("feedback_correct", ""))
			qr.feedback_incorrect = str(q_data.get("feedback_incorrect", ""))
			qr.time_limit = float(q_data.get("time_limit", 0.0))
			qr.question_type = QuestionResource.QuestionType.SINGLE

			resources.append(qr)

		if should_shuffle and resources.size() > 1:
			# Barajar para que cada alumno tenga una combinación distinta
			resources.shuffle()

		_questions_cache[level_id] = resources

	return total_count


## Restaura las preguntas bundled por defecto de la campaña.
func restore_default_questions() -> void:
	_scan_all_levels()


# --- Private Functions ---

## Caches the question resources already bundled in the project.
func _scan_all_levels() -> void:
	for level_id in LEVEL_IDS:
		var questions: Array[QuestionResource] = []
		var bundled_questions: Array = QUESTION_BANK.get(level_id, [])
		for resource in bundled_questions:
			if resource is QuestionResource:
				questions.append(resource as QuestionResource)
			else:
				push_error("QuestionManager: Invalid bundled question for level '%s'." % level_id)
		_questions_cache[level_id] = questions


## Compares two int arrays as sets (same elements, order-independent).
## Returns true if they contain exactly the same elements.
func _arrays_equal_as_sets(a: Array[int], b: Array[int]) -> bool:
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
