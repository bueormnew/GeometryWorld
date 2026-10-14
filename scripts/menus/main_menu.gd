## Script del menú principal. Muestra las opciones de navegación y gestiona
## la transición a las distintas pantallas del juego.
## Al seleccionar Salir, guarda la partida y cierra la aplicación.
extends Control

# --- Constants ---

const WORLD_MAP_PATH: String = "res://scenes/menus/world_map.tscn"
const COLLECTIBLES_PATH: String = "res://scenes/menus/collectibles_screen.tscn"
const STATISTICS_PATH: String = "res://scenes/menus/statistics.tscn"
const SETTINGS_PATH: String = "res://scenes/menus/settings.tscn"
const CREDITS_PATH: String = "res://scenes/menus/credits.tscn"
const MENU_MUSIC_PATH: String = "res://assets/audio/music/menu.wav"
const CHARACTER_MODAL_SCENE = preload("res://scenes/ui/character_select_modal.tscn")

# --- Node References ---

@onready var _btn_play: BaseButton = %BtnPlay
@onready var _btn_configuration: BaseButton = %BtnConfiguration
@onready var _btn_exit: BaseButton = %BtnExit

@onready var _btn_collectibles: BaseButton = get_node_or_null("%BtnCollectibles")
@onready var _btn_statistics: BaseButton = get_node_or_null("%BtnStatistics")
@onready var _btn_credits: BaseButton = get_node_or_null("%BtnCredits")


# --- Lifecycle ---

func _ready() -> void:
	_connect_buttons()
	_setup_button_animations()
	_play_menu_music()
	GameManager.change_state(GameManager.GameState.MENU)
	_check_first_time_character_selection()


# --- Private Functions ---

## Connects all button pressed signals to their respective handler functions.
func _connect_buttons() -> void:
	if _btn_play:
		_btn_play.pressed.connect(_on_play_pressed)
	if _btn_configuration:
		_btn_configuration.pressed.connect(_on_configuration_pressed)
	if _btn_exit:
		_btn_exit.pressed.connect(_on_exit_pressed)

	if _btn_collectibles:
		_btn_collectibles.pressed.connect(_on_collectibles_pressed)
	if _btn_statistics:
		_btn_statistics.pressed.connect(_on_statistics_pressed)
	if _btn_credits:
		_btn_credits.pressed.connect(_on_credits_pressed)


## Adds dynamic micro-animations (scale on hover/press) and SFX to main menu buttons.
func _setup_button_animations() -> void:
	var buttons: Array[BaseButton] = [_btn_play, _btn_configuration, _btn_exit]
	for btn in buttons:
		if not btn:
			continue
		btn.pivot_offset = btn.custom_minimum_size / 2.0
		btn.mouse_entered.connect(func():
			AudioManager.play_sfx("button_press")
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func():
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		)
		btn.button_down.connect(func():
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(0.95, 0.95), 0.05)
		)
		btn.button_up.connect(func():
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.05)
		)


## Requests AudioManager to play the menu music track.
func _play_menu_music() -> void:
	AudioManager.play_music(MENU_MUSIC_PATH)


## Comprueba si el jugador ya eligió personaje por primera vez. Si no, muestra el modal.
func _check_first_time_character_selection() -> void:
	if not SettingsManager.is_character_selected():
		var modal = CHARACTER_MODAL_SCENE.instantiate()
		add_child(modal)


## Handler: navigates to the World Map scene.
func _on_play_pressed() -> void:
	AudioManager.play_sfx("button_press")
	if not SettingsManager.is_character_selected():
		var modal = CHARACTER_MODAL_SCENE.instantiate()
		modal.character_chosen.connect(func(_gender: String):
			GameManager.transition_to_scene(WORLD_MAP_PATH)
		)
		add_child(modal)
		return
	GameManager.transition_to_scene(WORLD_MAP_PATH)


## Handler: navigates to the Collectibles screen.
func _on_collectibles_pressed() -> void:
	AudioManager.play_sfx("button_press")
	GameManager.transition_to_scene(COLLECTIBLES_PATH)


## Handler: navigates to the Statistics screen.
func _on_statistics_pressed() -> void:
	AudioManager.play_sfx("button_press")
	GameManager.transition_to_scene(STATISTICS_PATH)


## Handler: navigates to the Configuration/Settings screen.
func _on_configuration_pressed() -> void:
	AudioManager.play_sfx("button_press")
	GameManager.transition_to_scene(SETTINGS_PATH)


## Handler: navigates to the Credits screen.
func _on_credits_pressed() -> void:
	AudioManager.play_sfx("button_press")
	GameManager.transition_to_scene(CREDITS_PATH)


## Handler: saves the game and quits the application.
## If the first save fails, retries once before quitting with a warning.
func _on_exit_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var save_success: bool = SaveManager.save_game()
	if save_success:
		get_tree().quit()
		return

	# Retry once on failure
	push_warning("MainMenu: First save attempt failed. Retrying...")
	await get_tree().create_timer(1.0).timeout
	var retry_success: bool = SaveManager.save_game()
	if not retry_success:
		push_warning("MainMenu: Save retry also failed. Quitting without guaranteed save.")
	get_tree().quit()
