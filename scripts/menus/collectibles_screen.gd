## Collectibles screen: shows collected items grouped by level.
## For each level displays coins collected/total, keys collected/total,
## and whether the hidden special object was found.
extends Control


# --- Constants ---

## Maps level IDs to their display names in Spanish.
const LEVEL_NAMES: Dictionary = {
	"egypt": "Egipto",
	"france": "Francia",
	"mexico": "México",
	"china": "China",
}

## Default total collectibles per level (can be overridden by level data).
const DEFAULT_TOTAL_COINS: int = 10
const DEFAULT_TOTAL_KEYS: int = 2

## Ordered level IDs for display.
const LEVEL_ORDER: Array[String] = [
	"egypt", "france", "mexico", "china"
]


# --- Node References ---

@onready var _collectibles_container: VBoxContainer = %CollectiblesContainer
@onready var _back_button: BaseButton = %BackButton


# --- Lifecycle ---

func _ready() -> void:
	_populate_collectibles()
	_back_button.pressed.connect(_on_back_pressed)


# --- Private Functions ---

## Populates the collectibles container with grouped level data.
func _populate_collectibles() -> void:
	# Clear any existing children
	for child in _collectibles_container.get_children():
		child.queue_free()

	var save_mgr := _get_save_manager()
	if save_mgr == null:
		push_warning("CollectiblesScreen: SaveManager not available.")
		var error_label := Label.new()
		error_label.text = "Error: No se pudieron cargar los coleccionables."
		error_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_collectibles_container.add_child(error_label)
		return

	var save_data: Dictionary = save_mgr.get_save_data()
	var levels_data: Dictionary = save_data.get("levels", {})

	for level_id in LEVEL_ORDER:
		var level_name: String = LEVEL_NAMES.get(level_id, level_id)
		var level_info: Dictionary = levels_data.get(level_id, {})

		# Level header
		var header := Label.new()
		header.text = "— %s —" % level_name
		header.add_theme_font_size_override("font_size", 20)
		header.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_collectibles_container.add_child(header)

		# Coins info
		var coins_collected: Array = level_info.get("coins_collected", [])
		var coins_count: int = coins_collected.size()
		var coins_label := Label.new()
		coins_label.text = "  Monedas: %d / %d" % [coins_count, DEFAULT_TOTAL_COINS]
		coins_label.add_theme_font_size_override("font_size", 16)
		coins_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_collectibles_container.add_child(coins_label)

		# Keys info
		var keys_collected: Array = level_info.get("keys_collected", [])
		var keys_count: int = keys_collected.size()
		var keys_label := Label.new()
		keys_label.text = "  Llaves: %d / %d" % [keys_count, DEFAULT_TOTAL_KEYS]
		keys_label.add_theme_font_size_override("font_size", 16)
		keys_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_collectibles_container.add_child(keys_label)

		# Special object info
		var special_found: bool = level_info.get("special_found", false)
		var special_label := Label.new()
		if special_found:
			special_label.text = "  Objeto especial: Encontrado ✓"
		else:
			special_label.text = "  Objeto especial: No encontrado"
		special_label.add_theme_font_size_override("font_size", 16)
		special_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_collectibles_container.add_child(special_label)

		# Spacer between levels
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 10)
		_collectibles_container.add_child(spacer)


## Navigates back to the main menu.
func _on_back_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr:
		game_mgr.transition_to_scene("res://scenes/menus/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


## Retrieves the SaveManager autoload safely.
func _get_save_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("SaveManager"):
		return root.get_node("SaveManager")
	return null


## Retrieves the GameManager autoload safely.
func _get_game_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("GameManager"):
		return root.get_node("GameManager")
	return null
