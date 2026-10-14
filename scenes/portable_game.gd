extends Node2D

# ============================================================================
# GEOMETRY WORLD - Complete Portable Mini-Game
# A single-file educational platformer prototype
# Attach to a Node2D and run - no external resources needed
# ============================================================================

# --- CONSTANTS ---
const SCREEN_W := 1280
const SCREEN_H := 720
const GRAVITY := 1200.0
const PLAYER_SPEED := 300.0
const PLAYER_JUMP := -520.0
const ENEMY_SPEED := 100.0

# --- GAME STATE ---
enum State { MENU, LEVEL_SELECT, PLAYING, QUESTION, LEVEL_COMPLETE, GAME_OVER }
var current_state: State = State.MENU
var current_level: int = 0
var lives: int = 3
var coins: int = 0
var score: int = 0
var level_2_unlocked: bool = false
var is_dying: bool = false

# --- PLAYER VARS ---
var player: CharacterBody2D = null
var player_velocity := Vector2.ZERO
var can_double_jump := true
var player_spawn := Vector2(100, 500)
var player_facing_right := true

# --- ENEMY VARS ---
var enemies: Array = []
var enemy_directions: Array = []
var enemy_left_bounds: Array = []
var enemy_right_bounds: Array = []

# --- LEVEL DATA ---
var platforms: Array = []
var coin_nodes: Array = []
var question_wall: Area2D = null
var question_answered := false
var goal_area: Area2D = null

# --- UI REFS ---
var hud_layer: CanvasLayer = null
var question_panel: Control = null

# --- QUESTIONS DATA ---
var questions := {
	1: {
		"text": "¿Cuántos lados tiene un triángulo?",
		"options": ["2", "3", "4", "5"],
		"correct": 1
	},
	2: {
		"text": "¿Cuál es el área de un rectángulo de 4x3?",
		"options": ["7", "12", "16", "24"],
		"correct": 1
	}
}

# --- LEVEL CONFIGS ---
var level_configs := {
	1: {
		"name": "Colombia",
		"difficulty": "Fácil",
		"bg_top": Color(0.1, 0.5, 0.2),
		"bg_bottom": Color(0.05, 0.25, 0.1),
		"platform_color": Color(0.2, 0.6, 0.3),
		"platform_dark": Color(0.1, 0.4, 0.15),
	},
	2: {
		"name": "Egipto",
		"difficulty": "Medio",
		"bg_top": Color(0.85, 0.7, 0.3),
		"bg_bottom": Color(0.5, 0.3, 0.1),
		"platform_color": Color(0.7, 0.55, 0.25),
		"platform_dark": Color(0.5, 0.35, 0.1),
	}
}

# ============================================================================
# READY & STATE MANAGEMENT
# ============================================================================

func _ready() -> void:
	_change_state(State.MENU)

func _change_state(new_state: State) -> void:
	# Clear all children
	for child in get_children():
		child.queue_free()
	enemies.clear()
	enemy_directions.clear()
	enemy_left_bounds.clear()
	enemy_right_bounds.clear()
	platforms.clear()
	coin_nodes.clear()
	question_wall = null
	goal_area = null
	player = null
	hud_layer = null
	question_panel = null

	current_state = new_state
	# Wait a frame for cleanup
	await get_tree().process_frame

	match current_state:
		State.MENU:
			_build_main_menu()
		State.LEVEL_SELECT:
			_build_level_select()
		State.PLAYING:
			_build_level(current_level)
		State.LEVEL_COMPLETE:
			_build_level_complete()
		State.GAME_OVER:
			_build_game_over()

# ============================================================================
# MAIN MENU
# ============================================================================

func _build_main_menu() -> void:
	# Background gradient
	var bg := _create_gradient_bg(Color(0.05, 0.05, 0.2), Color(0.3, 0.1, 0.4))
	add_child(bg)

	# Title
	var title := Label.new()
	title.text = "Geometry World"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 120)
	title.size = Vector2(SCREEN_W, 100)
	add_child(title)

	# Subtitle
	var subtitle := Label.new()
	subtitle.text = "Aventura Educativa de Geometría"
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(0, 200)
	subtitle.size = Vector2(SCREEN_W, 50)
	add_child(subtitle)

	# Decorative shapes
	var shapes := _create_menu_shapes()
	add_child(shapes)

	# Play button
	var play_btn := _create_styled_button("Jugar", Vector2(SCREEN_W/2 - 120, 380), Vector2(240, 60))
	play_btn.pressed.connect(_on_play_pressed)
	add_child(play_btn)

	# Exit button
	var exit_btn := _create_styled_button("Salir", Vector2(SCREEN_W/2 - 120, 470), Vector2(240, 60))
	exit_btn.pressed.connect(_on_exit_pressed)
	add_child(exit_btn)

func _create_menu_shapes() -> Node2D:
	var container := Node2D.new()
	# Floating geometric shapes as decoration
	var script_code := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Triangle
	var t_offset := Vector2(200, 400) + Vector2(sin(time * 0.8) * 20, cos(time * 0.6) * 15)
	var tri := PackedVector2Array([t_offset + Vector2(0, -30), t_offset + Vector2(26, 15), t_offset + Vector2(-26, 15)])
	draw_colored_polygon(tri, Color(1, 0.8, 0.2, 0.6))
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 0.9, 0.4), 2.0)
	# Circle
	var c_offset := Vector2(1080, 350) + Vector2(cos(time * 0.7) * 15, sin(time * 0.9) * 20)
	draw_arc(c_offset, 25, 0, TAU, 32, Color(0.4, 0.8, 1.0, 0.6), 3.0)
	# Square
	var s_offset := Vector2(180, 550) + Vector2(sin(time * 0.5) * 10, cos(time * 0.7) * 12)
	draw_rect(Rect2(s_offset - Vector2(20,20), Vector2(40,40)), Color(0.5, 1.0, 0.5, 0.5), false, 2.5)
	# Pentagon at right
	var p_offset := Vector2(1050, 550) + Vector2(cos(time * 0.6) * 12, sin(time * 0.8) * 10)
	var pent := PackedVector2Array()
	for i in range(5):
		var angle := -PI/2 + i * TAU/5
		pent.append(p_offset + Vector2(cos(angle), sin(angle)) * 22)
	draw_colored_polygon(pent, Color(1.0, 0.4, 0.7, 0.5))
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	container.set_script(script)
	return container

func _on_play_pressed() -> void:
	_change_state(State.LEVEL_SELECT)

func _on_exit_pressed() -> void:
	get_tree().quit()

# ============================================================================
# LEVEL SELECTOR
# ============================================================================

func _build_level_select() -> void:
	# Background gradient
	var bg := _create_gradient_bg(Color(0.05, 0.2, 0.25), Color(0.05, 0.05, 0.2))
	add_child(bg)

	# Title
	var title := Label.new()
	title.text = "Selecciona un Nivel"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 60)
	title.size = Vector2(SCREEN_W, 80)
	add_child(title)

	# Level cards
	var card_w := 320
	var card_h := 360
	var spacing := 80
	var total_w := card_w * 2 + spacing
	var start_x := (SCREEN_W - total_w) / 2

	for i in range(1, 3):
		var config = level_configs[i]
		var is_locked := (i == 2 and not level_2_unlocked)
		var card := _create_level_card(i, config, Vector2(start_x + (i-1) * (card_w + spacing), 180), Vector2(card_w, card_h), is_locked)
		add_child(card)

	# Back button
	var back_btn := _create_styled_button("Volver", Vector2(SCREEN_W/2 - 100, 600), Vector2(200, 50))
	back_btn.pressed.connect(func(): _change_state(State.MENU))
	add_child(back_btn)

func _create_level_card(level_id: int, config: Dictionary, pos: Vector2, card_size: Vector2, is_locked: bool) -> Control:
	var panel := Panel.new()
	panel.position = pos
	panel.size = card_size

	# Style the panel
	var style := StyleBoxFlat.new()
	if is_locked:
		style.bg_color = Color(0.1, 0.1, 0.15, 0.9)
		style.border_color = Color(0.3, 0.3, 0.4)
	else:
		style.bg_color = Color(0.15, 0.15, 0.3, 0.9)
		style.border_color = Color(0.4, 0.6, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", style)

	# Country name
	var name_lbl := Label.new()
	name_lbl.text = config["name"]
	name_lbl.add_theme_font_size_override("font_size", 32)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.position = Vector2(0, 30)
	name_lbl.size = Vector2(card_size.x, 50)
	panel.add_child(name_lbl)

	# Difficulty
	var diff_lbl := Label.new()
	diff_lbl.text = "Dificultad: " + config["difficulty"]
	diff_lbl.add_theme_font_size_override("font_size", 18)
	diff_lbl.add_theme_color_override("font_color", Color(0.7, 0.8, 1.0))
	diff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_lbl.position = Vector2(0, 85)
	diff_lbl.size = Vector2(card_size.x, 30)
	panel.add_child(diff_lbl)

	# Preview icon (colored shape representing theme)
	var preview := _create_level_preview(level_id, config)
	preview.position = Vector2(card_size.x/2, 190)
	panel.add_child(preview)

	# Play button on card
	var play_btn := _create_styled_button("Jugar" if not is_locked else "🔒 Bloqueado", Vector2(card_size.x/2 - 70, card_size.y - 75), Vector2(140, 45))
	if not is_locked:
		play_btn.pressed.connect(func(): _start_level(level_id))
	else:
		play_btn.disabled = true
	panel.add_child(play_btn)

	return panel

func _create_level_preview(level_id: int, config: Dictionary) -> Node2D:
	var node := Node2D.new()
	var top_col: Color = config["bg_top"]
	var lvl: int = level_id
	var script_code := """extends Node2D
var level_id := %d
var col := Color(%f, %f, %f)
func _draw():
	if level_id == 1:
		# Colombia - green mountains
		var pts := PackedVector2Array([Vector2(-60, 40), Vector2(-20, -30), Vector2(10, 10), Vector2(40, -40), Vector2(70, 40)])
		draw_colored_polygon(pts, col)
		draw_polyline(pts, col.lightened(0.3), 2.0)
	else:
		# Egypt - pyramid
		var pts := PackedVector2Array([Vector2(-50, 40), Vector2(0, -40), Vector2(50, 40)])
		draw_colored_polygon(pts, col)
		draw_polyline(pts + PackedVector2Array([pts[0]]), col.lightened(0.3), 2.0)
		# Sun
		draw_arc(Vector2(40, -30), 12, 0, TAU, 16, Color(1, 0.9, 0.3), 3.0)
""" % [lvl, top_col.r, top_col.g, top_col.b]
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	node.set_script(script)
	return node

func _start_level(level_id: int) -> void:
	current_level = level_id
	lives = 3
	coins = 0
	score = 0
	question_answered = false
	is_dying = false
	_change_state(State.PLAYING)

# ============================================================================
# BUILD LEVEL
# ============================================================================

func _build_level(level_id: int) -> void:
	var config = level_configs[level_id]

	# Background
	var bg := _create_gradient_bg(config["bg_top"], config["bg_bottom"])
	add_child(bg)

	# Camera setup - we'll use a Camera2D on the player
	# Build platforms
	_build_platforms(level_id, config)

	# Build player
	_build_player()

	# Build enemies
	_build_enemies(level_id)

	# Build coins
	_build_coins(level_id)

	# Build question wall
	if not question_answered:
		_build_question_wall(level_id)

	# Build goal
	_build_goal(level_id)

	# Build educational signs
	_build_signs(level_id)

	# Build HUD
	_build_hud(config)

	# Kill zone at bottom
	var kill_zone := Area2D.new()
	var kill_shape := CollisionShape2D.new()
	var kill_rect := RectangleShape2D.new()
	kill_rect.size = Vector2(5000, 50)
	kill_shape.shape = kill_rect
	kill_zone.position = Vector2(1200, 800)
	kill_zone.add_child(kill_shape)
	kill_zone.body_entered.connect(_on_kill_zone_entered)
	kill_zone.collision_layer = 0
	kill_zone.collision_mask = 1  # Detect player
	add_child(kill_zone)

# ============================================================================
# PLATFORMS
# ============================================================================

func _build_platforms(level_id: int, config: Dictionary) -> void:
	var platform_data: Array = []

	if level_id == 1:
		# Colombia - green forest platforms
		platform_data = [
			# Ground floor
			{"pos": Vector2(400, 650), "size": Vector2(900, 40)},
			{"pos": Vector2(1400, 650), "size": Vector2(400, 40)},
			{"pos": Vector2(2200, 650), "size": Vector2(800, 40)},
			# Mid platforms
			{"pos": Vector2(250, 500), "size": Vector2(200, 25)},
			{"pos": Vector2(550, 450), "size": Vector2(180, 25)},
			{"pos": Vector2(850, 400), "size": Vector2(160, 25)},
			{"pos": Vector2(1150, 480), "size": Vector2(200, 25)},
			{"pos": Vector2(1500, 500), "size": Vector2(180, 25)},
			# Upper platforms
			{"pos": Vector2(700, 300), "size": Vector2(150, 20)},
			{"pos": Vector2(1000, 320), "size": Vector2(150, 20)},
			# After question wall area
			{"pos": Vector2(1900, 550), "size": Vector2(200, 25)},
			{"pos": Vector2(2100, 480), "size": Vector2(160, 25)},
			{"pos": Vector2(2400, 550), "size": Vector2(200, 25)},
		]
	else:
		# Egypt - sandy desert with pyramid-style platforms
		platform_data = [
			# Ground
			{"pos": Vector2(500, 650), "size": Vector2(1100, 40)},
			{"pos": Vector2(1600, 650), "size": Vector2(400, 40)},
			{"pos": Vector2(2300, 650), "size": Vector2(900, 40)},
			# Stepped pyramid platforms
			{"pos": Vector2(300, 520), "size": Vector2(250, 25)},
			{"pos": Vector2(600, 430), "size": Vector2(200, 25)},
			{"pos": Vector2(900, 350), "size": Vector2(180, 25)},
			{"pos": Vector2(1200, 430), "size": Vector2(200, 25)},
			{"pos": Vector2(1500, 500), "size": Vector2(180, 25)},
			# After wall
			{"pos": Vector2(1900, 520), "size": Vector2(200, 25)},
			{"pos": Vector2(2150, 440), "size": Vector2(180, 25)},
			{"pos": Vector2(2400, 360), "size": Vector2(200, 25)},
			{"pos": Vector2(2600, 500), "size": Vector2(250, 25)},
			{"pos": Vector2(2700, 650), "size": Vector2(200, 40)},
		]

	for data in platform_data:
		var platform := _create_platform(data["pos"], data["size"], config)
		add_child(platform)
		platforms.append(platform)

func _create_platform(pos: Vector2, size: Vector2, config: Dictionary) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 4  # platforms layer

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)

	# Visual
	var col_top: Color = config["platform_color"]
	var col_bot: Color = config["platform_dark"]
	var sz: Vector2 = size
	var script_code := """extends Node2D
var sz := Vector2(%f, %f)
var col_top := Color(%f, %f, %f)
var col_bot := Color(%f, %f, %f)
func _draw():
	var r := Rect2(-sz/2, sz)
	# Main body
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.7)), col_top)
	# Darker bottom edge
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.7), Vector2(r.size.x, r.size.y * 0.3)), col_bot)
	# Top highlight line
	draw_line(r.position, r.position + Vector2(r.size.x, 0), col_top.lightened(0.3), 2.0)
""" % [sz.x, sz.y, col_top.r, col_top.g, col_top.b, col_bot.r, col_bot.g, col_bot.b]
	var visual := Node2D.new()
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	body.add_child(visual)

	return body

# ============================================================================
# PLAYER
# ============================================================================

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.position = player_spawn
	player.collision_layer = 1  # player layer
	player.collision_mask = 4  # collide with platforms only (enemy collision handled manually)

	# Collision shape
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 14.0
	capsule.height = 52.0
	shape.shape = capsule
	player.add_child(shape)

	# Visual - blue character with eyes
	var visual := Node2D.new()
	var script_code := """extends Node2D
var facing_right := true
func _draw():
	# Body - blue rounded rect
	var body_rect := Rect2(-16, -28, 32, 56)
	draw_rect(body_rect, Color(0.2, 0.4, 0.9), true)
	# Lighter center
	draw_rect(Rect2(-10, -22, 20, 44), Color(0.3, 0.5, 1.0), true)
	# Eyes
	var eye_offset := 6.0 if facing_right else -6.0
	draw_circle(Vector2(-5 + eye_offset * 0.3, -12), 5, Color.WHITE)
	draw_circle(Vector2(5 + eye_offset * 0.3, -12), 5, Color.WHITE)
	# Pupils
	draw_circle(Vector2(-4 + eye_offset * 0.5, -12), 2.5, Color(0.1, 0.1, 0.2))
	draw_circle(Vector2(6 + eye_offset * 0.5, -12), 2.5, Color(0.1, 0.1, 0.2))
	# Mouth
	var mouth_x := 2.0 if facing_right else -2.0
	draw_arc(Vector2(mouth_x, 2), 5, 0.2, PI - 0.2, 8, Color.WHITE, 2.0)
	# Feet
	draw_rect(Rect2(-12, 24, 10, 6), Color(0.15, 0.3, 0.7), true)
	draw_rect(Rect2(2, 24, 10, 6), Color(0.15, 0.3, 0.7), true)
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	player.add_child(visual)

	# Camera
	var cam := Camera2D.new()
	cam.limit_top = 0
	cam.limit_bottom = 750
	cam.limit_left = 0
	cam.limit_right = 3000
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)

	# Player area for detecting coins/triggers
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 16 | 32  # triggers and collectibles... wait
	# Actually we handle collisions differently - the coins/walls are areas that detect the player body
	player.add_child(area)

	add_child(player)
	player_velocity = Vector2.ZERO
	can_double_jump = true

# ============================================================================
# ENEMIES
# ============================================================================

func _build_enemies(level_id: int) -> void:
	var enemy_data: Array = []

	if level_id == 1:
		enemy_data = [
			{"pos": Vector2(500, 622), "left": 350, "right": 650},
			{"pos": Vector2(1300, 622), "left": 1200, "right": 1500},
		]
	else:
		enemy_data = [
			{"pos": Vector2(400, 622), "left": 200, "right": 600},
			{"pos": Vector2(900, 622), "left": 750, "right": 1050},
			{"pos": Vector2(2400, 622), "left": 2200, "right": 2600},
		]

	for data in enemy_data:
		var enemy := _create_enemy(data["pos"])
		add_child(enemy)
		enemies.append(enemy)
		enemy_directions.append(1.0)
		enemy_left_bounds.append(data["left"])
		enemy_right_bounds.append(data["right"])

func _create_enemy(pos: Vector2) -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.position = pos
	body.collision_layer = 2  # enemy layer
	body.collision_mask = 4  # collide with platforms

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 32)
	shape.shape = rect
	shape.position = Vector2(0, 0)
	body.add_child(shape)

	# Visual - red triangle enemy with angry eyes
	var visual := Node2D.new()
	var script_code := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Spiky triangle body
	var pts := PackedVector2Array([
		Vector2(0, -20),
		Vector2(18, 16),
		Vector2(-18, 16)
	])
	draw_colored_polygon(pts, Color(0.9, 0.15, 0.1))
	# Darker outline
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.6, 0.05, 0.05), 2.0)
	# Angry eyes
	draw_circle(Vector2(-6, -2), 4, Color.WHITE)
	draw_circle(Vector2(6, -2), 4, Color.WHITE)
	draw_circle(Vector2(-5, -1), 2, Color(0.2, 0, 0))
	draw_circle(Vector2(7, -1), 2, Color(0.2, 0, 0))
	# Angry eyebrows
	draw_line(Vector2(-10, -8), Vector2(-3, -5), Color(0.3, 0, 0), 2.0)
	draw_line(Vector2(10, -8), Vector2(3, -5), Color(0.3, 0, 0), 2.0)
	# Bounce effect
	position.y = sin(time * 3.0) * 2.0
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	body.add_child(visual)

	# Area for player detection (stomp / hit)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 1  # detect player
	var area_shape := CollisionShape2D.new()
	var area_rect := RectangleShape2D.new()
	area_rect.size = Vector2(36, 36)
	area_shape.shape = area_rect
	area.add_child(area_shape)
	body.add_child(area)

	return body

# ============================================================================
# COINS
# ============================================================================

func _build_coins(level_id: int) -> void:
	var coin_positions: Array = []

	if level_id == 1:
		coin_positions = [
			Vector2(300, 460), Vector2(400, 610), Vector2(550, 410),
			Vector2(700, 260), Vector2(850, 360), Vector2(1000, 280),
			Vector2(1150, 440), Vector2(1400, 610), Vector2(2100, 440),
			Vector2(2300, 610),
		]
	else:
		coin_positions = [
			Vector2(350, 480), Vector2(500, 610), Vector2(600, 390),
			Vector2(800, 610), Vector2(900, 310), Vector2(1100, 610),
			Vector2(1200, 390), Vector2(1500, 460), Vector2(2150, 400),
			Vector2(2400, 320), Vector2(2600, 460), Vector2(2650, 610),
		]

	for pos in coin_positions:
		var coin := _create_coin(pos)
		add_child(coin)
		coin_nodes.append(coin)

func _create_coin(pos: Vector2) -> Area2D:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 16  # collectibles
	area.collision_mask = 1  # detect player body

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	area.add_child(shape)

	# Visual - golden coin with shine
	var visual := Node2D.new()
	var script_code := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Outer circle
	draw_circle(Vector2.ZERO, 13, Color(0.9, 0.75, 0.1))
	# Inner circle
	draw_circle(Vector2.ZERO, 10, Color(1.0, 0.85, 0.2))
	# Shine highlight
	var shine_offset := Vector2(-3, -3)
	draw_circle(shine_offset, 4, Color(1, 1, 0.7, 0.6 + sin(time * 4) * 0.3))
	# Edge ring
	draw_arc(Vector2.ZERO, 12, 0, TAU, 20, Color(0.7, 0.55, 0.05), 1.5)
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	area.add_child(visual)

	# Connect signal - the area detects the player entering
	area.body_entered.connect(_on_coin_collected.bind(area))

	return area

func _on_coin_collected(body: Node2D, coin: Area2D) -> void:
	if body == player:
		coins += 1
		score += 10
		coin.queue_free()
		coin_nodes.erase(coin)
		_update_hud()

# ============================================================================
# QUESTION WALL
# ============================================================================

func _build_question_wall(level_id: int) -> void:
	var wall_x := 1700.0 if level_id == 1 else 1800.0

	question_wall = Area2D.new()
	question_wall.position = Vector2(wall_x, 500)
	question_wall.collision_layer = 0
	question_wall.collision_mask = 1

	# Detection area is WIDER than the physical blocker so player triggers it before hitting wall
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(80, 300)
	shape.shape = rect
	question_wall.add_child(shape)

	# Physical blocker is thinner - centered inside the Area2D
	var blocker := StaticBody2D.new()
	blocker.name = "Blocker"
	var block_shape := CollisionShape2D.new()
	var block_rect := RectangleShape2D.new()
	block_rect.size = Vector2(20, 300)
	block_shape.shape = block_rect
	blocker.collision_layer = 4  # platforms
	blocker.add_child(block_shape)
	question_wall.add_child(blocker)

	# Visual - semi-transparent red wall with "?"
	var visual := Node2D.new()
	var script_code := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Semi-transparent red barrier
	var alpha := 0.5 + sin(time * 2.0) * 0.15
	draw_rect(Rect2(-20, -150, 40, 300), Color(0.9, 0.1, 0.1, alpha))
	# Border glow
	draw_rect(Rect2(-20, -150, 40, 300), Color(1, 0.3, 0.3, 0.8), false, 2.0)
	# Question mark
	draw_string(ThemeDB.fallback_font, Vector2(-12, 10), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.WHITE)
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	question_wall.add_child(visual)

	question_wall.body_entered.connect(_on_question_wall_touched)
	add_child(question_wall)

func _on_question_wall_touched(body: Node2D) -> void:
	if body == player and not question_answered and current_state == State.PLAYING:
		_show_question()

# ============================================================================
# QUESTION UI
# ============================================================================

func _show_question() -> void:
	current_state = State.QUESTION
	var q = questions[current_level]

	# Create a CanvasLayer for the question overlay
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	overlay.name = "QuestionOverlay"

	# Dark background
	var dark_bg := ColorRect.new()
	dark_bg.color = Color(0, 0, 0, 0.7)
	dark_bg.size = Vector2(SCREEN_W, SCREEN_H)
	overlay.add_child(dark_bg)

	# Question panel
	question_panel = Panel.new()
	question_panel.position = Vector2(SCREEN_W/2 - 300, SCREEN_H/2 - 200)
	question_panel.size = Vector2(600, 400)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.25, 0.95)
	panel_style.border_color = Color(0.4, 0.6, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(20)
	question_panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(question_panel)

	# Question text
	var q_label := Label.new()
	q_label.text = q["text"]
	q_label.add_theme_font_size_override("font_size", 24)
	q_label.add_theme_color_override("font_color", Color.WHITE)
	q_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_label.position = Vector2(30, 30)
	q_label.size = Vector2(540, 80)
	question_panel.add_child(q_label)

	# Option buttons
	for i in range(q["options"].size()):
		var btn := _create_styled_button(q["options"][i], Vector2(150, 130 + i * 60), Vector2(300, 48))
		btn.pressed.connect(_on_answer_selected.bind(i, q["correct"], overlay))
		question_panel.add_child(btn)

	add_child(overlay)

func _on_answer_selected(index: int, correct: int, overlay: CanvasLayer) -> void:
	if index == correct:
		# Correct answer!
		question_answered = true
		score += 50
		overlay.queue_free()
		current_state = State.PLAYING
		# Remove the wall
		if question_wall:
			question_wall.queue_free()
			question_wall = null
		_update_hud()
	else:
		# Wrong answer - flash red, lose a life
		lives -= 1
		if lives <= 0:
			overlay.queue_free()
			_change_state(State.GAME_OVER)
		else:
			# Flash feedback - just change panel color briefly
			var panel_style := StyleBoxFlat.new()
			panel_style.bg_color = Color(0.4, 0.05, 0.05, 0.95)
			panel_style.border_color = Color(1, 0.2, 0.2)
			panel_style.set_border_width_all(3)
			panel_style.set_corner_radius_all(20)
			question_panel.add_theme_stylebox_override("panel", panel_style)
			_update_hud()
			# Reset after a moment
			await get_tree().create_timer(0.5).timeout
			var normal_style := StyleBoxFlat.new()
			normal_style.bg_color = Color(0.1, 0.1, 0.25, 0.95)
			normal_style.border_color = Color(0.4, 0.6, 1.0)
			normal_style.set_border_width_all(3)
			normal_style.set_corner_radius_all(20)
			if is_instance_valid(question_panel):
				question_panel.add_theme_stylebox_override("panel", normal_style)

# ============================================================================
# GOAL
# ============================================================================

func _build_goal(level_id: int) -> void:
	var goal_pos := Vector2(2500, 610) if level_id == 1 else Vector2(2750, 610)

	goal_area = Area2D.new()
	goal_area.position = goal_pos
	goal_area.collision_layer = 0
	goal_area.collision_mask = 1

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(50, 80)
	shape.shape = rect
	goal_area.add_child(shape)

	# Visual - golden trophy/flag
	var visual := Node2D.new()
	var script_code := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Flag pole
	draw_line(Vector2(0, -50), Vector2(0, 30), Color(0.6, 0.4, 0.2), 4.0)
	# Flag - waving
	var wave := sin(time * 3.0) * 3.0
	var flag_pts := PackedVector2Array([
		Vector2(0, -50),
		Vector2(30 + wave, -40),
		Vector2(28 + wave * 0.5, -25),
		Vector2(0, -20)
	])
	draw_colored_polygon(flag_pts, Color(1.0, 0.85, 0.1))
	draw_polyline(flag_pts + PackedVector2Array([flag_pts[0]]), Color(0.8, 0.65, 0.0), 2.0)
	# Star on flag
	draw_circle(Vector2(14, -35), 5, Color(1, 1, 0.6))
	# Base
	draw_rect(Rect2(-15, 28, 30, 10), Color(0.5, 0.35, 0.15))
	# Glow
	var glow_alpha := 0.3 + sin(time * 2.0) * 0.15
	draw_circle(Vector2(0, -10), 35, Color(1, 0.9, 0.3, glow_alpha))
"""
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	visual.set_script(script)
	goal_area.add_child(visual)

	goal_area.body_entered.connect(_on_goal_reached)
	add_child(goal_area)

func _on_goal_reached(body: Node2D) -> void:
	if body == player:
		if current_level == 1:
			level_2_unlocked = true
		_change_state(State.LEVEL_COMPLETE)

# ============================================================================
# EDUCATIONAL SIGNS
# ============================================================================

func _build_signs(level_id: int) -> void:
	var sign_data: Array = []
	if level_id == 1:
		sign_data = [
			{"pos": Vector2(200, 600), "text": "¡Bienvenido a\nColombia!"},
			{"pos": Vector2(800, 350), "text": "Los triángulos\ntienen 3 lados"},
		]
	else:
		sign_data = [
			{"pos": Vector2(200, 600), "text": "¡Bienvenido a\nEgipto!"},
			{"pos": Vector2(700, 380), "text": "Área = base × altura"},
		]

	for data in sign_data:
		var sign_node := _create_sign(data["pos"], data["text"])
		add_child(sign_node)

func _create_sign(pos: Vector2, text: String) -> Node2D:
	var node := Node2D.new()
	node.position = pos

	var escaped_text := text.replace("\n", "\\n")
	var script_code := """extends Node2D
var sign_text := "%s"
func _draw():
	# Wooden post
	draw_rect(Rect2(-4, -10, 8, 50), Color(0.45, 0.3, 0.15))
	# Board background
	draw_rect(Rect2(-55, -55, 110, 50), Color(0.55, 0.4, 0.2))
	# Board lighter center (tan)
	draw_rect(Rect2(-50, -52, 100, 44), Color(0.75, 0.6, 0.35))
	# Border
	draw_rect(Rect2(-55, -55, 110, 50), Color(0.4, 0.25, 0.1), false, 2.0)
	# Text
	var lines := sign_text.split("\\n")
	for i in range(lines.size()):
		draw_string(ThemeDB.fallback_font, Vector2(-45, -35 + i * 18), lines[i], HORIZONTAL_ALIGNMENT_LEFT, 95, 13, Color(0.15, 0.1, 0.05))
""" % [escaped_text]
	var script := GDScript.new()
	script.source_code = script_code
	script.reload()
	node.set_script(script)
	return node

# ============================================================================
# HUD
# ============================================================================

func _build_hud(config: Dictionary) -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	hud_layer.name = "HUD"

	# Top bar background
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.5)
	bar.size = Vector2(SCREEN_W, 50)
	bar.position = Vector2(0, 0)
	hud_layer.add_child(bar)

	# Hearts container
	var hearts_container := HBoxContainer.new()
	hearts_container.position = Vector2(20, 8)
	hearts_container.name = "Hearts"
	hud_layer.add_child(hearts_container)
	_update_hearts(hearts_container)

	# Coins display
	var coins_label := Label.new()
	coins_label.name = "CoinsLabel"
	coins_label.text = "★ " + str(coins)
	coins_label.add_theme_font_size_override("font_size", 22)
	coins_label.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	coins_label.position = Vector2(200, 10)
	coins_label.size = Vector2(150, 30)
	hud_layer.add_child(coins_label)

	# Level name
	var level_label := Label.new()
	level_label.name = "LevelLabel"
	level_label.text = config["name"]
	level_label.add_theme_font_size_override("font_size", 22)
	level_label.add_theme_color_override("font_color", Color.WHITE)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.position = Vector2(SCREEN_W - 220, 10)
	level_label.size = Vector2(200, 30)
	hud_layer.add_child(level_label)

	# Score
	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "Puntos: " + str(score)
	score_label.add_theme_font_size_override("font_size", 20)
	score_label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	score_label.position = Vector2(SCREEN_W/2 - 80, 12)
	score_label.size = Vector2(160, 30)
	hud_layer.add_child(score_label)

	add_child(hud_layer)

func _update_hearts(container: HBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()
	for i in range(3):
		var heart := Label.new()
		heart.text = "♥" if i < lives else "♡"
		heart.add_theme_font_size_override("font_size", 28)
		heart.add_theme_color_override("font_color", Color(1, 0.2, 0.3) if i < lives else Color(0.5, 0.3, 0.3))
		container.add_child(heart)

func _update_hud() -> void:
	if not is_instance_valid(hud_layer):
		return
	# Update coins
	var coins_label = hud_layer.get_node_or_null("CoinsLabel")
	if coins_label:
		coins_label.text = "★ " + str(coins)
	# Update score
	var score_label = hud_layer.get_node_or_null("ScoreLabel")
	if score_label:
		score_label.text = "Puntos: " + str(score)
	# Update hearts
	var hearts = hud_layer.get_node_or_null("Hearts")
	if hearts:
		_update_hearts(hearts)

# ============================================================================
# PHYSICS & GAMEPLAY LOOP
# ============================================================================

func _physics_process(delta: float) -> void:
	if current_state != State.PLAYING:
		return
	if not is_instance_valid(player):
		return
	if is_dying:
		return

	# --- PLAYER MOVEMENT ---
	var input_dir := 0.0
	if Input.is_action_pressed("move_left"):
		input_dir -= 1.0
	if Input.is_action_pressed("move_right"):
		input_dir += 1.0

	player_velocity.x = input_dir * PLAYER_SPEED

	# Gravity
	player_velocity.y += GRAVITY * delta

	# Jump
	if Input.is_action_just_pressed("jump"):
		if player.is_on_floor():
			player_velocity.y = PLAYER_JUMP
			can_double_jump = true
		elif can_double_jump:
			player_velocity.y = PLAYER_JUMP * 0.85
			can_double_jump = false

	if player.is_on_floor():
		can_double_jump = true

	# Apply velocity
	player.velocity = player_velocity
	player.move_and_slide()
	player_velocity = player.velocity

	# Update facing direction for visual
	if input_dir != 0:
		player_facing_right = input_dir > 0
		var visual = player.get_child(1)  # The visual Node2D
		if visual and "facing_right" in visual:
			visual.facing_right = player_facing_right
			visual.queue_redraw()

	# --- ENEMY MOVEMENT & COLLISION ---
	_process_enemies(delta)

	# --- CHECK PLAYER OUT OF BOUNDS ---
	if player.position.y > 800:
		_player_die()

func _process_enemies(delta: float) -> void:
	var enemies_to_remove: Array = []

	for i in range(enemies.size()):
		if not is_instance_valid(enemies[i]):
			enemies_to_remove.append(i)
			continue

		var enemy = enemies[i]
		var dir = enemy_directions[i]

		# Move enemy
		enemy.velocity.x = ENEMY_SPEED * dir
		if not enemy.is_on_floor():
			enemy.velocity.y += GRAVITY * delta
		else:
			enemy.velocity.y = 10.0  # Small downward to maintain floor contact
		enemy.move_and_slide()

		# Bounce at bounds
		if enemy.position.x <= enemy_left_bounds[i]:
			enemy_directions[i] = 1.0
		elif enemy.position.x >= enemy_right_bounds[i]:
			enemy_directions[i] = -1.0

		# Check collision with player
		if is_instance_valid(player):
			var dist := player.position.distance_to(enemy.position)
			if dist < 35:
				# Check if player is above enemy (stomp)
				if player.position.y < enemy.position.y - 15 and player_velocity.y > 0:
					# Stomp kill
					enemy.queue_free()
					enemies_to_remove.append(i)
					player_velocity.y = PLAYER_JUMP * 0.6
					score += 20
					_update_hud()
				else:
					# Player hit
					_player_die()
					return

	# Remove dead enemies (in reverse to preserve indices)
	enemies_to_remove.sort()
	enemies_to_remove.reverse()
	for idx in enemies_to_remove:
		if idx < enemies.size():
			enemies.remove_at(idx)
			enemy_directions.remove_at(idx)
			enemy_left_bounds.remove_at(idx)
			enemy_right_bounds.remove_at(idx)

func _player_die() -> void:
	if is_dying:
		return
	lives -= 1
	if lives <= 0:
		is_dying = true
		_change_state(State.GAME_OVER)
	else:
		# Respawn player
		if is_instance_valid(player):
			player.position = player_spawn
			player_velocity = Vector2.ZERO
		_update_hud()

func _on_kill_zone_entered(body: Node2D) -> void:
	if body == player:
		_player_die()

# ============================================================================
# LEVEL COMPLETE SCREEN
# ============================================================================

func _build_level_complete() -> void:
	var bg := _create_gradient_bg(Color(0.05, 0.15, 0.05), Color(0.1, 0.3, 0.1))
	add_child(bg)

	var title := Label.new()
	title.text = "¡Nivel Completado!"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 150)
	title.size = Vector2(SCREEN_W, 80)
	add_child(title)

	var score_lbl := Label.new()
	score_lbl.text = "Puntos: " + str(score) + "  |  Monedas: " + str(coins)
	score_lbl.add_theme_font_size_override("font_size", 28)
	score_lbl.add_theme_color_override("font_color", Color.WHITE)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_lbl.position = Vector2(0, 280)
	score_lbl.size = Vector2(SCREEN_W, 50)
	add_child(score_lbl)

	# Trophy visual
	var trophy := Node2D.new()
	trophy.position = Vector2(SCREEN_W/2, 420)
	var trophy_script := """extends Node2D
var time := 0.0
func _process(delta):
	time += delta
	queue_redraw()
func _draw():
	# Trophy cup
	var cup_pts := PackedVector2Array([
		Vector2(-25, -20), Vector2(-30, 20), Vector2(-15, 35),
		Vector2(15, 35), Vector2(30, 20), Vector2(25, -20)
	])
	draw_colored_polygon(cup_pts, Color(1, 0.85, 0.1))
	draw_polyline(cup_pts + PackedVector2Array([cup_pts[0]]), Color(0.8, 0.6, 0.0), 2.0)
	# Base
	draw_rect(Rect2(-15, 35, 30, 8), Color(0.7, 0.5, 0.1))
	draw_rect(Rect2(-20, 43, 40, 6), Color(0.6, 0.4, 0.05))
	# Star
	var star_glow := 0.7 + sin(time * 3) * 0.3
	draw_circle(Vector2(0, 5), 10, Color(1, 1, 0.5, star_glow))
"""
	var s := GDScript.new()
	s.source_code = trophy_script
	s.reload()
	trophy.set_script(s)
	add_child(trophy)

	var continue_btn := _create_styled_button("Continuar", Vector2(SCREEN_W/2 - 120, 540), Vector2(240, 55))
	continue_btn.pressed.connect(func(): _change_state(State.LEVEL_SELECT))
	add_child(continue_btn)

# ============================================================================
# GAME OVER SCREEN
# ============================================================================

func _build_game_over() -> void:
	var bg := _create_gradient_bg(Color(0.2, 0.02, 0.02), Color(0.1, 0.0, 0.0))
	add_child(bg)

	var title := Label.new()
	title.text = "Game Over"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 200)
	title.size = Vector2(SCREEN_W, 80)
	add_child(title)

	var msg := Label.new()
	msg.text = "Puntos finales: " + str(score)
	msg.add_theme_font_size_override("font_size", 24)
	msg.add_theme_color_override("font_color", Color(0.8, 0.7, 0.7))
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.position = Vector2(0, 320)
	msg.size = Vector2(SCREEN_W, 40)
	add_child(msg)

	var retry_btn := _create_styled_button("Reintentar", Vector2(SCREEN_W/2 - 120, 420), Vector2(240, 55))
	retry_btn.pressed.connect(func(): _start_level(current_level))
	add_child(retry_btn)

	var menu_btn := _create_styled_button("Menú Principal", Vector2(SCREEN_W/2 - 120, 500), Vector2(240, 55))
	menu_btn.pressed.connect(func(): _change_state(State.MENU))
	add_child(menu_btn)

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

func _create_gradient_bg(top_color: Color, bottom_color: Color) -> Node2D:
	var container := Control.new()
	container.size = Vector2(SCREEN_W, SCREEN_H)
	container.z_index = -10

	# Use a CanvasLayer at the back so it doesn't scroll with camera
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1

	var strips := 20
	for i in range(strips):
		var t := float(i) / float(strips)
		var color := top_color.lerp(bottom_color, t)
		var strip := ColorRect.new()
		strip.color = color
		strip.position = Vector2(0, t * SCREEN_H)
		strip.size = Vector2(SCREEN_W, SCREEN_H / strips + 1)
		bg_layer.add_child(strip)

	# We need a Node2D to hold this
	var node := Node2D.new()
	node.add_child(bg_layer)
	return node

func _create_styled_button(text: String, pos: Vector2, btn_size: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = btn_size

	# Normal style
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.2, 0.35, 0.7)
	normal.set_corner_radius_all(12)
	normal.border_color = Color(0.4, 0.6, 1.0)
	normal.set_border_width_all(2)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)

	# Hover style
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.3, 0.45, 0.85)
	hover.set_corner_radius_all(12)
	hover.border_color = Color(0.5, 0.7, 1.0)
	hover.set_border_width_all(2)
	hover.content_margin_top = 8
	hover.content_margin_bottom = 8
	btn.add_theme_stylebox_override("hover", hover)

	# Pressed style
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.15, 0.25, 0.55)
	pressed.set_corner_radius_all(12)
	pressed.border_color = Color(0.3, 0.5, 0.8)
	pressed.set_border_width_all(2)
	pressed.content_margin_top = 8
	pressed.content_margin_bottom = 8
	btn.add_theme_stylebox_override("pressed", pressed)

	# Focus style (same as hover)
	btn.add_theme_stylebox_override("focus", hover.duplicate())

	# Font
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 0.9))
	btn.add_theme_color_override("font_pressed_color", Color(0.8, 0.8, 1.0))

	return btn
