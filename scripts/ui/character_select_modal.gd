## Modal interactivo para la selección inicial de personaje (Chico o Chica).
## Se muestra en el primer inicio del juego o cuando no se haya seleccionado aún.
extends CanvasLayer

signal character_chosen(gender: String)

@onready var _card_boy: PanelContainer = %CardBoy
@onready var _card_girl: PanelContainer = %CardGirl
@onready var _btn_boy: Button = %BtnSelectBoy
@onready var _btn_girl: Button = %BtnSelectGirl
@onready var _panel_container: Control = %MainPanel

var _is_closing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_card_interactions()
	_animate_entrance()


func _setup_card_interactions() -> void:
	if _btn_boy:
		_btn_boy.pressed.connect(func(): _select_character("boy"))
	if _btn_girl:
		_btn_girl.pressed.connect(func(): _select_character("girl"))

	_setup_card_hover(_card_boy, _btn_boy)
	_setup_card_hover(_card_girl, _btn_girl)


func _setup_card_hover(card: Control, btn: Button) -> void:
	if card == null:
		return
	card.pivot_offset = card.custom_minimum_size / 2.0
	card.mouse_entered.connect(func():
		if _is_closing:
			return
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("button_press")
		var tween := create_tween()
		tween.tween_property(card, "scale", Vector2(1.05, 1.05), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func():
		if _is_closing:
			return
		var tween := create_tween()
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	card.gui_input.connect(func(event: InputEvent):
		if _is_closing:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if btn:
				btn.emit_signal("pressed")
	)


func _animate_entrance() -> void:
	if _panel_container:
		_panel_container.scale = Vector2(0.85, 0.85)
		_panel_container.modulate.a = 0.0
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_panel_container, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(_panel_container, "modulate:a", 1.0, 0.2)


func _select_character(gender: String) -> void:
	if _is_closing:
		return
	_is_closing = true

	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("button_press")

	if has_node("/root/SettingsManager"):
		var settings_mgr := get_node("/root/SettingsManager")
		settings_mgr.set_character_gender(gender)
		settings_mgr.set_character_selected(true)

	if has_node("/root/SaveManager"):
		var save_mgr := get_node("/root/SaveManager")
		save_mgr.save_game()

	character_chosen.emit(gender)

	if _panel_container:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_panel_container, "scale", Vector2(0.9, 0.9), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "offset:y", -30.0, 0.18)
		tween.tween_property(_panel_container, "modulate:a", 0.0, 0.18)
		tween.chain().tween_callback(queue_free)
	else:
		queue_free()
