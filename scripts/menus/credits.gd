## Credits screen: displays developer information.
## Simple informational screen with a back button to the main menu.
extends Control


# --- Node References ---

@onready var _back_button: BaseButton = %BackButton


# --- Lifecycle ---

func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)


# --- Private Functions ---

## Navigates back to the main menu.
func _on_back_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr:
		game_mgr.transition_to_scene("res://scenes/menus/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


## Retrieves the GameManager autoload safely.
func _get_game_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("GameManager"):
		return root.get_node("GameManager")
	return null
