## Snake Enemy: Stationary on ground, jumps up to attack if player comes close.
## Kills the player on ANY contact (lateral or during jump) UNLESS stomped from above.
extends "res://scripts/enemies/base_enemy.gd"

@export var jump_attack_force: float = -350.0
var _cooldown_timer: float = 0.0
var _is_jumping: bool = false

func _ready() -> void:
	patrol_speed = 0.0
	chase_speed = 0.0
	super._ready()
	# Override: snake stays idle, doesn't patrol
	_change_state(EnemyState.IDLE)

func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	_apply_gravity(delta)

	# If player reference is dead or invalid, clear it
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("get_current_state") and _player_ref.get_current_state() == 5:
			_player_ref = null

	if _current_state == EnemyState.DEATH:
		_state_death(delta)
	else:
		_state_idle()

	# Update animation manually
	if _current_state != EnemyState.DEATH:
		if _is_jumping and _animated_sprite:
			if _animated_sprite.animation != "jump":
				_animated_sprite.play("jump")
		elif _animated_sprite:
			if _animated_sprite.animation != "idle":
				_animated_sprite.play("idle")

	move_and_slide()
	_check_lateral_collision()

func _state_idle() -> void:
	# When landing after jump
	if is_on_floor() and _is_jumping:
		_is_jumping = false
		velocity.x = 0.0

	# If not jumping, stay still
	if not _is_jumping:
		velocity.x = 0.0

	# Check for player to attack
	if _player_ref != null and is_instance_valid(_player_ref) and _cooldown_timer <= 0.0:
		if _player_ref.has_method("get_current_state") and _player_ref.get_current_state() == 5:
			_player_ref = null
			return
		var dist_x: float = abs(global_position.x - _player_ref.global_position.x)
		var dist_y: float = abs(global_position.y - _player_ref.global_position.y)
		if dist_x < 140.0 and dist_y < 160.0 and is_on_floor():
			_perform_jump_attack()

func _perform_jump_attack() -> void:
	_is_jumping = true
	_cooldown_timer = 2.0
	velocity.y = jump_attack_force
	var dir: float = sign(_player_ref.global_position.x - global_position.x)
	velocity.x = dir * 80.0
	_update_facing(dir)
	if _animated_sprite:
		_animated_sprite.play("jump")