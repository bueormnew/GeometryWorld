## Short transition shown whenever a level opens. A controls card is shown only
## the first time that specific level is played.
extends CanvasLayer

const LOADING_TIME := 0.4

var _level_id := ""
var _level_name := ""
var _country_name := ""
var _loading_label: Label
var _card: PanelContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 200
	_build_ui()

func begin(level_id: String, level_name: String, country_name: String, show_controls: bool) -> void:
	_level_id = level_id
	_level_name = level_name
	_country_name = country_name
	get_tree().paused = true
	show()
	_loading_label.show()
	_card.hide()
	await get_tree().create_timer(LOADING_TIME, true).timeout
	_loading_label.hide()
	if show_controls:
		_show_controls()
	else:
		_finish()

func _build_ui() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	_loading_label = Label.new()
	_loading_label.text = "CARGANDO..."
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_loading_label.position = Vector2(-150, -28)
	_loading_label.size = Vector2(300, 56)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 30)
	_loading_label.add_theme_color_override("font_color", Color("ffffff"))
	add_child(_loading_label)
	_card = PanelContainer.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.position = Vector2(-310, -235)
	_card.size = Vector2(620, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("132b4e")
	style.border_color = Color("f5c84c")
	style.set_border_width_all(5)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.content_margin_left = 35
	style.content_margin_right = 35
	style.content_margin_top = 25
	style.content_margin_bottom = 25
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)

func _show_controls() -> void:
	for child in _card.get_children():
		child.queue_free()
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	_card.add_child(layout)
	var title := Label.new()
	title.text = "%s · %s" % [_level_name.to_upper(), _country_name.to_upper()]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("fff0a6"))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "CONTROLES"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	layout.add_child(subtitle)
	var controls := Label.new()
	controls.text = "A / D o ← / →   Moverse\nESPACIO, W o ↑   Saltar\nSHIFT   Correr\nE   Leer carteles e interactuar\nESC   Pausar y abrir ajustes"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 18)
	controls.custom_minimum_size = Vector2(0, 180)
	layout.add_child(controls)
	var accept := Button.new()
	accept.text = "ACEPTAR Y JUGAR"
	accept.custom_minimum_size = Vector2(0, 58)
	accept.add_theme_font_size_override("font_size", 20)
	accept.pressed.connect(_on_accept_pressed)
	layout.add_child(accept)
	_card.show()

func _on_accept_pressed() -> void:
	_mark_controls_seen()
	_finish()

func _finish() -> void:
	hide()
	get_tree().paused = false
	if GameManager:
		GameManager.change_state(GameManager.GameState.PLAYING)

func _mark_controls_seen() -> void:
	var save_data := SaveManager.get_save_data()
	if not save_data.has("levels") or not save_data["levels"].has(_level_id):
		return
	var levels: Dictionary = save_data["levels"]
	var level_data: Dictionary = levels[_level_id]
	level_data["controls_seen"] = true
	levels[_level_id] = level_data
	SaveManager.update_save_data("levels", levels)
	SaveManager.save_game()
