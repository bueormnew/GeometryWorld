## Statistics screen: displays all StatsManager tracked stats with labels and values.
## Each statistic is shown on a separate line with its label and numeric value.
extends Control


# --- Constants ---

## Maps stat keys to their display labels in Spanish.
const STAT_LABELS: Dictionary = {
	"total_play_time": "Tiempo total de juego (segundos)",
	"total_coins": "Monedas totales recolectadas",
	"total_enemies_defeated": "Enemigos derrotados en total",
	"questions_correct": "Preguntas respondidas correctamente",
	"questions_incorrect": "Preguntas respondidas incorrectamente",
	"levels_completed": "Niveles completados",
	"total_stars": "Estrellas totales obtenidas",
}


# --- Node References ---

@onready var _stats_container: VBoxContainer = %StatsContainer
@onready var _back_button: BaseButton = %BackButton


# --- Lifecycle ---

func _ready() -> void:
	_populate_stats()
	_back_button.pressed.connect(_on_back_pressed)


# --- Private Functions ---

## Populates the stats container with labels showing each statistic.
func _populate_stats() -> void:
	# Clear any existing children
	for child in _stats_container.get_children():
		child.queue_free()

	var stats_mgr := _get_stats_manager()
	if stats_mgr == null:
		push_warning("Statistics: StatsManager not available.")
		var error_label := Label.new()
		error_label.text = "Error: No se pudieron cargar las estadísticas."
		error_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_stats_container.add_child(error_label)
		return

	var all_stats: Dictionary = stats_mgr.get_all_stats()

	for stat_key in STAT_LABELS.keys():
		var value: int = all_stats.get(stat_key, 0)
		var display_label: String = STAT_LABELS[stat_key]

		var stat_label := Label.new()
		stat_label.text = "%s: %d" % [display_label, value]
		stat_label.add_theme_font_size_override("font_size", 18)
		stat_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_stats_container.add_child(stat_label)


## Navigates back to the main menu.
func _on_back_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr:
		game_mgr.transition_to_scene("res://scenes/menus/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


## Retrieves the StatsManager autoload safely.
func _get_stats_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("StatsManager"):
		return root.get_node("StatsManager")
	return null


## Retrieves the GameManager autoload safely.
func _get_game_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("GameManager"):
		return root.get_node("GameManager")
	return null
