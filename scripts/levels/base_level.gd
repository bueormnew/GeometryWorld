## Base level script handling initialization, checkpoint management,
## question trigger activation, goal detection, level timer, and completion flow.
## All country levels inherit from this scene and override the TileMap and placements.
extends Node2D

# --- Exported Level Data ---

## Target completion time in seconds for scoring purposes.
@export var par_time: float = 120.0

## Unique identifier for this level (e.g., "colombia").
@export var level_id: String = ""

## Display name for the level (e.g., "Level 1").
@export var level_name: String = ""

## The country this level represents (e.g., "Colombia").
@export var country_name: String = ""

## Total number of coins placed in this level.
@export var total_coins: int = 0

## Total number of keys placed in this level.
@export var total_keys: int = 0

## Total number of enemies placed in this level.
@export var total_enemies: int = 0

## Total number of questions in this level.
@export var total_questions: int = 0

## Resource path to the music track for this level.
@export var music_track_path: String = ""

# --- Constants ---

## Number of lives the player starts each attempt with.
const STARTING_LIVES: int = 3

# --- Private Variables ---

## Maps trigger names to their blocking wall nodes for removal after answering.
var _question_walls: Dictionary = {}

## Tracks the number of enemies defeated in this level run.
var _enemies_defeated: int = 0

## Tracks the number of questions answered correctly this run.
var _correct_answers: int = 0

## Tracks the total questions presented this run.
var _questions_presented: int = 0

## Index for the next question to present from the question pool.
var _next_question_index: int = 0

## Tracks the number of questions answered (for activator-based levels).
var _questions_answered_count: int = 0

## Cached reference to the player node.
var _player: CharacterBody2D = null

## Cached reference to the HUD control node.
var _hud: Control = null

# --- Node References ---

@onready var _checkpoints: Node2D = $Checkpoints
@onready var _question_triggers: Node2D = get_node_or_null("QuestionTriggers")
@onready var _enemies: Node2D = $Enemies
@onready var _goal: Area2D = get_node_or_null("Goal")
@onready var _question_panel: CanvasLayer = $QuestionPanel
@onready var _question_activators: Node2D = get_node_or_null("QuestionActivators")
@onready var _escape_airplane: Area2D = get_node_or_null("EscapeAirplane")


# --- Lifecycle ---

func _ready() -> void:
	_add_pause_menu()
	_player = $Player
	_apply_level_art()
	_add_ground_visual_fill()
	_hud = _find_hud()

	_initialize_level()
	_start_level_intro()
	_connect_player_signals()
	_connect_checkpoint_signals()
	_connect_question_trigger_signals()
	_connect_question_activator_signals()
	_connect_enemy_signals()
	_connect_goal_signal()
	_connect_escape_airplane_signal()
	_setup_sign_visuals()
	_setup_goal_visual()
	_start_music()


# --- Initialization ---

## Sets up the level state: player lives, HUD info, and resets counters.
func _initialize_level() -> void:
	# Set player lives to starting amount.
	if _player and _player.has_method("set_lives"):
		_player.set_lives(STARTING_LIVES)
		_player.reset_collectibles()

	# Configure HUD with level info.
	if _hud:
		_hud.set_level_info(level_name, country_name)
		_hud.reset_time()

	# Reset tracking variables.
	_enemies_defeated = 0
	_correct_answers = 0
	_questions_presented = 0
	_next_question_index = 0
	_questions_answered_count = 0

	# Notify GameManager we are now PLAYING.
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.change_state(game_manager.GameState.PLAYING)


## Starts the level music via AudioManager without crossfade.
func _start_music() -> void:
	if music_track_path.is_empty():
		return

	var audio_manager := _get_audio_manager()
	if audio_manager:
		audio_manager.play_music(music_track_path, false)


## Shows a short loading screen then first-visit controls before gameplay.
func _start_level_intro() -> void:
	var intro := preload("res://scripts/ui/level_intro.gd").new()
	intro.name = "LevelIntro"
	add_child(intro)
	var controls_seen := false
	var save_manager := get_node_or_null("/root/SaveManager")
	if save_manager:
		var save_data: Dictionary = save_manager.get_save_data()
		if save_data.has("levels") and save_data["levels"].has(level_id):
			controls_seen = bool(save_data["levels"][level_id].get("controls_seen", false))
	intro.begin(level_id, level_name, country_name, not controls_seen)


# --- Signal Connections ---

## Connects the player's died signal to the restart handler.
func _connect_player_signals() -> void:
	if _player == null:
		return

	if _player.has_signal("died"):
		_player.died.connect(_on_player_died)


## Connects each checkpoint Area2D's body_entered signal.
func _connect_checkpoint_signals() -> void:
	if _checkpoints == null:
		return

	for checkpoint in _checkpoints.get_children():
		if checkpoint is Area2D:
			checkpoint.body_entered.connect(_on_checkpoint_body_entered.bind(checkpoint))


## Connects each question trigger Area2D's body_entered signal.
## Also makes each trigger span the full vertical height and adds a blocking wall.
func _connect_question_trigger_signals() -> void:
	if _question_triggers == null:
		return

	for trigger in _question_triggers.get_children():
		if trigger is Area2D:
			trigger.body_entered.connect(_on_question_trigger_body_entered.bind(trigger))

			# Make trigger collision span full height so player can't jump over
			var col_shape: CollisionShape2D = trigger.get_node_or_null("CollisionShape2D")
			if col_shape:
				var tall_shape := RectangleShape2D.new()
				tall_shape.size = Vector2(60, 800)
				col_shape.shape = tall_shape

			# Add a blocking wall (StaticBody2D) so player physically cannot pass
			var wall := StaticBody2D.new()
			wall.collision_layer = 4  # platforms layer
			wall.collision_mask = 0
			wall.position = trigger.position
			wall.name = "QuestionWall_" + trigger.name

			var wall_col := CollisionShape2D.new()
			var wall_shape := RectangleShape2D.new()
			wall_shape.size = Vector2(20, 400)
			wall_col.shape = wall_shape
			wall.add_child(wall_col)

			var wall_visual := ColorRect.new()
			wall_visual.offset_left = -10.0
			wall_visual.offset_top = -200.0
			wall_visual.offset_right = 10.0
			wall_visual.offset_bottom = 200.0
			wall_visual.color = Color(0.8, 0.2, 0.2, 0.7)
			wall.add_child(wall_visual)

			add_child(wall)
			_question_walls[trigger.name] = wall


## Connects each QuestionActivator's question_activated signal.
func _connect_question_activator_signals() -> void:
	if _question_activators == null:
		return
	for activator in _question_activators.get_children():
		if activator.has_signal("question_activated"):
			activator.question_activated.connect(_on_question_activator_triggered.bind(activator))


## Connects the EscapeAirplane departure signal.
func _connect_escape_airplane_signal() -> void:
	if _escape_airplane == null:
		return
	_escape_airplane.departure_started.connect(_on_airplane_departed)


## Connects each enemy's defeated signal.
func _connect_enemy_signals() -> void:
	if _enemies == null:
		return

	for enemy in _enemies.get_children():
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_on_enemy_defeated)


## Connects the goal Area2D's body_entered signal.
func _connect_goal_signal() -> void:
	if _goal == null:
		return

	_goal.body_entered.connect(_on_goal_body_entered)


# --- Signal Handlers ---

## Called when the player dies (lives reach 0).
## Restarts the level via GameManager with fresh lives and music.
func _on_player_died() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.restart_current_level()


## Called when a body enters a checkpoint area.
## Sets the player's respawn position to the checkpoint's global position.
func _on_checkpoint_body_entered(body: Node2D, checkpoint: Area2D) -> void:
	if body != _player:
		return

	if _player.has_method("set_checkpoint"):
		_player.set_checkpoint(checkpoint.global_position)
		var audio_manager := _get_audio_manager()
		if audio_manager:
			audio_manager.play_sfx("checkpoint")


## Called when a body enters a question trigger area.
## Presents the next question from the question pool for this level.
func _on_question_trigger_body_entered(body: Node2D, trigger: Area2D) -> void:
	if body != _player:
		return

	# Disable the trigger so it doesn't fire again.
	_disable_trigger(trigger)

	# Store the trigger name so we can remove the wall when answered.
	var trigger_name: String = trigger.name

	# Get the next question from QuestionManager.
	var question_manager := _get_question_manager()
	if question_manager == null:
		push_warning("BaseLevel: QuestionManager not available.")
		_remove_question_wall(trigger_name)
		return

	var question: QuestionResource = question_manager.get_question_at_index(level_id, _next_question_index)
	if question == null:
		push_warning("BaseLevel: No question at index %d for level '%s'." % [_next_question_index, level_id])
		_remove_question_wall(trigger_name)
		return

	_next_question_index += 1
	_questions_presented += 1

	# Show the question panel.
	if _question_panel:
		# Connect answer_submitted signal for this question (one-shot).
		if not _question_panel.answer_submitted.is_connected(_on_question_answered):
			_question_panel.answer_submitted.connect(_on_question_answered)
		_question_panel.show_question(question)
		# Store trigger name for wall removal on answer
		set_meta("_last_trigger_name", trigger_name)
	else:
		_remove_question_wall(trigger_name)


## Called when the player answers a question.
## Tracks correctness for scoring and removes the blocking wall.
func _on_question_answered(correct: bool) -> void:
	if correct:
		_correct_answers += 1
		var stats_mgr := _get_stats_manager()
		if stats_mgr:
			stats_mgr.increment_stat("questions_correct")
	else:
		var stats_mgr := _get_stats_manager()
		if stats_mgr:
			stats_mgr.increment_stat("questions_incorrect")

	# Remove the blocking wall regardless of correct/incorrect answer
	if has_meta("_last_trigger_name"):
		var trigger_name: String = get_meta("_last_trigger_name")
		_remove_question_wall(trigger_name)
		remove_meta("_last_trigger_name")


## Called when an enemy is defeated.
## Increments the defeated counter for scoring and global stats.
func _on_enemy_defeated(_enemy: Node2D) -> void:
	_enemies_defeated += 1
	var stats_mgr := _get_stats_manager()
	if stats_mgr:
		stats_mgr.increment_stat("total_enemies_defeated")


## Called when a body enters the goal area.
## Triggers level completion flow.
func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player:
		return

	_complete_level()


## Called when a QuestionActivator is interacted with by the player.
func _on_question_activator_triggered(question_index: int, activator: Node) -> void:
	var question_manager := _get_question_manager()
	if question_manager == null:
		push_warning("BaseLevel: QuestionManager not available.")
		return
	var question: QuestionResource = question_manager.get_question_at_index(level_id, question_index)
	if question == null:
		push_warning("BaseLevel: No question at index %d for level '%s'." % [question_index, level_id])
		return
	_questions_presented += 1
	if _question_panel:
		set_meta("_current_activator", activator)
		if not _question_panel.answer_submitted.is_connected(_on_activator_question_answered):
			_question_panel.answer_submitted.connect(_on_activator_question_answered)
		_question_panel.show_question(question)


## Called when a question triggered by a QuestionActivator is answered.
func _on_activator_question_answered(correct: bool) -> void:
	if correct:
		_correct_answers += 1
		var stats_mgr := _get_stats_manager()
		if stats_mgr:
			stats_mgr.increment_stat("questions_correct")
	else:
		var stats_mgr := _get_stats_manager()
		if stats_mgr:
			stats_mgr.increment_stat("questions_incorrect")
	_questions_answered_count += 1
	if has_meta("_current_activator"):
		var activator = get_meta("_current_activator")
		if is_instance_valid(activator) and activator.has_method("mark_solved"):
			activator.mark_solved(correct)
		remove_meta("_current_activator")
	# Check if all questions answered -> unlock airplane
	if _questions_answered_count >= total_questions and _escape_airplane:
		_escape_airplane.unlock_airplane()


## Called when the EscapeAirplane departure animation starts.
func _on_airplane_departed() -> void:
	await get_tree().create_timer(2.5).timeout
	_complete_level()


# --- Level Completion ---

## Collects performance data, calculates score, and transitions to end-of-level summary.
func _complete_level() -> void:
	var audio_manager := _get_audio_manager()
	if audio_manager:
		audio_manager.play_sfx("level_complete")
	# Get elapsed time from HUD.
	var completion_time: float = 0.0
	if _hud:
		completion_time = _hud.get_elapsed_time()

	# Collect player data.
	var coins_collected: int = 0
	var remaining_lives: int = 0
	var collectibles_found: int = 0
	var collectibles_total: int = 0
	if _player:
		coins_collected = _player.get_coin_count()
		remaining_lives = _player.get_lives()
		collectibles_found = _player.get_keys_collected().size()
		if _player.is_special_found():
			collectibles_found += 1
		collectibles_total = total_keys + 1  # keys + special object

	# Calculate score using Scoring utility.
	var scoring := Scoring.new()
	var score: int = scoring.calculate_total_score(
		coins_collected, total_coins,
		_enemies_defeated, total_enemies,
		_correct_answers, total_questions,
		completion_time, par_time
	)
	var stars: int = scoring.calculate_star_rating(score)

	# Build score data dictionary.
	var score_data: Dictionary = {
		"level_id": level_id,
		"best_score": score,
		"star_rating": stars,
		"coins_collected": coins_collected,
		"coins_total": total_coins,
		"enemies_defeated": _enemies_defeated,
		"enemies_total": total_enemies,
		"remaining_lives": remaining_lives,
		"collectibles_found": collectibles_found,
		"collectibles_total": collectibles_total,
		"correct_answers": _correct_answers,
		"incorrect_answers": _questions_presented - _correct_answers,
		"total_questions": total_questions,
		"completion_time": completion_time,
		"par_time": par_time,
	}

	# Notify LevelManager of completion.
	var level_manager := _get_level_manager()
	if level_manager:
		level_manager.complete_level(score_data)

	# Actualizar estadísticas globales al completar el nivel.
	var stats_mgr := _get_stats_manager()
	if stats_mgr:
		stats_mgr.increment_stat("levels_completed")
		stats_mgr.increment_stat("total_stars", stars)
		stats_mgr.increment_stat("total_play_time", int(completion_time))
	# Persistir estadísticas en el save.
	_persist_stats_to_save(stats_mgr)

	# Store completion data in GameManager so the summary screen can read it.
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.level_completion_data = score_data
		game_manager.change_state(game_manager.GameState.SUMMARY)
		game_manager.transition_to_scene("res://scenes/menus/end_level_summary.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menus/end_level_summary.tscn")


# --- Utility Functions ---

## Disables a question trigger Area2D so it cannot fire again.
func _disable_trigger(trigger: Area2D) -> void:
	trigger.set_deferred("monitoring", false)
	trigger.set_deferred("monitorable", false)


## Removes the blocking wall associated with a question trigger.
func _remove_question_wall(trigger_name: String) -> void:
	if _question_walls.has(trigger_name):
		var wall: Node = _question_walls[trigger_name]
		if is_instance_valid(wall):
			wall.queue_free()
		_question_walls.erase(trigger_name)


## Adds visible post+board visuals to each educational sign Area2D (skipped if Sprite2D exists).
func _setup_sign_visuals() -> void:
	# Signs with their own Sprite2D are already authored in the scene.
	# This keeps older levels compatible without replacing their art at runtime.
	pass


## Adds a goal visual if the Goal node doesn't already have one (skipped if disabled).
func _setup_goal_visual() -> void:
	pass


## Applies the supplied country artwork to legacy level layouts. The original
## collision geometry stays untouched, while the old solid-color placeholders
## are replaced with tiled platform art and an appropriate full-screen vista.
func _apply_level_art() -> void:
	# Active campaign levels inherit the fully authored Egypt template. It already
	# provides real background art and tiled terrain, so keep it intact.
	if has_node("BackgroundCanvas"):
		return
	var background_paths := {
		"rome":   "res://assets/sprites/backgrounds/levels/bg_rome_real.jpg",
		"mexico": "res://assets/sprites/backgrounds/levels/bg_mexico_real.jpg",
		"china":  "res://assets/sprites/backgrounds/levels/bg_china_real.jpg",
		"sydney": "res://assets/sprites/backgrounds/levels/bg_sydney_real.jpg",
	}
	var platform_paths := {
		"egypt":  "res://assets/tilesets/sand_tile_40.png",
		"rome":   "res://assets/tilesets/sand_tile_40.png",
		"mexico": "res://assets/tilesets/sand_tile_40.png",
		"china":  "res://assets/tilesets/sand_tile_40.png",
		"sydney": "res://assets/tilesets/sand_tile_40.png",
	}
	var legacy_background := get_node_or_null("Background") as CanvasItem
	if legacy_background:
		legacy_background.hide()
	if background_paths.has(level_id) and not has_node("BackgroundCanvas"):
		var canvas := CanvasLayer.new()
		canvas.name = "BackgroundCanvas"
		canvas.layer = -100
		var image := TextureRect.new()
		image.texture = load(background_paths[level_id])
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(image)
		add_child(canvas)

	if not platform_paths.has(level_id):
		return
	var platform_texture: Texture2D = load(platform_paths[level_id])
	for child in get_children():
		if not child is StaticBody2D or child.name == "KillZone":
			continue
		var collision := child.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collision == null or not collision.shape is RectangleShape2D:
			continue
		var old_visual := child.get_node_or_null("Visual") as CanvasItem
		if old_visual:
			old_visual.hide()
		var floor_visual := child.get_node_or_null("FloorVisual") as CanvasItem
		if floor_visual:
			floor_visual.hide()
		if child.has_node("VisualTexture"):
			continue
		var size := (collision.shape as RectangleShape2D).size
		var visual := TextureRect.new()
		visual.name = "VisualTexture"
		visual.texture = platform_texture
		visual.offset_left = -size.x / 2.0
		visual.offset_top = -size.y / 2.0
		visual.offset_right = size.x / 2.0
		visual.offset_bottom = size.y / 2.0
		visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		visual.stretch_mode = TextureRect.STRETCH_TILE
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.z_index = -1
		child.add_child(visual)


## Extends the visible tilework below each ground section without adding any
## physics. It removes the empty void below the playable floor while collisions
## remain only on the top 40 px floor body.
func _add_ground_visual_fill() -> void:
	for child in get_children():
		if not child is StaticBody2D:
			continue
		if child.name != "SolidFloor" and child.name.find("Ground") == -1:
			continue
		if child.has_node("LowerVisualFill"):
			continue
		var surface := child.get_node_or_null("TileVisual") as TextureRect
		if surface == null or surface.texture == null:
			continue
		var fill := TextureRect.new()
		fill.name = "LowerVisualFill"
		fill.texture = surface.texture
		fill.offset_left = surface.offset_left
		fill.offset_top = 20.0
		fill.offset_right = surface.offset_right
		fill.offset_bottom = 500.0
		fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fill.stretch_mode = TextureRect.STRETCH_TILE
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.z_index = -1
		child.add_child(fill)


## Replaces the former placeholder courses with authored layouts. Every raised
## platform is 40 px tall at Y=440 or higher: its underside is at most Y=460,
## leaving 120 px over the ground (Y=580), enough for the 92 px player collider.
func _rebuild_campaign_layout() -> void:
	if not level_id in ["rome", "mexico", "china"]:
		return
	var layouts := {
		"rome": {
			"platforms": [[520, 440, 240], [930, 350, 180], [1380, 440, 320], [2050, 300, 180], [2700, 440, 300], [3200, 300, 200], [3900, 440, 240], [4550, 350, 180], [5350, 300, 220]],
			"enemies": [800, 1750, 2450, 3650, 5000], "coins": 16, "keys": 2, "time": 170.0
		},
		"mexico": {
			"platforms": [[500, 440, 260], [900, 350, 180], [1320, 440, 280], [1850, 300, 180], [2450, 440, 320], [3000, 350, 200], [3650, 300, 180], [4300, 440, 320], [5050, 350, 220]],
			"enemies": [760, 1600, 2250, 3400, 4750], "coins": 17, "keys": 2, "time": 180.0
		},
		"china": {
			"platforms": [[480, 440, 240], [840, 350, 160], [1230, 260, 160], [1750, 440, 300], [2350, 350, 220], [2900, 260, 180], [3550, 440, 320], [4250, 350, 220], [4900, 260, 180], [5500, 350, 220]],
			"enemies": [700, 1500, 2150, 3350, 4050, 5800], "coins": 18, "keys": 2, "time": 195.0
		}
	}
	var data: Dictionary = layouts[level_id]
	par_time = data["time"]
	total_coins = data["coins"]
	total_keys = data["keys"]
	total_enemies = (data["enemies"] as Array).size()
	total_questions = 2

	# Remove the old short floor and cramped placeholder platforms.
	for child in get_children():
		if child is StaticBody2D or child.name == "KillZone":
			child.free()
	_spawn_platform(3200, 600, 6800, 40, "Ground")
	for spec in data["platforms"]:
		_spawn_platform(spec[0], spec[1], spec[2], 40, "Platform")

	_player.position = Vector2(150, 580)
	_player.min_world_x = 80
	_player.max_world_x = 6450
	for container_name in ["Enemies", "Collectibles", "Checkpoints", "QuestionTriggers"]:
		var container := get_node_or_null(container_name)
		if container:
			for child in container.get_children():
				child.free()
	_spawn_checkpoint(2450)
	_spawn_checkpoint(4650)
	_spawn_question_trigger(2000, "QuestionTrigger1")
	_spawn_question_trigger(4450, "QuestionTrigger2")
	_spawn_goal(6300)
	_spawn_kill_zone()
	_spawn_level_collectibles(data["platforms"], data["coins"], data["keys"])
	_spawn_level_enemies(data["enemies"])

func _spawn_platform(x: float, y: float, width: float, height: float, node_name: String) -> void:
	var platform := StaticBody2D.new()
	platform.name = node_name
	platform.position = Vector2(x, y)
	platform.collision_layer = 4
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	platform.add_child(collision)
	add_child(platform)

func _spawn_checkpoint(x: float) -> void:
	var checkpoint := Area2D.new()
	checkpoint.name = "Checkpoint"
	checkpoint.position = Vector2(x, 540)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 55
	collision.shape = shape
	checkpoint.add_child(collision)
	_checkpoints.add_child(checkpoint)

func _spawn_question_trigger(x: float, node_name: String) -> void:
	var trigger := Area2D.new()
	trigger.name = node_name
	trigger.position = Vector2(x, 500)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 40
	collision.shape = shape
	trigger.add_child(collision)
	_question_triggers.add_child(trigger)

func _spawn_goal(x: float) -> void:
	_goal.position = Vector2(x, 540)
	var collision := _goal.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null:
		collision = CollisionShape2D.new()
		_goal.add_child(collision)
	var shape := CircleShape2D.new()
	shape.radius = 60
	collision.shape = shape

func _spawn_kill_zone() -> void:
	var kill_zone := Area2D.new()
	kill_zone.name = "KillZone"
	kill_zone.position = Vector2(3200, 900)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(7000, 80)
	collision.shape = shape
	kill_zone.add_child(collision)
	kill_zone.set_script(load("res://scripts/levels/kill_zone.gd"))
	add_child(kill_zone)

func _spawn_level_collectibles(platforms: Array, coin_count: int, key_count: int) -> void:
	var coin_scene := preload("res://scenes/collectibles/coin.tscn")
	var key_scene := preload("res://scenes/collectibles/key.tscn")
	var special_scene := preload("res://scenes/collectibles/special_object.tscn")
	var positions: Array[Vector2] = [Vector2(320, 540), Vector2(450, 540), Vector2(650, 370), Vector2(850, 370), Vector2(1100, 280), Vector2(1550, 370), Vector2(1850, 540), Vector2(2300, 540), Vector2(2700, 370), Vector2(3200, 230), Vector2(3700, 540), Vector2(4100, 370), Vector2(4650, 280), Vector2(5200, 370), Vector2(5700, 540), Vector2(6100, 540), Vector2(5900, 350), Vector2(6000, 230)]
	for index in range(coin_count):
		var coin := coin_scene.instantiate()
		coin.name = "Coin%d" % (index + 1)
		coin.position = positions[index]
		$Collectibles.add_child(coin)
	for index in range(key_count):
		var key := key_scene.instantiate()
		key.name = "Key%d" % (index + 1)
		key.position = positions[5 + index * 8]
		$Collectibles.add_child(key)
	var special := special_scene.instantiate()
	special.name = "SpecialObject"
	special.position = Vector2(6000, 230)
	$Collectibles.add_child(special)

func _spawn_level_enemies(enemy_positions: Array) -> void:
	var scene_path := "res://scenes/enemies/enemy_france.tscn" if level_id in ["rome", "mexico"] else "res://scenes/enemies/enemy_japan.tscn"
	var enemy_scene: PackedScene = load(scene_path)
	for index in range(enemy_positions.size()):
		var enemy := enemy_scene.instantiate()
		enemy.name = "Enemy%d" % (index + 1)
		enemy.position = Vector2(enemy_positions[index], 560)
		enemy.patrol_point_a = Vector2(-130, 0)
		enemy.patrol_point_b = Vector2(130, 0)
		$Enemies.add_child(enemy)


## Adds the ESC pause interface to every gameplay scene. Keeping it here avoids
## duplicating a UI node in every level and guarantees consistent behavior.
func _add_pause_menu() -> void:
	if has_node("PauseMenu"):
		return
	var pause_menu := preload("res://scripts/ui/pause_menu.gd").new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)


## Finds the HUD control node within the HUD CanvasLayer.
func _find_hud() -> Control:
	var hud_layer: CanvasLayer = $HUD
	if hud_layer == null:
		return null
	# HUD script is attached to the Control child named "HUD" inside the CanvasLayer.
	if hud_layer.has_node("HUD"):
		return hud_layer.get_node("HUD")
	return null


## Gets the GameManager autoload safely.
func _get_game_manager() -> Node:
	if has_node("/root/GameManager"):
		return get_node("/root/GameManager")
	return null


## Gets the AudioManager autoload safely.
func _get_audio_manager() -> Node:
	if has_node("/root/AudioManager"):
		return get_node("/root/AudioManager")
	return null


## Gets the QuestionManager autoload safely.
func _get_question_manager() -> Node:
	if has_node("/root/QuestionManager"):
		return get_node("/root/QuestionManager")
	return null


## Gets the LevelManager autoload safely.
func _get_level_manager() -> Node:
	if has_node("/root/LevelManager"):
		return get_node("/root/LevelManager")
	return null


## Gets the StatsManager autoload safely.
func _get_stats_manager() -> Node:
	if has_node("/root/StatsManager"):
		return get_node("/root/StatsManager")
	return null


## Persiste el estado actual de StatsManager al archivo de save.
func _persist_stats_to_save(stats_mgr: Node) -> void:
	if stats_mgr == null:
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr == null:
		return
	if stats_mgr.has_method("get_all_stats"):
		var all_stats: Dictionary = stats_mgr.get_all_stats()
		save_mgr.update_save_data("statistics", all_stats)
		save_mgr.save_game()
