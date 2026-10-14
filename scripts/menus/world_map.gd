## Script del Mapa del Mundo - Diseño profesional de dos paneles.
## Panel izquierdo (1/3): lista vertical de los 5 niveles.
## Panel derecho (2/3): miniatura del nivel seleccionado + datos detallados.
## Niveles bloqueados muestran miniatura gris e interrogantes en los datos.
extends Control

# --- Constants ---

const MAIN_MENU_PATH: String = "res://scenes/menus/main_menu.tscn"
const WORLD_MAP_MUSIC_PATH: String = "res://assets/audio/music/world_map.wav"

const LEVEL_IDS: Array[String] = [
	"egypt",
	"rome",
	"mexico",
	"china",
	"sydney",
]

const LEVEL_NAMES: Dictionary = {
	"egypt":  "Egipto",
	"rome":   "Roma",
	"mexico": "México",
	"china":  "China",
	"sydney": "Sídney",
}

const LEVEL_DESCRIPTIONS: Dictionary = {
	"egypt":  "Las pirámides y el río Nilo esconden secretos geométricos. Aprende sobre triángulos, ángulos y figuras básicas mientras exploras el desierto.",
	"rome":   "El Coliseo, los arcos y las columnas te esperan. Descubre áreas de círculos, elipses y figuras compuestas en la ciudad eterna.",
	"mexico": "Las pirámides mesoamericanas y sus escalinatas revelan el poder del perímetro y el área. Explora la arquitectura prehispánica.",
	"china":  "La Gran Muralla y los templos de China son un estudio en polígonos. Aprende sobre lados, vértices y perímetros de figuras regulares.",
	"sydney": "La Ópera, el puente de la bahía y los boomerangs te introducen a esferas, parábolas y ángulos en la arquitectura moderna.",
}

const LEVEL_THUMBNAILS: Dictionary = {
	"egypt":  "res://assets/sprites/ui/levels/thumb_egypt.jpg",
	"rome":   "res://assets/sprites/ui/levels/thumb_rome.jpg",
	"mexico": "res://assets/sprites/ui/levels/thumb_mexico.jpg",
	"china":  "res://assets/sprites/ui/levels/thumb_china.jpg",
	"sydney": "res://assets/sprites/ui/levels/thumb_sydney.jpg",
}

const TOTAL_KEYS_PER_LEVEL: Dictionary = {
	"egypt":  2,
	"rome":   2,
	"mexico": 2,
	"china":  2,
	"sydney": 2,
}

const PIXEL_FONT = preload("res://assets/fonts/pixel_font.ttf")

# Paleta Retro Pixel Art
const COLOR_RETRO_BG = Color(0.04, 0.06, 0.14, 0.94)
const COLOR_RETRO_BORDER_GOLD = Color(0.96, 0.82, 0.24, 1.0)
const COLOR_RETRO_BORDER_SLATE = Color(0.25, 0.38, 0.65, 1.0)
const COLOR_RETRO_BORDER_MUTED = Color(0.18, 0.22, 0.35, 1.0)
const COLOR_RETRO_TEXT_GOLD = Color(1.0, 0.9, 0.4, 1.0)
const COLOR_RETRO_TEXT_CYAN = Color(0.5, 0.88, 1.0, 1.0)

# Texturas de botón según estrellas
const BTN_TEX_3_STAR = preload("res://assets/sprites/ui/levels/btn_level_4.png")
const BTN_TEX_2_STAR = preload("res://assets/sprites/ui/levels/btn_level_2.png")
const BTN_TEX_1_STAR = preload("res://assets/sprites/ui/levels/btn_level_1.png")
const BTN_TEX_0_STAR = preload("res://assets/sprites/ui/levels/btn_level_3.png")

# --- Node References ---

@onready var _btn_back: BaseButton = %BtnBack
@onready var _title_label: Label = $TitleLabel

# --- Private Variables ---

## ID del nivel actualmente seleccionado en la lista.
var _selected_level_id: String = ""
## Botones de la lista lateral.
var _list_buttons: Dictionary = {}
## Referencia al panel de detalles (derecha).
var _detail_panel: Control = null
## Contenedor vertical de botones de niveles.
var _left_vbox: VBoxContainer = null

# Componentes de Sala de Clase (MySQL)
var _btn_room_code: Button = null
var _sala_banner: PanelContainer = null
var _lbl_sala_code: Label = null
var _lbl_sala_name: Label = null
var _lbl_sala_student: Label = null
var _btn_exit_sala: Button = null
var _sala_modal: Control = null
var _edit_sala_code: LineEdit = null
var _edit_student_name: LineEdit = null
var _lbl_modal_status: Label = null
var _btn_modal_join: Button = null


# --- Helper de Estilos Pixel Art ---

static func _create_pixel_box(bg_color: Color, border_color: Color, border_w: int = 3, margin: int = 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = border_w
	style.border_width_top = border_w
	style.border_width_right = border_w
	style.border_width_bottom = border_w
	style.set_corner_radius_all(0)
	style.content_margin_left = float(margin)
	style.content_margin_right = float(margin)
	style.content_margin_top = float(margin)
	style.content_margin_bottom = float(margin)
	return style


# --- Lifecycle ---

func _ready() -> void:
	_play_world_map_music()
	GameManager.change_state(GameManager.GameState.WORLD_MAP)
	_build_ui()
	_connect_network_signals()

	# Mover BtnBack al frente (move_to_front) para que quede por encima del layout generado por código.
	_btn_back.move_to_front()
	_btn_back.z_index = 10
	_setup_button(_btn_back)
	_btn_back.pressed.connect(_on_back_pressed)

	_update_sala_state_ui()

	# Seleccionar el primer nivel desbloqueado por defecto
	var first_unlocked: String = _get_first_unlocked_level()
	if first_unlocked != "":
		_select_level(first_unlocked)
	else:
		_select_level(LEVEL_IDS[0])


# --- UI Construction ---

## Construye el layout completo: panel izquierdo + panel derecho + controles de sala.
func _build_ui() -> void:
	# Contenedor principal horizontal que ocupa el área central
	# (debajo del encabezado y con margen inferior suficiente para la barra de botones)
	var main_h := HBoxContainer.new()
	main_h.name = "MainLayout"
	main_h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_h.offset_top    = 94.0
	main_h.offset_bottom = -92.0
	main_h.offset_left   = 24.0
	main_h.offset_right  = -24.0
	main_h.add_theme_constant_override("separation", 18)
	add_child(main_h)

	# ── Panel izquierdo: 1/3 de la pantalla ──
	var left_panel := _build_left_panel()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.0
	main_h.add_child(left_panel)

	# ── Separador visual vertical ──
	var sep := VSeparator.new()
	sep.add_theme_color_override("color", Color(COLOR_RETRO_BORDER_SLATE.r, COLOR_RETRO_BORDER_SLATE.g, COLOR_RETRO_BORDER_SLATE.b, 0.5))
	main_h.add_child(sep)

	# ── Panel derecho: 2/3 de la pantalla ──
	_detail_panel = _build_detail_panel()
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_stretch_ratio = 2.0
	main_h.add_child(_detail_panel)

	# ── Componentes de Sala de Clase (MySQL) ──
	_build_sala_components()



## Construye el panel izquierdo con la lista de niveles.
func _build_left_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "LeftPanel"
	panel.add_theme_stylebox_override("panel", _create_pixel_box(COLOR_RETRO_BG, COLOR_RETRO_BORDER_SLATE, 3, 10))

	_left_vbox = VBoxContainer.new()
	_left_vbox.name = "LeftVBox"
	_left_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(_left_vbox)

	_populate_level_buttons()

	return panel


## Llena el contenedor de botones de niveles en el panel izquierdo.
func _populate_level_buttons() -> void:
	if _left_vbox == null:
		return

	# Encabezado de la lista
	var header := Label.new()
	header.name = "ListHeader"
	var is_sala: bool = (has_node("/root/NetworkManager") and NetworkManager.is_in_sala)
	header.text = "NIVELES (SALA)" if is_sala else "SELECCIÓN DE NIVEL"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_override("font", PIXEL_FONT)
	header.add_theme_font_size_override("font_size", 18)
	header.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD if is_sala else Color.WHITE)
	header.add_theme_constant_override("outline_size", 4)
	header.add_theme_color_override("font_outline_color", Color.BLACK)
	_left_vbox.add_child(header)

	var divider := HSeparator.new()
	divider.name = "ListDivider"
	divider.add_theme_color_override("color", Color(COLOR_RETRO_BORDER_SLATE.r, COLOR_RETRO_BORDER_SLATE.g, COLOR_RETRO_BORDER_SLATE.b, 0.6))
	_left_vbox.add_child(divider)

	var save_data: Dictionary = SaveManager.get_save_data()
	var levels_data: Dictionary = {}
	if save_data.has("levels"):
		levels_data = save_data["levels"]

	_list_buttons.clear()

	for i in range(LEVEL_IDS.size()):
		var level_id: String = LEVEL_IDS[i]
		var level_data: Dictionary = levels_data.get(level_id, {})
		var is_active: bool = LevelManager.is_level_active_in_sala(level_id)
		var is_unlocked: bool = LevelManager.is_level_unlocked(level_id)
		var star_rating: int  = int(level_data.get("star_rating", 0))
		var is_completed: bool = bool(level_data.get("completed", false))

		var btn := _create_list_button(i + 1, level_id, is_unlocked, star_rating, is_completed, is_active)
		_left_vbox.add_child(btn)
		_list_buttons[level_id] = btn


## Crea un botón de la lista lateral para un nivel.
func _create_list_button(index: int, level_id: String, is_unlocked: bool, star_rating: int, is_completed: bool, is_active: bool = true) -> Button:
	var btn := Button.new()
	btn.name = "BtnLevel_%s" % level_id
	btn.custom_minimum_size = Vector2(0, 56)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# Estilos Pixel Art
	var bg_col := Color(0.07, 0.11, 0.24, 0.92) if (is_unlocked and is_active) else Color(0.04, 0.05, 0.1, 0.75)
	var bdr_col := COLOR_RETRO_BORDER_SLATE if (is_unlocked and is_active) else COLOR_RETRO_BORDER_MUTED

	var style_normal := _create_pixel_box(bg_col, bdr_col, 2, 8)
	btn.add_theme_stylebox_override("normal", style_normal)

	var style_hover := _create_pixel_box(Color(0.12, 0.2, 0.42, 0.95), Color(0.4, 0.72, 1.0), 2, 8)
	btn.add_theme_stylebox_override("hover", style_hover)

	var style_pressed := _create_pixel_box(Color(0.15, 0.24, 0.52, 1.0), COLOR_RETRO_BORDER_GOLD, 3, 8)
	btn.add_theme_stylebox_override("pressed", style_pressed)
	btn.add_theme_stylebox_override("focus", style_pressed)

	btn.add_theme_font_override("font", PIXEL_FONT)

	# Texto del botón
	var country_name: String = LEVEL_NAMES.get(level_id, level_id)
	if has_node("/root/NetworkManager") and NetworkManager.is_in_sala:
		country_name = NetworkManager.get_level_title(level_id, country_name)

	if not is_active:
		btn.text = "%d. %s\n🔒 No asignado" % [index, country_name]
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 0.7))
		btn.disabled = false
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_on_list_button_pressed.bind(level_id))
		return btn

	var stars_str: String = ""
	if is_unlocked and not (has_node("/root/NetworkManager") and NetworkManager.is_in_sala):
		stars_str = "★".repeat(star_rating) + "☆".repeat(3 - star_rating)
	elif is_unlocked and has_node("/root/NetworkManager") and NetworkManager.is_in_sala:
		stars_str = "✨ Sala de Clase"

	var lock_icon: String = "" if is_unlocked else " 🔒"
	btn.text = "%d. %s%s\n%s" % [index, country_name, lock_icon, stars_str]

	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color.WHITE if is_unlocked else Color(0.6, 0.6, 0.6, 1.0))
	btn.add_theme_color_override("font_outline_color", Color.BLACK)
	btn.add_theme_constant_override("outline_size", 3)
	btn.disabled = false
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT

	btn.pressed.connect(_on_list_button_pressed.bind(level_id))
	_setup_button_hover(btn, is_unlocked)

	return btn


## Construye el panel de detalles (derecho), que se actualiza al seleccionar un nivel.
func _build_detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "DetailPanel"
	panel.add_theme_stylebox_override("panel", _create_pixel_box(COLOR_RETRO_BG, COLOR_RETRO_BORDER_SLATE, 3, 16))

	var vbox := VBoxContainer.new()
	vbox.name = "DetailVBox"
	vbox.add_theme_constant_override("separation", 10)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	panel.add_child(vbox)

	# Nombre del nivel
	var lbl_name := Label.new()
	lbl_name.name = "LblLevelName"
	lbl_name.text = "Selecciona un nivel"
	lbl_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_name.add_theme_font_override("font", PIXEL_FONT)
	lbl_name.add_theme_font_size_override("font_size", 22)
	lbl_name.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	lbl_name.add_theme_constant_override("outline_size", 5)
	lbl_name.add_theme_color_override("font_outline_color", Color.BLACK)
	vbox.add_child(lbl_name)

	# Miniatura del nivel
	var thumb_wrapper := CenterContainer.new()
	thumb_wrapper.name = "ThumbWrapper"
	thumb_wrapper.custom_minimum_size = Vector2(0, 180)
	thumb_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(thumb_wrapper)

	var thumb := TextureRect.new()
	thumb.name = "Thumbnail"
	thumb.custom_minimum_size = Vector2(280, 160)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb_wrapper.add_child(thumb)

	# Separador
	var sep2 := HSeparator.new()
	sep2.add_theme_color_override("color", Color(COLOR_RETRO_BORDER_SLATE.r, COLOR_RETRO_BORDER_SLATE.g, COLOR_RETRO_BORDER_SLATE.b, 0.5))
	vbox.add_child(sep2)

	# Descripción del nivel
	var lbl_desc := Label.new()
	lbl_desc.name = "LblDescription"
	lbl_desc.text = ""
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.add_theme_font_override("font", PIXEL_FONT)
	lbl_desc.add_theme_font_size_override("font_size", 13)
	lbl_desc.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1.0))
	lbl_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(lbl_desc)

	# Grid de estadísticas
	var stats_grid := GridContainer.new()
	stats_grid.name = "StatsGrid"
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 20)
	stats_grid.add_theme_constant_override("v_separation", 6)
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(stats_grid)

	# Crear etiquetas de estadísticas (6 filas: 3 keys + 3 valores)
	var stat_keys := ["LblStarsKey", "LblBestKey", "LblCompKey"]
	var stat_vals := ["LblStarsVal", "LblBestVal", "LblCompVal"]
	var stat_key_texts := ["⭐ Estrellas:", "🏆 Mejor puntaje:", "✅ Completado:"]
	for i in range(3):
		var lbl_k := Label.new()
		lbl_k.name = stat_keys[i]
		lbl_k.text = stat_key_texts[i]
		lbl_k.add_theme_font_override("font", PIXEL_FONT)
		lbl_k.add_theme_font_size_override("font_size", 13)
		lbl_k.add_theme_color_override("font_color", COLOR_RETRO_TEXT_CYAN)
		lbl_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.add_child(lbl_k)

		var lbl_v := Label.new()
		lbl_v.name = stat_vals[i]
		lbl_v.text = "???"
		lbl_v.add_theme_font_override("font", PIXEL_FONT)
		lbl_v.add_theme_font_size_override("font_size", 13)
		lbl_v.add_theme_color_override("font_color", Color.WHITE)
		lbl_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.add_child(lbl_v)

	# Espaciador flexible
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	# Botón de jugar
	var btn_play := Button.new()
	btn_play.name = "BtnPlay"
	btn_play.text = "▶  JUGAR"
	btn_play.custom_minimum_size = Vector2(210, 48)
	btn_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_play.add_theme_font_override("font", PIXEL_FONT)
	btn_play.add_theme_font_size_override("font_size", 18)
	btn_play.add_theme_color_override("font_color", Color.WHITE)
	btn_play.add_theme_constant_override("outline_size", 4)
	btn_play.add_theme_color_override("font_outline_color", Color.BLACK)

	var style_play := _create_pixel_box(Color(0.1, 0.52, 0.18, 1.0), Color(0.3, 0.9, 0.4, 1.0), 3, 6)
	btn_play.add_theme_stylebox_override("normal", style_play)

	var style_play_h := _create_pixel_box(Color(0.16, 0.7, 0.26, 1.0), Color(0.6, 1.0, 0.6, 1.0), 3, 6)
	btn_play.add_theme_stylebox_override("hover", style_play_h)

	var style_play_dis := _create_pixel_box(Color(0.16, 0.16, 0.22, 0.8), Color(0.3, 0.3, 0.35, 1.0), 2, 6)
	btn_play.add_theme_stylebox_override("disabled", style_play_dis)

	btn_play.disabled = true
	btn_play.pressed.connect(_on_play_pressed)
	_setup_button_hover(btn_play, true)
	vbox.add_child(btn_play)

	return panel



# --- Level Selection ---

## Selecciona un nivel: resalta su botón y actualiza el panel de detalles.
func _select_level(level_id: String) -> void:
	_selected_level_id = level_id
	_highlight_list_button(level_id)
	_update_detail_panel(level_id)


## Resalta el botón del nivel seleccionado en la lista.
func _highlight_list_button(level_id: String) -> void:
	for id in _list_buttons.keys():
		var btn: Button = _list_buttons[id]
		if not btn:
			continue
		# Usar modulate para indicar selección visualmente
		if id == level_id:
			btn.modulate = Color(1.2, 1.2, 1.0, 1.0)
		else:
			var is_unlocked: bool = LevelManager.is_level_unlocked(id)
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_unlocked else Color(0.7, 0.7, 0.7, 0.8)


## Actualiza el panel de detalles con la información del nivel seleccionado.
func _update_detail_panel(level_id: String) -> void:
	if _detail_panel == null:
		return

	var vbox: VBoxContainer = _detail_panel.get_node_or_null("DetailVBox")
	if vbox == null:
		return

	var is_unlocked: bool = LevelManager.is_level_unlocked(level_id)
	var save_data: Dictionary = SaveManager.get_save_data()
	var levels_data: Dictionary = save_data.get("levels", {})
	var level_data: Dictionary = levels_data.get(level_id, {})

	var star_rating: int   = int(level_data.get("star_rating", 0))
	var best_score: int    = int(level_data.get("best_score", 0))
	var is_completed: bool = bool(level_data.get("completed", false))

	# Nombre del nivel
	var lbl_name: Label = vbox.get_node_or_null("LblLevelName")
	if lbl_name:
		var country: String = LEVEL_NAMES.get(level_id, level_id)
		if has_node("/root/NetworkManager") and NetworkManager.is_in_sala:
			country = NetworkManager.get_level_title(level_id, country)
		var level_num: int = LEVEL_IDS.find(level_id) + 1
		lbl_name.text = "Nivel %d – %s" % [level_num, country]
		lbl_name.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_unlocked else Color(0.5, 0.5, 0.5, 1.0)

	# Miniatura
	var thumb_wrapper: CenterContainer = vbox.get_node_or_null("ThumbWrapper")
	if thumb_wrapper:
		var thumb: TextureRect = thumb_wrapper.get_node_or_null("Thumbnail")
		if thumb:
			var tex_path: String = LEVEL_THUMBNAILS.get(level_id, "")
			if tex_path != "" and ResourceLoader.exists(tex_path):
				thumb.texture = load(tex_path)
			else:
				thumb.texture = null
			# Gris si bloqueado
			thumb.modulate = Color(1, 1, 1, 1) if is_unlocked else Color(0.3, 0.3, 0.3, 1.0)

	# Descripción
	var lbl_desc: Label = vbox.get_node_or_null("LblDescription")
	if lbl_desc:
		var is_active := LevelManager.is_level_active_in_sala(level_id)
		if is_unlocked and is_active:
			var default_desc: String = LEVEL_DESCRIPTIONS.get(level_id, "")
			if has_node("/root/NetworkManager") and NetworkManager.is_in_sala:
				lbl_desc.text = NetworkManager.get_level_description(level_id, default_desc)
			else:
				lbl_desc.text = default_desc
			lbl_desc.modulate = Color(1, 1, 1, 1)
		else:
			if has_node("/root/NetworkManager") and NetworkManager.is_in_sala and not is_active:
				lbl_desc.text = "🔒 Este nivel no fue habilitado por el profesor para esta sala."
			else:
				lbl_desc.text = "🔒 Completa el nivel anterior para desbloquear este destino."
			lbl_desc.modulate = Color(0.6, 0.6, 0.6, 1.0)

	# Estadísticas
	var stats_grid: GridContainer = vbox.get_node_or_null("StatsGrid")
	if stats_grid:
		var lbl_stars_v: Label = stats_grid.get_node_or_null("LblStarsVal")
		var lbl_best_v: Label  = stats_grid.get_node_or_null("LblBestVal")
		var lbl_comp_v: Label  = stats_grid.get_node_or_null("LblCompVal")

		if is_unlocked:
			if lbl_stars_v:
				lbl_stars_v.text = "★".repeat(star_rating) + "☆".repeat(3 - star_rating)
			if lbl_best_v:
				lbl_best_v.text = "%d%%" % best_score if best_score > 0 else "—"
			if lbl_comp_v:
				lbl_comp_v.text = "Sí" if is_completed else "No"
		else:
			if lbl_stars_v: lbl_stars_v.text = "???"
			if lbl_best_v:  lbl_best_v.text  = "???"
			if lbl_comp_v:  lbl_comp_v.text  = "???"

	# Botón jugar
	var btn_play: Button = vbox.get_node_or_null("BtnPlay")
	if btn_play:
		var is_active := LevelManager.is_level_active_in_sala(level_id)
		var can_play := is_unlocked and is_active
		btn_play.disabled = not can_play
		if can_play:
			btn_play.text = "▶  JUGAR"
			btn_play.modulate = Color(1, 1, 1, 1)
		else:
			btn_play.text = "🔒  BLOQUEADO"
			btn_play.modulate = Color(0.6, 0.6, 0.6, 1.0)



# --- Helpers ---

## Retorna el primer nivel desbloqueado de la lista.
func _get_first_unlocked_level() -> String:
	for id in LEVEL_IDS:
		if LevelManager.is_level_unlocked(id):
			return id
	return ""


# --- Signal Handlers ---

func _on_list_button_pressed(level_id: String) -> void:
	AudioManager.play_sfx("button_press")
	_select_level(level_id)


func _on_play_pressed() -> void:
	if _selected_level_id == "":
		return
	if not LevelManager.is_level_unlocked(_selected_level_id):
		return
	AudioManager.play_sfx("button_press")
	LevelManager.load_level(_selected_level_id)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("button_press")
	GameManager.transition_to_scene(MAIN_MENU_PATH)


# --- Button Animations ---

func _play_world_map_music() -> void:
	AudioManager.play_music(WORLD_MAP_MUSIC_PATH)


func _setup_button(btn: BaseButton) -> void:
	var orig_scale := Vector2.ONE
	btn.pivot_offset = btn.size / 2.0 if btn.size != Vector2.ZERO else Vector2(32, 32)
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			AudioManager.play_sfx("button_press")
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		if not btn.disabled:
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_down.connect(func():
		if not btn.disabled:
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(0.95, 0.95), 0.05)
	)
	btn.button_up.connect(func():
		if not btn.disabled:
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.05)
	)


func _setup_button_hover(btn: BaseButton, _active: bool) -> void:
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.08)
	)
	btn.mouse_exited.connect(func():
		var tween := create_tween()
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	)


# --- Sala de Clase (MySQL) UI & Methods ---

func _build_sala_components() -> void:
	# 1. Botón "Ingresar Código" en esquina inferior derecha (dentro de la barra inferior)
	_btn_room_code = Button.new()
	_btn_room_code.name = "BtnRoomCode"
	_btn_room_code.text = "🔑 UNIRSE A SALA"
	_btn_room_code.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_room_code.offset_left   = -260.0
	_btn_room_code.offset_top    = -74.0
	_btn_room_code.offset_right  = -24.0
	_btn_room_code.offset_bottom = -20.0
	_btn_room_code.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_btn_room_code.grow_vertical   = Control.GROW_DIRECTION_BEGIN
	_btn_room_code.z_index = 10

	var style_rc := _create_pixel_box(Color(0.08, 0.16, 0.38, 0.98), COLOR_RETRO_BORDER_GOLD, 3, 6)
	_btn_room_code.add_theme_stylebox_override("normal", style_rc)

	var style_rc_h := _create_pixel_box(Color(0.14, 0.28, 0.62, 1.0), Color(1.0, 0.95, 0.4, 1.0), 3, 6)
	_btn_room_code.add_theme_stylebox_override("hover", style_rc_h)

	_btn_room_code.add_theme_font_override("font", PIXEL_FONT)
	_btn_room_code.add_theme_font_size_override("font_size", 14)
	_btn_room_code.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	_btn_room_code.add_theme_constant_override("outline_size", 4)
	_btn_room_code.add_theme_color_override("font_outline_color", Color.BLACK)
	_setup_button(_btn_room_code)
	_btn_room_code.pressed.connect(_open_sala_modal)
	add_child(_btn_room_code)

	# 2. Banner superior en modo sala (ocupa la parte superior sin desbordar)
	_sala_banner = PanelContainer.new()
	_sala_banner.name = "SalaBanner"
	_sala_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_sala_banner.offset_left   = 24.0
	_sala_banner.offset_top    = 16.0
	_sala_banner.offset_right  = -24.0
	_sala_banner.offset_bottom = 82.0
	_sala_banner.z_index = 10
	_sala_banner.visible = false

	var style_ban := _create_pixel_box(Color(0.05, 0.08, 0.2, 0.98), COLOR_RETRO_BORDER_GOLD, 3, 10)
	_sala_banner.add_theme_stylebox_override("panel", style_ban)

	var ban_hbox := HBoxContainer.new()
	ban_hbox.add_theme_constant_override("separation", 14)
	ban_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	_sala_banner.add_child(ban_hbox)

	# Badge de código de sala
	var badge_panel := PanelContainer.new()
	badge_panel.add_theme_stylebox_override("panel", _create_pixel_box(Color(0.14, 0.24, 0.52, 1.0), Color(0.4, 0.75, 1.0), 2, 6))
	ban_hbox.add_child(badge_panel)

	_lbl_sala_code = Label.new()
	_lbl_sala_code.text = "SALA: ---"
	_lbl_sala_code.add_theme_font_override("font", PIXEL_FONT)
	_lbl_sala_code.add_theme_font_size_override("font_size", 14)
	_lbl_sala_code.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	_lbl_sala_code.add_theme_constant_override("outline_size", 3)
	_lbl_sala_code.add_theme_color_override("font_outline_color", Color.BLACK)
	badge_panel.add_child(_lbl_sala_code)

	# Nombre de la sala / profesor (con recorte automático para no desbordar nunca)
	_lbl_sala_name = Label.new()
	_lbl_sala_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_sala_name.text = "Sala de Clase"
	_lbl_sala_name.clip_text = true
	_lbl_sala_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_sala_name.add_theme_font_override("font", PIXEL_FONT)
	_lbl_sala_name.add_theme_font_size_override("font_size", 14)
	_lbl_sala_name.add_theme_color_override("font_color", Color.WHITE)
	_lbl_sala_name.add_theme_constant_override("outline_size", 3)
	_lbl_sala_name.add_theme_color_override("font_outline_color", Color.BLACK)
	ban_hbox.add_child(_lbl_sala_name)

	# Nombre del estudiante
	_lbl_sala_student = Label.new()
	_lbl_sala_student.text = "👤 Alumno"
	_lbl_sala_student.add_theme_font_override("font", PIXEL_FONT)
	_lbl_sala_student.add_theme_font_size_override("font_size", 13)
	_lbl_sala_student.add_theme_color_override("font_color", COLOR_RETRO_TEXT_CYAN)
	_lbl_sala_student.add_theme_constant_override("outline_size", 3)
	_lbl_sala_student.add_theme_color_override("font_outline_color", Color.BLACK)
	ban_hbox.add_child(_lbl_sala_student)

	# Botón de salir de sala (compacto y en estilo retro rojo)
	_btn_exit_sala = Button.new()
	_btn_exit_sala.text = "🚪  SALIR"
	_btn_exit_sala.custom_minimum_size = Vector2(110, 38)
	var style_ex := _create_pixel_box(Color(0.62, 0.12, 0.12, 1.0), Color(1.0, 0.5, 0.5, 1.0), 2, 4)
	_btn_exit_sala.add_theme_stylebox_override("normal", style_ex)
	var style_ex_h := _create_pixel_box(Color(0.82, 0.18, 0.18, 1.0), Color(1.0, 0.8, 0.8, 1.0), 2, 4)
	_btn_exit_sala.add_theme_stylebox_override("hover", style_ex_h)
	_btn_exit_sala.add_theme_font_override("font", PIXEL_FONT)
	_btn_exit_sala.add_theme_font_size_override("font_size", 13)
	_btn_exit_sala.add_theme_color_override("font_color", Color.WHITE)
	_setup_button(_btn_exit_sala)
	_btn_exit_sala.pressed.connect(_on_exit_sala_pressed)
	ban_hbox.add_child(_btn_exit_sala)

	add_child(_sala_banner)

	# 3. Modal de ingreso de código
	_build_sala_modal()


func _build_sala_modal() -> void:
	_sala_modal = Control.new()
	_sala_modal.name = "SalaModal"
	_sala_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sala_modal.z_index = 100
	_sala_modal.visible = false

	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.8)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sala_modal.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sala_modal.add_child(center)

	var dialog_panel := PanelContainer.new()
	dialog_panel.custom_minimum_size = Vector2(480, 350)
	dialog_panel.add_theme_stylebox_override("panel", _create_pixel_box(Color(0.05, 0.07, 0.16, 0.98), COLOR_RETRO_BORDER_GOLD, 4, 22))
	center.add_child(dialog_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	dialog_panel.add_child(vbox)

	var title := Label.new()
	title.text = "🔑 UNIRSE A SALA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PIXEL_FONT)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Ingresa el código que te dio tu profesor para jugar con sus preguntas:"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_override("font", PIXEL_FONT)
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95, 0.9))
	vbox.add_child(subtitle)

	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color(COLOR_RETRO_BORDER_SLATE.r, COLOR_RETRO_BORDER_SLATE.g, COLOR_RETRO_BORDER_SLATE.b, 0.5))
	vbox.add_child(sep)

	var lbl_code := Label.new()
	lbl_code.text = "Código de Sala:"
	lbl_code.add_theme_font_override("font", PIXEL_FONT)
	lbl_code.add_theme_font_size_override("font_size", 13)
	lbl_code.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	vbox.add_child(lbl_code)

	_edit_sala_code = LineEdit.new()
	_edit_sala_code.placeholder_text = "Ej: GEO101"
	_edit_sala_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit_sala_code.max_length = 12
	_edit_sala_code.custom_minimum_size = Vector2(0, 42)
	_edit_sala_code.add_theme_stylebox_override("normal", _create_pixel_box(Color(0.02, 0.03, 0.08, 1.0), Color(0.3, 0.6, 0.9, 1.0), 2, 8))
	_edit_sala_code.add_theme_font_override("font", PIXEL_FONT)
	_edit_sala_code.add_theme_font_size_override("font_size", 15)
	_edit_sala_code.add_theme_color_override("font_color", COLOR_RETRO_TEXT_GOLD)
	_edit_sala_code.text_submitted.connect(func(_t): _edit_student_name.grab_focus())
	vbox.add_child(_edit_sala_code)

	var lbl_name := Label.new()
	lbl_name.text = "Tu Nombre de Estudiante:"
	lbl_name.add_theme_font_override("font", PIXEL_FONT)
	lbl_name.add_theme_font_size_override("font_size", 13)
	lbl_name.add_theme_color_override("font_color", COLOR_RETRO_TEXT_CYAN)
	vbox.add_child(lbl_name)

	_edit_student_name = LineEdit.new()
	_edit_student_name.placeholder_text = "Nombre y Apellido"
	_edit_student_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit_student_name.max_length = 50
	_edit_student_name.custom_minimum_size = Vector2(0, 42)
	_edit_student_name.add_theme_stylebox_override("normal", _create_pixel_box(Color(0.02, 0.03, 0.08, 1.0), Color(0.3, 0.6, 0.9, 1.0), 2, 8))
	_edit_student_name.add_theme_font_override("font", PIXEL_FONT)
	_edit_student_name.add_theme_font_size_override("font_size", 15)
	_edit_student_name.add_theme_color_override("font_color", Color.WHITE)
	_edit_student_name.text_submitted.connect(func(_t): _on_modal_join_pressed())
	vbox.add_child(_edit_student_name)

	_lbl_modal_status = Label.new()
	_lbl_modal_status.text = ""
	_lbl_modal_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_modal_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_modal_status.add_theme_font_override("font", PIXEL_FONT)
	_lbl_modal_status.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_lbl_modal_status)

	var btn_hbox := HBoxContainer.new()
	btn_hbox.add_theme_constant_override("separation", 16)
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_hbox)

	var btn_cancel := Button.new()
	btn_cancel.text = "Cancelar"
	btn_cancel.custom_minimum_size = Vector2(130, 42)
	btn_cancel.add_theme_stylebox_override("normal", _create_pixel_box(Color(0.48, 0.12, 0.12, 1.0), Color(0.85, 0.4, 0.4, 1.0), 2, 6))
	btn_cancel.add_theme_font_override("font", PIXEL_FONT)
	btn_cancel.add_theme_font_size_override("font_size", 14)
	_setup_button(btn_cancel)
	btn_cancel.pressed.connect(_close_sala_modal)
	btn_hbox.add_child(btn_cancel)

	_btn_modal_join = Button.new()
	_btn_modal_join.text = "▶  Entrar"
	_btn_modal_join.custom_minimum_size = Vector2(150, 42)
	_btn_modal_join.add_theme_stylebox_override("normal", _create_pixel_box(Color(0.12, 0.52, 0.2, 1.0), Color(0.3, 0.9, 0.4, 1.0), 2, 6))
	_btn_modal_join.add_theme_font_override("font", PIXEL_FONT)
	_btn_modal_join.add_theme_font_size_override("font_size", 14)
	_setup_button(_btn_modal_join)
	_btn_modal_join.pressed.connect(_on_modal_join_pressed)
	btn_hbox.add_child(_btn_modal_join)

	add_child(_sala_modal)


func _open_sala_modal() -> void:
	AudioManager.play_sfx("button_press")
	_edit_sala_code.text = ""
	_lbl_modal_status.text = ""
	_btn_modal_join.disabled = false
	_sala_modal.visible = true
	_edit_sala_code.grab_focus()


func _close_sala_modal() -> void:
	AudioManager.play_sfx("button_press")
	_sala_modal.visible = false


func _on_modal_join_pressed() -> void:
	var code := _edit_sala_code.text.strip_edges()
	var student := _edit_student_name.text.strip_edges()

	if code == "":
		_lbl_modal_status.text = "⚠️ Ingresa el código de la sala."
		_lbl_modal_status.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
		return
	if student == "":
		_lbl_modal_status.text = "⚠️ Ingresa tu nombre."
		_lbl_modal_status.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
		return

	_lbl_modal_status.text = "Conectando con el servidor..."
	_lbl_modal_status.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	_btn_modal_join.disabled = true

	NetworkManager.join_sala(code, student)


func _on_exit_sala_pressed() -> void:
	AudioManager.play_sfx("button_press")
	NetworkManager.exit_sala()


func _connect_network_signals() -> void:
	if has_node("/root/NetworkManager"):
		NetworkManager.sala_joined.connect(_on_sala_joined)
		NetworkManager.sala_join_failed.connect(_on_sala_join_failed)
		NetworkManager.sala_exited.connect(_on_sala_exited)


func _on_sala_joined(_sala_data: Dictionary) -> void:
	_sala_modal.visible = false
	_btn_modal_join.disabled = false
	AudioManager.play_sfx("button_press")
	_update_sala_state_ui()
	_refresh_level_list()


func _on_sala_join_failed(error_message: String) -> void:
	_btn_modal_join.disabled = false
	_lbl_modal_status.text = "❌ " + error_message
	_lbl_modal_status.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	AudioManager.play_sfx("button_press")


func _on_sala_exited() -> void:
	AudioManager.play_sfx("button_press")
	_update_sala_state_ui()
	_refresh_level_list()


func _update_sala_state_ui() -> void:
	var in_sala: bool = (has_node("/root/NetworkManager") and NetworkManager.is_in_sala)
	if in_sala:
		if _title_label:
			_title_label.visible = false
		if _sala_banner:
			_sala_banner.visible = true
			var s_data: Dictionary = NetworkManager.current_sala_data
			var s_code: String = NetworkManager.current_sala_code
			var s_name: String = s_data.get("nombre", "Sala de Geometría")
			var s_student: String = NetworkManager.current_student_name
			if _lbl_sala_code:
				_lbl_sala_code.text = "SALA: %s" % s_code
			if _lbl_sala_name:
				_lbl_sala_name.text = s_name
			if _lbl_sala_student:
				_lbl_sala_student.text = "👤 %s" % s_student
		if _btn_room_code:
			_btn_room_code.visible = false
	else:
		if _title_label:
			_title_label.visible = true
		if _sala_banner:
			_sala_banner.visible = false
		if _btn_room_code:
			_btn_room_code.visible = true


func _refresh_level_list() -> void:
	if _left_vbox:
		for child in _left_vbox.get_children():
			child.queue_free()
		_populate_level_buttons()

	var first_unlocked := _get_first_unlocked_level()
	if first_unlocked != "":
		_select_level(first_unlocked)
	else:
		_select_level(LEVEL_IDS[0])


