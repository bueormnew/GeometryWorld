## Pruebas unitarias para el sistema de salas de clase y conexión con base de datos.
extends GutTest

const QuestionManagerScript = preload("res://autoload/question_manager.gd")
const LevelManagerScript = preload("res://autoload/level_manager.gd")

var _qm: Node
var _lm: Node


func before_each() -> void:
	_qm = Node.new()
	_qm.set_script(QuestionManagerScript)
	add_child(_qm)

	_lm = Node.new()
	_lm.set_script(LevelManagerScript)
	add_child(_lm)


func after_each() -> void:
	if _qm and is_instance_valid(_qm):
		_qm.queue_free()
	_qm = null

	if _lm and is_instance_valid(_lm):
		_lm.queue_free()
	_lm = null


func test_question_manager_load_sala_questions() -> void:
	var sample_questions: Dictionary = {
		"egypt": [
			{
				"id": 1,
				"question_text": "¿Cuántos lados tiene un rectángulo?",
				"options": ["3", "4", "5", "6"],
				"correct_indices": [1],
				"feedback_correct": "Correcto",
				"feedback_incorrect": "Incorrecto"
			},
			{
				"id": 2,
				"question_text": "¿Qué es un triángulo?",
				"options": ["3 lados", "4 lados"],
				"correct_indices": [0],
				"feedback_correct": "Bien",
				"feedback_incorrect": "Mal"
			}
		],
		"rome": [
			{
				"id": 3,
				"question_text": "Área de un cuadrado de lado 5",
				"options": ["20", "25"],
				"correct_indices": [1],
				"feedback_correct": "25 cm2",
				"feedback_incorrect": "Incorrecto"
			}
		]
	}

	var count: int = _qm.load_sala_questions(sample_questions)
	assert_eq(count, 3, "Debe reportar 3 preguntas cargadas")

	var egypt_q = _qm.get_questions_for_level("egypt")
	assert_eq(egypt_q.size(), 2, "Egipto debe tener 2 preguntas cargadas")
	assert_eq(egypt_q[0].question_text, "¿Cuántos lados tiene un rectángulo?")
	assert_eq(egypt_q[0].options.size(), 4)
	assert_eq(egypt_q[0].correct_indices, [1])

	# Restaurar
	_qm.restore_default_questions()
	var restored_egypt = _qm.get_questions_for_level("egypt")
	assert_eq(restored_egypt.size(), 2, "Egipto debe tener sus preguntas por defecto restauradas")


func test_level_manager_configure_sala_levels() -> void:
	# Regla pedagógica: 8 preguntas -> 4 niveles (2 preguntas por nivel)
	var active_4 = _lm.configure_sala_levels({}, 8)
	assert_eq(active_4.size(), 4, "8 preguntas deben habilitar exactamente 4 niveles")
	assert_true(_lm.is_level_active_in_sala("egypt"))
	assert_true(_lm.is_level_active_in_sala("china"))
	assert_false(_lm.is_level_active_in_sala("sydney"), "Sídney no debe estar activo con 8 preguntas")
	assert_true(_lm.is_level_unlocked("egypt"), "El primer nivel debe estar desbloqueado")
	assert_false(_lm.is_level_unlocked("rome"), "El segundo nivel debe arrancar bloqueado")

	# Regla pedagógica: 20 preguntas -> 5 niveles
	var active_5 = _lm.configure_sala_levels({}, 20)
	assert_eq(active_5.size(), 5, "20 preguntas deben habilitar los 5 niveles")
	assert_true(_lm.is_level_active_in_sala("sydney"), "Sídney debe estar activo con 20 preguntas")

	# Restaurar
	_lm.restore_default_levels()
	assert_true(_lm.is_level_active_in_sala("sydney"), "En modo normal todos los niveles son válidos")
