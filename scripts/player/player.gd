## Player character controller with enum-based state machine.
## Handles movement, jumping, double jumping, and state transitions.
extends CharacterBody2D

# --- Constants ---
const WALK_SPEED: float = 200.0
const RUN_SPEED: float = 350.0
const JUMP_VELOCITY: float = -480.0
const DOUBLE_JUMP_VELOCITY: float = -400.0
const GRAVITY: float = 980.0
const MAX_FALL_SPEED: float = 600.0
const INVULNERABILITY_DURATION: float = 2.0
const BLINK_RATE: float = 4.0
const STOMP_BOUNCE: float = -300.0

## Optional world limits. A negative value leaves that side unrestricted.
## Keeping these in the controller avoids visible end-of-level walls.
@export var min_world_x: float = -1.0
@export var max_world_x: float = -1.0

# --- Enums ---
enum PlayerState { IDLE, WALK, RUN, JUMP, FALL, DEATH }

# --- Character Frames ---
const BOY_FRAMES = preload("res://resources/player_boy_frames.tres")
const GIRL_FRAMES = preload("res://resources/player_girl_frames.tres")

# --- Signals ---
signal life_lost(remaining_lives: int)
signal life_count_changed(new_count: int)
signal died
signal coin_collected(total: int)
signal key_collected(key_id: String)
signal special_collected

# --- Private Variables ---
var _current_state: PlayerState = PlayerState.IDLE
var _previous_state: PlayerState = PlayerState.IDLE
var _lives: int = 3
var _has_double_jump: bool = true
var _is_invulnerable: bool = false
var _invulnerability_timer: float = 0.0
var _checkpoint_position: Vector2 = Vector2.ZERO
var _start_position: Vector2 = Vector2.ZERO
var _coin_count: int = 0
var _keys_collected: Array[String] = []
var _special_found: bool = false

# --- Node References ---
@onready var _visual: AnimatedSprite2D = get_node_or_null("PlayerVisual") as AnimatedSprite2D
@onready var _collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D


func _ready() -> void:
	add_to_group("player")
	_start_position = global_position
	_checkpoint_position = _start_position
	if _visual == null:
		_visual = get_node_or_null("PlayerVisual") as AnimatedSprite2D
	_apply_character_skin()
	var settings_mgr := _get_settings_manager()
	if settings_mgr and settings_mgr.has_signal("settings_changed"):
		settings_mgr.settings_changed.connect(_on_settings_changed)
	# Always begin in the calm state; sprinting only starts with movement plus its input.
	_current_state = PlayerState.IDLE
	velocity = Vector2.ZERO
	_update_animation()


func _physics_process(delta: float) -> void:
	if _current_state == PlayerState.DEATH:
		return

	_apply_gravity(delta)
	_handle_invulnerability(delta)
	_process_state_machine()
	move_and_slide()
	_enforce_world_bounds()


# --- Public Functions ---

func take_damage() -> void:
	if _is_invulnerable:
		return
	if _current_state == PlayerState.DEATH:
		return

	_lives -= 1
	_play_collect_sfx("damage")
	life_lost.emit(_lives)
	life_count_changed.emit(_lives)

	if _lives <= 0:
		_change_state(PlayerState.DEATH)
		died.emit()
	else:
		_start_invulnerability()
		respawn(_get_respawn_position())


func respawn(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_has_double_jump = true
	_change_state(PlayerState.IDLE)


func set_checkpoint(checkpoint_position: Vector2) -> void:
	_checkpoint_position = checkpoint_position


func get_lives() -> int:
	return _lives


func set_lives(count: int) -> void:
	_lives = count
	life_count_changed.emit(_lives)


func get_current_state() -> PlayerState:
	return _current_state


func apply_stomp_bounce() -> void:
	velocity.y = STOMP_BOUNCE
	_has_double_jump = true
	_change_state(PlayerState.JUMP)


func collect_coin() -> void:
	_coin_count += 1
	coin_collected.emit(_coin_count)
	_notify_stats("total_coins")
	_play_collect_sfx("collect_coin")


func collect_key(key_id: String) -> void:
	if key_id in _keys_collected:
		return
	_keys_collected.append(key_id)
	key_collected.emit(key_id)
	_notify_stats("total_keys")
	_play_collect_sfx("collect_key")


func collect_special() -> void:
	if _special_found:
		return
	_special_found = true
	special_collected.emit()
	_notify_stats("total_specials")
	_play_collect_sfx("collect_special")


func get_coin_count() -> int:
	return _coin_count


func get_keys_collected() -> Array[String]:
	return _keys_collected


func is_special_found() -> bool:
	return _special_found


func reset_collectibles() -> void:
	_coin_count = 0
	_keys_collected.clear()
	_special_found = false


# --- Private Functions ---

func _apply_character_skin(gender: String = "") -> void:
	if _visual == null:
		_visual = get_node_or_null("PlayerVisual") as AnimatedSprite2D
	if _visual == null:
		return
	if gender.is_empty():
		var settings_mgr := _get_settings_manager()
		if settings_mgr:
			var val = settings_mgr.get_setting("character_gender")
			gender = str(val) if val != null else "boy"
		else:
			gender = "boy"
	if gender != "boy" and gender != "girl":
		gender = "boy"

	var target_frames: SpriteFrames = BOY_FRAMES if gender == "boy" else GIRL_FRAMES
	_visual.sprite_frames = target_frames

	var current_anim: StringName = _visual.animation
	if current_anim != &"" and current_anim != &"default" and target_frames.has_animation(current_anim):
		_visual.play(current_anim)
	elif target_frames.has_animation(&"idle"):
		_visual.play(&"idle")


func _on_settings_changed(setting_key: String, value: Variant) -> void:
	if setting_key == "character_gender":
		_apply_character_skin(str(value))


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)


func _handle_invulnerability(delta: float) -> void:
	if not _is_invulnerable:
		return

	_invulnerability_timer -= delta
	var blink_cycle: float = 1.0 / BLINK_RATE
	if _visual == null:
		_visual = get_node_or_null("PlayerVisual") as AnimatedSprite2D
	if _visual:
		_visual.visible = fmod(_invulnerability_timer, blink_cycle) > (blink_cycle / 2.0)

	if _invulnerability_timer <= 0.0:
		_is_invulnerable = false
		if _visual:
			_visual.visible = true


func _process_state_machine() -> void:
	var direction: float = _get_input_direction()
	# Holding the sprint key while standing still must never select the run animation.
	var is_running: bool = direction != 0.0 and Input.is_action_pressed("run")
	var jump_just_pressed: bool = Input.is_action_just_pressed("jump")
	var on_floor: bool = is_on_floor()

	if on_floor and not _was_on_floor():
		_has_double_jump = true

	match _current_state:
		PlayerState.IDLE:
			_state_idle(direction, is_running, jump_just_pressed, on_floor)
		PlayerState.WALK:
			_state_walk(direction, is_running, jump_just_pressed, on_floor)
		PlayerState.RUN:
			_state_run(direction, is_running, jump_just_pressed, on_floor)
		PlayerState.JUMP:
			_state_jump(direction, is_running, jump_just_pressed, on_floor)
		PlayerState.FALL:
			_state_fall(direction, is_running, jump_just_pressed, on_floor)


func _state_idle(direction: float, is_running: bool, jump_pressed: bool, on_floor: bool) -> void:
	velocity.x = 0.0
	if not on_floor:
		_change_state(PlayerState.FALL)
		return
	if jump_pressed:
		_perform_jump()
		return
	if direction != 0.0:
		if is_running:
			_change_state(PlayerState.RUN)
		else:
			_change_state(PlayerState.WALK)


func _state_walk(direction: float, is_running: bool, jump_pressed: bool, on_floor: bool) -> void:
	velocity.x = direction * WALK_SPEED
	_update_facing(direction)
	if not on_floor:
		_change_state(PlayerState.FALL)
		return
	if jump_pressed:
		_perform_jump()
		return
	if direction == 0.0:
		_change_state(PlayerState.IDLE)
		return
	if is_running:
		_change_state(PlayerState.RUN)


func _state_run(direction: float, is_running: bool, jump_pressed: bool, on_floor: bool) -> void:
	velocity.x = direction * RUN_SPEED
	_update_facing(direction)
	if not on_floor:
		_change_state(PlayerState.FALL)
		return
	if jump_pressed:
		_perform_jump()
		return
	if direction == 0.0:
		_change_state(PlayerState.IDLE)
		return
	if not is_running:
		_change_state(PlayerState.WALK)


func _state_jump(direction: float, is_running: bool, jump_pressed: bool, _on_floor: bool) -> void:
	var speed: float = RUN_SPEED if is_running else WALK_SPEED
	velocity.x = direction * speed
	_update_facing(direction)
	if jump_pressed and _has_double_jump:
		_perform_double_jump()
		return
	if velocity.y > 0.0:
		_change_state(PlayerState.FALL)


func _state_fall(direction: float, is_running: bool, jump_pressed: bool, on_floor: bool) -> void:
	var speed: float = RUN_SPEED if is_running else WALK_SPEED
	velocity.x = direction * speed
	_update_facing(direction)
	if jump_pressed and _has_double_jump:
		_perform_double_jump()
		return
	if on_floor:
		if direction != 0.0:
			if is_running:
				_change_state(PlayerState.RUN)
			else:
				_change_state(PlayerState.WALK)
		else:
			_change_state(PlayerState.IDLE)


func _perform_jump() -> void:
	velocity.y = JUMP_VELOCITY
	_play_collect_sfx("jump")
	_change_state(PlayerState.JUMP)


func _perform_double_jump() -> void:
	velocity.y = DOUBLE_JUMP_VELOCITY
	_has_double_jump = false
	_play_collect_sfx("jump")
	_change_state(PlayerState.JUMP)


func _change_state(new_state: PlayerState) -> void:
	_previous_state = _current_state
	_current_state = new_state
	_update_animation()


func _update_animation() -> void:
	if _visual == null:
		_visual = get_node_or_null("PlayerVisual") as AnimatedSprite2D
	if _visual == null:
		return
	var target_anim: String = ""
	match _current_state:
		PlayerState.IDLE:
			target_anim = "idle"
		PlayerState.WALK:
			target_anim = "walk"
		PlayerState.RUN:
			target_anim = "run"
		PlayerState.JUMP:
			target_anim = "jump"
		PlayerState.FALL:
			target_anim = "fall"

	if target_anim != "":
		# Ensure animation can play in Godot 4 if frames collection was created empty by tests
		if _visual.sprite_frames and _visual.sprite_frames.has_animation(target_anim):
			if _visual.sprite_frames.get_frame_count(target_anim) == 0:
				_visual.sprite_frames.add_frame(target_anim, PlaceholderTexture2D.new())
		if _visual.animation != target_anim:
			_visual.play(target_anim)


func _update_facing(direction: float) -> void:
	if _visual == null:
		_visual = get_node_or_null("PlayerVisual") as AnimatedSprite2D
	if _visual == null:
		return
	if direction < 0.0:
		_visual.flip_h = true
	elif direction > 0.0:
		_visual.flip_h = false


func _enforce_world_bounds() -> void:
	if min_world_x >= 0.0 and global_position.x < min_world_x:
		global_position.x = min_world_x
		velocity.x = maxf(velocity.x, 0.0)
	elif max_world_x >= 0.0 and global_position.x > max_world_x:
		global_position.x = max_world_x
		velocity.x = minf(velocity.x, 0.0)


func _get_input_direction() -> float:
	return Input.get_axis("move_left", "move_right")


func _get_respawn_position() -> Vector2:
	if _checkpoint_position != Vector2.ZERO:
		return _checkpoint_position
	return _start_position


func _start_invulnerability() -> void:
	_is_invulnerable = true
	_invulnerability_timer = INVULNERABILITY_DURATION


func _was_on_floor() -> bool:
	return _previous_state == PlayerState.IDLE or _previous_state == PlayerState.WALK or _previous_state == PlayerState.RUN


func _notify_stats(stat_name: String) -> void:
	var stats_manager := _get_stats_manager()
	if stats_manager:
		stats_manager.increment_stat(stat_name)


func _play_collect_sfx(sfx_name: String) -> void:
	var audio_manager := _get_audio_manager()
	if audio_manager:
		audio_manager.play_sfx(sfx_name)


func _get_settings_manager() -> Node:
	if is_inside_tree() and has_node("/root/SettingsManager"):
		return get_node("/root/SettingsManager")
	return null


func _get_stats_manager() -> Node:
	if is_inside_tree() and has_node("/root/StatsManager"):
		return get_node("/root/StatsManager")
	return null


func _get_audio_manager() -> Node:
	if is_inside_tree() and has_node("/root/AudioManager"):
		return get_node("/root/AudioManager")
	return null
