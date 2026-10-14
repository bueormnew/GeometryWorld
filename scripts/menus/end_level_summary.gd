## End-of-Level Summary screen.
## Displays level performance statistics, calculates score and star rating,
## persists best score via SaveManager, and returns to World Map on confirm.
extends Control

# --- Constants ---

const WORLD_MAP_SCENE: String = "res://scenes/menus/world_map.tscn"

# --- Node References ---

@onready var _lbl_tiempo: Label = %LblTiempo
@onready var _lbl_monedas: Label = %LblMonedas
@onready var _lbl_enemigos: Label = %LblEnemigos
@onready var _lbl_vidas: Label = %LblVidas
@onready var _lbl_coleccionables: Label = %LblColeccionables
@onready var _lbl_respuestas_correctas: Label = %LblRespuestasCorrectas
@onready var _lbl_respuestas_incorrectas: Label = %LblRespuestasIncorrectas
@onready var _lbl_puntaje: Label = %LblPuntaje
@onready var _lbl_estrellas: Label = %LblEstrellas
@onready var _lbl_consejo: Label = %LblConsejo
@onready var _lbl_pending: Label = %LblPendingObjectives
@onready var _btn_confirmar: BaseButton = %BtnConfirmar

# --- Private Variables ---

var _level_id: String = ""


# --- Lifecycle ---

func _ready() -> void:
	_btn_confirmar.pressed.connect(_on_confirm_pressed)
	_setup_button_animation(_btn_confirmar)

	# Read completion data from GameManager if available.
	var game_mgr := _get_game_manager()
	if game_mgr and not game_mgr.level_completion_data.is_empty():
		show_summary(game_mgr.level_completion_data)


# --- Public Functions ---

## Shows the end-of-level summary with performance data.
func show_summary(data: Dictionary) -> void:
	_level_id = data.get("level_id", "")

	var completion_time: float = data.get("completion_time", 0.0)
	var coins_collected: int = data.get("coins_collected", 0)
	var coins_total: int = data.get("coins_total", 0)
	var enemies_defeated: int = data.get("enemies_defeated", 0)
	var enemies_total: int = data.get("enemies_total", 0)
	var remaining_lives: int = data.get("remaining_lives", 0)
	var collectibles_found: int = data.get("collectibles_found", 0)
	var collectibles_total: int = data.get("collectibles_total", 0)
	var correct_answers: int = data.get("correct_answers", 0)
	var incorrect_answers: int = data.get("incorrect_answers", 0)
	var total_questions: int = data.get("total_questions", 0)
	var par_time: float = data.get("par_time", 60.0)

	# Calculate score and stars using Scoring utility
	var scoring := Scoring.new()
	var total_score: int = scoring.calculate_total_score(
		coins_collected, coins_total,
		enemies_defeated, enemies_total,
		correct_answers, total_questions,
		completion_time, par_time
	)
	var star_rating: int = scoring.calculate_star_rating(total_score)

	# Update UI labels
	_lbl_tiempo.text = "⏱ Tiempo: %s" % _format_time(completion_time)
	_lbl_monedas.text = "🪙 Monedas: %d / %d" % [coins_collected, coins_total]
	_lbl_enemigos.text = "👾 Enemigos: %d / %d" % [enemies_defeated, enemies_total]
	_lbl_vidas.text = "❤️ Vidas restantes: %d" % remaining_lives
	_lbl_coleccionables.text = "🔑 Coleccionables: %d / %d" % [collectibles_found, collectibles_total]
	_lbl_respuestas_correctas.text = "✓ Correctas: %d" % correct_answers
	_lbl_respuestas_incorrectas.text = "✗ Incorrectas: %d" % incorrect_answers
	_lbl_puntaje.text = "🏆 Puntaje: %d%%" % total_score
	_lbl_estrellas.text = "Estrellas: %s" % _format_stars(star_rating)

	# Next level advice tips
	var next_tips: Dictionary = {
		"egypt":  "💡 PRÓXIMA PARADA: En Roma practicarás áreas de círculos, arcos y figuras compuestas.",
		"rome":   "💡 PRÓXIMA PARADA: En México descubrirás perímetros y figuras de la arquitectura mesoamericana.",
		"mexico": "💡 PRÓXIMA PARADA: En China pondrás en práctica polígonos, áreas y perímetros.",
		"china":  "💡 PRÓXIMA PARADA: En Sídney explorarás esferas, parábolas y ángulos en la arquitectura moderna.",
		"sydney": "🎉 ¡Felicidades! Has completado el recorrido por los cinco destinos del mundo."
	}
	if _lbl_consejo:
		_lbl_consejo.text = next_tips.get(_level_id, "")

	# Persist via SaveManager only if new score > existing best score
	_persist_score_if_better(total_score, star_rating)

	# Mostrar objetivos pendientes si el jugador no cumplió todo
	_show_pending_objectives(data)

	visible = true


# --- Private Functions ---

func _setup_button_animation(btn: BaseButton) -> void:
	btn.pivot_offset = btn.size / 2.0 if btn.size != Vector2.ZERO else Vector2(140, 32)
	btn.mouse_entered.connect(func():
		AudioManager.play_sfx("button_press")
		var tween := create_tween()
		tween.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.1)
	)
	btn.mouse_exited.connect(func():
		var tween := create_tween()
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)


func _format_time(time_seconds: float) -> String:
	var total_seconds: int = int(time_seconds)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _format_stars(stars: int) -> String:
	var filled: String = "★".repeat(stars)
	var empty: String = "☆".repeat(3 - stars)
	return filled + empty


func _persist_score_if_better(new_score: int, star_rating: int) -> void:
	if _level_id.is_empty():
		push_warning("EndLevelSummary: No level_id provided. Cannot persist score.")
		return

	var save_mgr := _get_save_manager()
	if save_mgr == null:
		push_error("EndLevelSummary: SaveManager not available. Cannot persist score.")
		return

	var save_data: Dictionary = save_mgr.get_save_data()
	if not save_data.has("levels") or not save_data["levels"] is Dictionary:
		push_error("EndLevelSummary: Save data missing 'levels' key.")
		return

	var levels_data: Dictionary = save_data["levels"]
	if not levels_data.has(_level_id) or not levels_data[_level_id] is Dictionary:
		push_warning("EndLevelSummary: Level '%s' not found in save data." % _level_id)
		return

	var level_data: Dictionary = levels_data[_level_id]
	var existing_best: int = level_data.get("best_score", 0)

	var scoring := Scoring.new()
	if scoring.should_save_score(new_score, existing_best):
		level_data["best_score"] = new_score
		level_data["star_rating"] = star_rating
		level_data["completed"] = true
		levels_data[_level_id] = level_data
		save_mgr.update_save_data("levels", levels_data)
		save_mgr.save_game()


## Construye y muestra un mensaje con los objetivos que el jugador no cumplió.
## Las preguntas sin responder se muestran como bloqueo obligatorio.
func _show_pending_objectives(data: Dictionary) -> void:
	if _lbl_pending == null:
		return

	var coins_collected: int    = data.get("coins_collected", 0)
	var coins_total: int        = data.get("coins_total", 0)
	var enemies_defeated: int   = data.get("enemies_defeated", 0)
	var enemies_total: int      = data.get("enemies_total", 0)
	var collectibles_found: int = data.get("collectibles_found", 0)
	var collectibles_total: int = data.get("collectibles_total", 0)
	var correct_answers: int    = data.get("correct_answers", 0)
	var incorrect_answers: int  = data.get("incorrect_answers", 0)
	var total_questions: int    = data.get("total_questions", 0)

	# Separar preguntas obligatorias de mejoras opcionales
	var obligatory: Array[String] = []
	var optional: Array[String] = []

	# Preguntas: son el requisito principal del nivel
	if total_questions > 0:
		var not_answered: int = total_questions - correct_answers - incorrect_answers
		if not_answered > 0:
			obligatory.append("❓ Preguntas sin responder: %d de %d — ¡debes responderlas para avanzar!" % [not_answered, total_questions])
		elif incorrect_answers > 0:
			obligatory.append("❌ Preguntas incorrectas: %d de %d — intenta nuevamente para avanzar." % [incorrect_answers, total_questions])

	# Objetivos opcionales de mejora de puntaje
	if coins_total > 0 and coins_collected < coins_total:
		optional.append("🪙 Monedas: recolectaste %d de %d" % [coins_collected, coins_total])

	if enemies_total > 0 and enemies_defeated < enemies_total:
		optional.append("👾 Enemigos: derrotaste %d de %d" % [enemies_defeated, enemies_total])

	if collectibles_total > 0 and collectibles_found < collectibles_total:
		optional.append("🔑 Coleccionables: encontraste %d de %d" % [collectibles_found, collectibles_total])

	# Si no hay nada pendiente, ocultar
	if obligatory.is_empty() and optional.is_empty():
		_lbl_pending.text = ""
		_lbl_pending.visible = false
		return

	# Construir mensaje
	var msg_parts: Array[String] = []

	if not obligatory.is_empty():
		msg_parts.append("⚠ PENDIENTE OBLIGATORIO:\n" + "\n".join(obligatory))

	if not optional.is_empty():
		msg_parts.append("📋 Para mejorar tu puntaje:\n" + "\n".join(optional))

	_lbl_pending.text = "\n\n".join(msg_parts)

	# Colorear en naranja fuerte si hay obligatorio, amarillo suave si solo opcional
	if not obligatory.is_empty():
		_lbl_pending.add_theme_color_override("font_color", Color(1.0, 0.45, 0.1, 1.0))
	else:
		_lbl_pending.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))

	_lbl_pending.visible = true


func _on_confirm_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr != null:
		game_mgr.change_state(game_mgr.GameState.WORLD_MAP)
		game_mgr.transition_to_scene(WORLD_MAP_SCENE)
	else:
		get_tree().change_scene_to_file(WORLD_MAP_SCENE)


func _get_save_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("SaveManager"):
		return root.get_node("SaveManager")
	return null


func _get_game_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("GameManager"):
		return root.get_node("GameManager")
	return null
