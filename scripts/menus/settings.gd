## Settings screen: pixel-art UI con toggles de pantalla completa, volumen,
## botón de estadísticas y botón de reiniciar progreso con confirmación.
extends Control

# --- Textures ---

const TEX_YES_ON = preload("res://assets/sprites/ui/btn_yes_on.png")
const TEX_NO_ON  = preload("res://assets/sprites/ui/btn_no_on.png")

const TEX_PROG_0   = preload("res://assets/sprites/ui/progress_empty.png")
const TEX_PROG_50  = preload("res://assets/sprites/ui/progress_50.png")
const TEX_PROG_100 = preload("res://assets/sprites/ui/progress_100.png")

# --- Node References ---

@onready var _btn_fullscreen:    TextureButton = %BtnFullscreenToggle
@onready var _music_progress:    TextureRect   = %MusicProgressRect
@onready var _sfx_progress:      TextureRect   = %SfxProgressRect
@onready var _music_value_label: Label         = %MusicValueLabel
@onready var _sfx_value_label:   Label         = %SfxValueLabel
@onready var _back_button:       BaseButton    = %BackButton

@onready var _btn_music_dec: BaseButton = %BtnMusicDec
@onready var _btn_music_inc: BaseButton = %BtnMusicInc
@onready var _btn_sfx_dec:   BaseButton = %BtnSfxDec
@onready var _btn_sfx_inc:   BaseButton = %BtnSfxInc

@onready var _btn_statistics:    Button = %BtnStatistics
@onready var _btn_reset_progress: Button = %BtnResetProgress

@onready var _btn_character_boy:  Button = %BtnCharacterBoy
@onready var _btn_character_girl: Button = %BtnCharacterGirl

# --- Private Variables ---

var _fullscreen_active: bool = false
var _character_gender: String = "boy"
var _music_vol_step: int = 2  # 0: 0%, 1: 50%, 2: 100%
var _sfx_vol_step:   int = 2

## Referencia al panel de confirmación activo (para evitar duplicados).
var _confirm_panel: Control = null


# --- Lifecycle ---

func _ready() -> void:
	_load_current_settings()
	_connect_signals()
	_setup_button_animations()


# --- Private Functions ---

func _load_current_settings() -> void:
	var settings_mgr := _get_settings_manager()
	if settings_mgr:
		var fs_val  = settings_mgr.get_setting("fullscreen")
		_fullscreen_active = bool(fs_val) if fs_val != null else false

		var mus_val = settings_mgr.get_setting("music_volume")
		var mus_num: int = int(mus_val) if mus_val != null else 80
		_music_vol_step = 2 if mus_num >= 75 else (1 if mus_num >= 25 else 0)

		var sfx_val = settings_mgr.get_setting("sfx_volume")
		var sfx_num: int = int(sfx_val) if sfx_val != null else 80
		_sfx_vol_step = 2 if sfx_num >= 75 else (1 if sfx_num >= 25 else 0)

		var char_val = settings_mgr.get_setting("character_gender")
		_character_gender = str(char_val) if char_val != null else "boy"

	_update_fullscreen_ui()
	_update_character_ui()
	_update_music_ui()
	_update_sfx_ui()


func _connect_signals() -> void:
	_btn_fullscreen.pressed.connect(_on_fullscreen_toggled)

	if _btn_character_boy:
		_btn_character_boy.pressed.connect(func(): _set_character("boy"))
	if _btn_character_girl:
		_btn_character_girl.pressed.connect(func(): _set_character("girl"))

	_btn_music_dec.pressed.connect(func(): _change_music_step(-1))
	_btn_music_inc.pressed.connect(func(): _change_music_step(1))

	_btn_sfx_dec.pressed.connect(func(): _change_sfx_step(-1))
	_btn_sfx_inc.pressed.connect(func(): _change_sfx_step(1))

	_back_button.pressed.connect(_on_back_pressed)
	_btn_statistics.pressed.connect(_on_statistics_pressed)
	_btn_reset_progress.pressed.connect(_on_reset_progress_pressed)


func _setup_button_animations() -> void:
	var buttons: Array = [
		_back_button, _btn_fullscreen,
		_btn_character_boy, _btn_character_girl,
		_btn_music_dec, _btn_music_inc,
		_btn_sfx_dec, _btn_sfx_inc,
		_btn_statistics, _btn_reset_progress,
	]
	for btn in buttons:
		if not btn:
			continue
		btn.pivot_offset = btn.custom_minimum_size / 2.0 if btn.custom_minimum_size != Vector2.ZERO else Vector2(23, 23)
		btn.mouse_entered.connect(func():
			AudioManager.play_sfx("button_press")
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.09)
		)
		btn.mouse_exited.connect(func():
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.09)
		)


# --- Fullscreen ---

func _on_fullscreen_toggled() -> void:
	AudioManager.play_sfx("button_press")
	_fullscreen_active = not _fullscreen_active
	var settings_mgr := _get_settings_manager()
	if settings_mgr:
		settings_mgr.set_fullscreen(_fullscreen_active)
	_update_fullscreen_ui()
	_auto_save()


func _update_fullscreen_ui() -> void:
	if _fullscreen_active:
		_btn_fullscreen.texture_normal = TEX_YES_ON
	else:
		_btn_fullscreen.texture_normal = TEX_NO_ON


# --- Character Selection ---

func _set_character(gender: String) -> void:
	AudioManager.play_sfx("button_press")
	_character_gender = gender
	var settings_mgr := _get_settings_manager()
	if settings_mgr:
		settings_mgr.set_character_gender(gender)
	_update_character_ui()
	_auto_save()


func _update_character_ui() -> void:
	if _btn_character_boy == null or _btn_character_girl == null:
		return

	var active_boy := _character_gender == "boy"

	var style_active_boy := StyleBoxFlat.new()
	style_active_boy.bg_color = Color(0.18, 0.45, 0.85, 1.0)
	style_active_boy.border_color = Color(1.0, 0.85, 0.3, 1.0)
	style_active_boy.set_border_width_all(3)
	style_active_boy.set_corner_radius_all(8)

	var style_active_girl := StyleBoxFlat.new()
	style_active_girl.bg_color = Color(0.78, 0.25, 0.52, 1.0)
	style_active_girl.border_color = Color(1.0, 0.85, 0.3, 1.0)
	style_active_girl.set_border_width_all(3)
	style_active_girl.set_corner_radius_all(8)

	var style_inactive := StyleBoxFlat.new()
	style_inactive.bg_color = Color(0.15, 0.18, 0.28, 0.85)
	style_inactive.border_color = Color(0.3, 0.35, 0.45, 0.7)
	style_inactive.set_border_width_all(1)
	style_inactive.set_corner_radius_all(8)

	if active_boy:
		_btn_character_boy.add_theme_stylebox_override("normal", style_active_boy)
		_btn_character_boy.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6, 1.0))
		_btn_character_girl.add_theme_stylebox_override("normal", style_inactive)
		_btn_character_girl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 0.85))
	else:
		_btn_character_boy.add_theme_stylebox_override("normal", style_inactive)
		_btn_character_boy.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 0.85))
		_btn_character_girl.add_theme_stylebox_override("normal", style_active_girl)
		_btn_character_girl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6, 1.0))


# --- Music Volume ---

func _change_music_step(delta: int) -> void:
	AudioManager.play_sfx("button_press")
	_music_vol_step = clamp(_music_vol_step + delta, 0, 2)
	var volume_percent: int = _step_to_percent(_music_vol_step)
	var settings_mgr := _get_settings_manager()
	if settings_mgr:
		settings_mgr.set_music_volume(volume_percent)
	_update_music_ui()
	_auto_save()


func _update_music_ui() -> void:
	var volume_percent: int = _step_to_percent(_music_vol_step)
	_music_value_label.text = "%d%%" % volume_percent
	match _music_vol_step:
		0: _music_progress.texture = TEX_PROG_0
		1: _music_progress.texture = TEX_PROG_50
		2: _music_progress.texture = TEX_PROG_100


# --- SFX Volume ---

func _change_sfx_step(delta: int) -> void:
	AudioManager.play_sfx("button_press")
	_sfx_vol_step = clamp(_sfx_vol_step + delta, 0, 2)
	var volume_percent: int = _step_to_percent(_sfx_vol_step)
	var settings_mgr := _get_settings_manager()
	if settings_mgr:
		settings_mgr.set_sfx_volume(volume_percent)
	_update_sfx_ui()
	_auto_save()


func _update_sfx_ui() -> void:
	var volume_percent: int = _step_to_percent(_sfx_vol_step)
	_sfx_value_label.text = "%d%%" % volume_percent
	match _sfx_vol_step:
		0: _sfx_progress.texture = TEX_PROG_0
		1: _sfx_progress.texture = TEX_PROG_50
		2: _sfx_progress.texture = TEX_PROG_100


# --- Statistics Button ---

func _on_statistics_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr:
		game_mgr.transition_to_scene("res://scenes/menus/statistics.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/statistics.tscn")


# --- Reset Progress Button ---

func _on_reset_progress_pressed() -> void:
	AudioManager.play_sfx("button_press")
	# Evitar abrir dos paneles a la vez
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return
	_show_confirm_reset_dialog()


## Muestra un panel de confirmación flotante sobre la pantalla de configuración.
func _show_confirm_reset_dialog() -> void:
	# Overlay oscuro
	var overlay := ColorRect.new()
	overlay.name = "ConfirmOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.55)
	overlay.z_index = 10
	add_child(overlay)

	# Panel central
	var panel := PanelContainer.new()
	panel.name = "ConfirmPanel"
	panel.custom_minimum_size = Vector2(500, 220)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.z_index = 11
	add_child(panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.22, 0.97)
	style.set_corner_radius_all(14)
	style.content_margin_left   = 28.0
	style.content_margin_right  = 28.0
	style.content_margin_top    = 24.0
	style.content_margin_bottom = 24.0
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	# Título
	var lbl_title := Label.new()
	lbl_title.text = "⚠ Reiniciar Progreso"
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_size_override("font_size", 24)
	lbl_title.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2, 1.0))
	lbl_title.add_theme_constant_override("outline_size", 4)
	lbl_title.add_theme_color_override("font_outline_color", Color.BLACK)
	vbox.add_child(lbl_title)

	# Mensaje
	var lbl_msg := Label.new()
	lbl_msg.text = "¿Estás seguro? Se borrarán todos los niveles\ncompletados, puntajes y estadísticas.\nEsta acción no se puede deshacer."
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.add_theme_font_size_override("font_size", 17)
	lbl_msg.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1.0))
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(lbl_msg)

	# Botones
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 24)
	vbox.add_child(hbox)

	var btn_cancel := Button.new()
	btn_cancel.text = "Cancelar"
	btn_cancel.custom_minimum_size = Vector2(160, 46)
	btn_cancel.add_theme_font_size_override("font_size", 18)
	btn_cancel.add_theme_color_override("font_color", Color.WHITE)
	var style_cancel := StyleBoxFlat.new()
	style_cancel.bg_color = Color(0.3, 0.3, 0.5, 0.9)
	style_cancel.set_corner_radius_all(8)
	btn_cancel.add_theme_stylebox_override("normal", style_cancel)
	hbox.add_child(btn_cancel)

	var btn_confirm := Button.new()
	btn_confirm.text = "Sí, reiniciar"
	btn_confirm.custom_minimum_size = Vector2(160, 46)
	btn_confirm.add_theme_font_size_override("font_size", 18)
	btn_confirm.add_theme_color_override("font_color", Color.WHITE)
	var style_confirm := StyleBoxFlat.new()
	style_confirm.bg_color = Color(0.7, 0.15, 0.15, 0.95)
	style_confirm.set_corner_radius_all(8)
	btn_confirm.add_theme_stylebox_override("normal", style_confirm)
	hbox.add_child(btn_confirm)

	_confirm_panel = panel

	btn_cancel.pressed.connect(func():
		AudioManager.play_sfx("button_press")
		overlay.queue_free()
		panel.queue_free()
		_confirm_panel = null
	)

	btn_confirm.pressed.connect(func():
		AudioManager.play_sfx("button_press")
		_do_reset_progress()
		overlay.queue_free()
		panel.queue_free()
		_confirm_panel = null
	)


## Ejecuta el reinicio real del progreso.
func _do_reset_progress() -> void:
	var save_mgr := _get_save_manager()
	if save_mgr == null:
		push_error("Settings: SaveManager no disponible para resetear.")
		return

	# Reiniciar datos de save
	save_mgr.reset_to_defaults()
	save_mgr.save_game()

	# Reiniciar estadísticas
	var stats_mgr := _get_stats_manager()
	if stats_mgr and stats_mgr.has_method("reset_stats"):
		stats_mgr.reset_stats()

	# Recargar estados de desbloqueo en LevelManager
	var level_mgr := _get_level_manager()
	if level_mgr and level_mgr.has_method("_load_unlock_states"):
		level_mgr.call("_load_unlock_states")

	# Mostrar feedback visual breve
	_show_reset_confirmation_toast()


## Muestra un toast temporal de "progreso reiniciado".
func _show_reset_confirmation_toast() -> void:
	var toast := Label.new()
	toast.text = "✓ Progreso reiniciado"
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 20)
	toast.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4, 1.0))
	toast.add_theme_constant_override("outline_size", 5)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.offset_top  = 120.0
	toast.offset_left = -200.0
	toast.offset_right = 200.0
	toast.z_index = 20
	add_child(toast)

	var tween := create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(toast.queue_free)


# --- Helpers ---

func _step_to_percent(step: int) -> int:
	match step:
		0: return 0
		1: return 50
		2: return 100
		_: return 100


func _auto_save() -> void:
	var save_mgr := _get_save_manager()
	if save_mgr:
		save_mgr.save_game()


func _on_back_pressed() -> void:
	AudioManager.play_sfx("button_press")
	var game_mgr := _get_game_manager()
	if game_mgr:
		game_mgr.transition_to_scene("res://scenes/menus/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


# --- Autoload Getters ---

func _get_settings_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("SettingsManager"):
		return root.get_node("SettingsManager")
	return null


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


func _get_stats_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("StatsManager"):
		return root.get_node("StatsManager")
	return null


func _get_level_manager() -> Node:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_node("LevelManager"):
		return root.get_node("LevelManager")
	return null
