## In-game pause menu. It is created by BaseLevel and keeps processing while
## the gameplay tree is paused, so ESC and every button remain responsive.
extends CanvasLayer

const MENU_SCENE := "res://scenes/menus/main_menu.tscn"

var _panel: PanelContainer
var _title: Label
var _content: VBoxContainer
var _is_settings_page := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	var game_manager := _game_manager()
	if game_manager == null:
		return
	if game_manager.get_current_state() == game_manager.GameState.PLAYING:
		open()
		get_viewport().set_input_as_handled()
	elif visible and game_manager.get_current_state() == game_manager.GameState.PAUSED:
		resume()
		get_viewport().set_input_as_handled()

func open() -> void:
	_is_settings_page = false
	_show_main_page()
	show()
	var game_manager := _game_manager()
	if game_manager:
		game_manager.pause_gameplay()

func resume() -> void:
	hide()
	var game_manager := _game_manager()
	if game_manager:
		game_manager.resume_gameplay()

func _build_ui() -> void:
	layer = 100
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.02, 0.04, 0.12, 0.82)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dimmer)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-240, -250)
	_panel.size = Vector2(480, 500)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18365c")
	style.border_color = Color("f5c84c")
	style.set_border_width_all(5)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.content_margin_left = 38
	style.content_margin_right = 38
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 16)
	_panel.add_child(_content)

func _clear_content() -> void:
	for child in _content.get_children():
		child.queue_free()

func _add_title(value: String) -> void:
	_title = Label.new()
	_title.text = value
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_color", Color("fff2b0"))
	_title.add_theme_color_override("font_outline_color", Color("0a1930"))
	_title.add_theme_constant_override("outline_size", 7)
	_content.add_child(_title)

func _add_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(callback)
	_content.add_child(button)

func _show_main_page() -> void:
	_clear_content()
	_add_title("JUEGO EN PAUSA")
	var hint := Label.new()
	hint.text = "Presiona ESC para continuar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	_content.add_child(hint)
	_add_button("CONTINUAR", resume)
	_add_button("AJUSTES", _show_settings_page)
	_add_button("VOLVER AL MENÚ", _return_to_menu)
	_add_button("SALIR DEL JUEGO", _quit_game)

func _show_settings_page() -> void:
	_is_settings_page = true
	_clear_content()
	_add_title("AJUSTES")
	_add_volume_row("Música", "music_volume", _change_music)
	_add_volume_row("Efectos", "sfx_volume", _change_sfx)
	_add_character_row()
	_add_button("PANTALLA COMPLETA", _toggle_fullscreen)
	_add_button("ATRÁS", _show_main_page)

func _add_character_row() -> void:
	var current_gender: String = "boy"
	if has_node("/root/SettingsManager"):
		current_gender = SettingsManager.get_character_gender()
	var label_gender: String = "Chico" if current_gender == "boy" else "Chica"
	_add_button("PERSONAJE: " + label_gender, _toggle_character)

func _toggle_character() -> void:
	var current_gender: String = "boy"
	if has_node("/root/SettingsManager"):
		current_gender = SettingsManager.get_character_gender()
	var new_gender: String = "girl" if current_gender == "boy" else "boy"
	if has_node("/root/SettingsManager"):
		SettingsManager.set_character_gender(new_gender)
	if has_node("/root/SaveManager"):
		SaveManager.save_game()
	_show_settings_page()

func _add_volume_row(label_text: String, setting: String, callback: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = "%s: %d%%" % [label_text, int(SettingsManager.get_setting(setting))]
	label.custom_minimum_size = Vector2(230, 42)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 19)
	row.add_child(label)
	var down := Button.new()
	down.text = "−"
	down.custom_minimum_size = Vector2(52, 42)
	down.pressed.connect(callback.bind(-10))
	row.add_child(down)
	var up := Button.new()
	up.text = "+"
	up.custom_minimum_size = Vector2(52, 42)
	up.pressed.connect(callback.bind(10))
	row.add_child(up)
	_content.add_child(row)

func _change_music(amount: int) -> void:
	SettingsManager.set_music_volume(clampi(int(SettingsManager.get_setting("music_volume")) + amount, 0, 100))
	SaveManager.save_game()
	_show_settings_page()

func _change_sfx(amount: int) -> void:
	SettingsManager.set_sfx_volume(clampi(int(SettingsManager.get_setting("sfx_volume")) + amount, 0, 100))
	SaveManager.save_game()
	_show_settings_page()

func _toggle_fullscreen() -> void:
	SettingsManager.set_fullscreen(not bool(SettingsManager.get_setting("fullscreen")))
	SaveManager.save_game()

func _return_to_menu() -> void:
	get_tree().paused = false
	_game_manager().change_state(GameManager.GameState.MENU)
	_game_manager().transition_to_scene(MENU_SCENE)

func _quit_game() -> void:
	get_tree().quit()

func _game_manager() -> Node:
	return get_node_or_null("/root/GameManager")
