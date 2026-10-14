## Base enemy controller with enum-based state machine.
## Handles patrol, chase, stomp detection, and defeat behavior.
extends CharacterBody2D

# --- Constants ---
const DEATH_ANIM_DURATION: float = 0.5
const GRAVITY: float = 980.0
const MAX_FALL_SPEED: float = 600.0

# --- Exported Behavior Parameters (override per variant) ---
@export var patrol_speed: float = 80.0
@export var chase_speed: float = 150.0
@export var detection_range: float = 200.0
@export var lose_range: float = 300.0

# --- Enums ---
enum EnemyState { IDLE, PATROL, CHASE, DEATH }

# --- Signals ---
signal defeated(enemy: Node2D)

# --- Exported Variables ---
@export var patrol_point_a: Vector2 = Vector2.ZERO
@export var patrol_point_b: Vector2 = Vector2.ZERO

# --- Private Variables ---
var _current_state: EnemyState = EnemyState.IDLE
var _patrol_target: Vector2 = Vector2.ZERO
var _player_ref: CharacterBody2D = null
var _death_timer: float = 0.0

# --- Node References ---
@onready var _animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _detection_area: Area2D = $DetectionArea
@onready var _stomp_area: Area2D = $StompArea


var _target_is_b: bool = true

func _ready() -> void:
	# Resolve patrol points to absolute global positions
	if patrol_point_a == Vector2.ZERO and patrol_point_b == Vector2.ZERO:
		patrol_point_a = global_position + Vector2(-150, 0)
		patrol_point_b = global_position + Vector2(150, 0)
	elif abs(patrol_point_a.x) < 500.0:
		patrol_point_a = global_position + patrol_point_a
		patrol_point_b = global_position + patrol_point_b

	_patrol_target = patrol_point_b
	_target_is_b = true
	_change_state(EnemyState.PATROL)

	# Connect detection area signals
	_detection_area.body_entered.connect(_on_detection_area_body_entered)
	_detection_area.body_exited.connect(_on_detection_area_body_exited)
	_stomp_area.body_entered.connect(_on_stomp_area_body_entered)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	# If player reference is dead or invalid, clear it
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.get("get_current_state") != null:
			if _player_ref.get_current_state() == 5: # DEATH state
				_player_ref = null

	match _current_state:
		EnemyState.IDLE:
			_state_idle()
		EnemyState.PATROL:
			_state_patrol(delta)
		EnemyState.CHASE:
			_state_chase(delta)
		EnemyState.DEATH:
			_state_death(delta)

	if _current_state != EnemyState.DEATH:
		_update_animation()

	move_and_slide()

	# Signals can be missed when a fast falling player crosses the small stomp area
	# between physics frames. Check the area every frame as well.
	_check_stomp_overlaps()

	# Check for lateral collision with player after movement
	_check_lateral_collision()


# --- Public Functions ---

## Defeats the enemy, playing the death animation and removing from scene.
## Call this when the enemy is stomped or otherwise defeated.
func defeat() -> void:
	if _current_state == EnemyState.DEATH:
		return

	_change_state(EnemyState.DEATH)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("enemy_defeat")
	_death_timer = DEATH_ANIM_DURATION
	if _animated_sprite:
		_animated_sprite.play("death")
	velocity = Vector2.ZERO

	# Disable collisions so the enemy doesn't interact further
	_collision_shape.set_deferred("disabled", true)
	_detection_area.set_deferred("monitoring", false)
	_stomp_area.set_deferred("monitoring", false)

	defeated.emit(self)


## Returns the current enemy state.
func get_current_state() -> EnemyState:
	return _current_state


# --- Private Functions ---

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
		velocity.y = min(velocity.y, MAX_FALL_SPEED)


func _state_idle() -> void:
	velocity.x = 0.0


func _state_patrol(_delta: float) -> void:
	var direction: float = sign(_patrol_target.x - global_position.x)

	if direction == 0.0:
		_switch_patrol_target()
		direction = sign(_patrol_target.x - global_position.x)

	velocity.x = direction * patrol_speed
	_update_facing(direction)

	var distance_to_target: float = abs(global_position.x - _patrol_target.x)
	if distance_to_target < 10.0:
		_switch_patrol_target()

	if _player_ref != null:
		var distance_to_player: float = abs(global_position.x - _player_ref.global_position.x)
		if distance_to_player <= detection_range:
			_change_state(EnemyState.CHASE)


func _state_chase(_delta: float) -> void:
	if _player_ref == null:
		_change_state(EnemyState.PATROL)
		return

	var distance_to_player: float = abs(global_position.x - _player_ref.global_position.x)

	if distance_to_player > lose_range:
		_change_state(EnemyState.PATROL)
		return

	var direction: float = sign(_player_ref.global_position.x - global_position.x)
	velocity.x = direction * chase_speed
	_update_facing(direction)


func _state_death(delta: float) -> void:
	velocity.x = 0.0
	_death_timer -= delta

	if _death_timer <= 0.0:
		queue_free()


func _switch_patrol_target() -> void:
	_target_is_b = not _target_is_b
	_patrol_target = patrol_point_b if _target_is_b else patrol_point_a


func _change_state(new_state: EnemyState) -> void:
	_current_state = new_state


func _update_animation() -> void:
	if not _animated_sprite:
		return
	var target_anim: String = ""
	match _current_state:
		EnemyState.IDLE:
			target_anim = "idle"
		EnemyState.PATROL:
			var is_pausing: bool = false
			if "_is_pausing" in self:
				is_pausing = self._is_pausing
			if is_pausing:
				target_anim = "idle"
			elif _animated_sprite.sprite_frames.has_animation("patrol"):
				target_anim = "patrol"
			else:
				target_anim = "idle"
		EnemyState.CHASE:
			if _animated_sprite.sprite_frames.has_animation("chase"):
				target_anim = "chase"
			else:
				target_anim = "idle"

	if target_anim != "" and _animated_sprite.animation != target_anim:
		_animated_sprite.play(target_anim)


func _update_facing(direction: float) -> void:
	if direction != 0.0 and _animated_sprite:
		_animated_sprite.flip_h = direction < 0.0


func _on_detection_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		_player_ref = body as CharacterBody2D


func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == _player_ref:
		# Don't immediately null the reference; let distance check handle state transition
		pass


func _on_stomp_area_body_entered(body: Node2D) -> void:
	_try_stomp_player(body)


## Checks active stomp contacts every physics frame for reliable landing attacks.
func _check_stomp_overlaps() -> void:
	if _current_state == EnemyState.DEATH:
		return

	for body in _stomp_area.get_overlapping_bodies():
		_try_stomp_player(body)
		if _current_state == EnemyState.DEATH:
			return


## Resolves a player contact with the enemy's upper stomp area.
func _try_stomp_player(body: Node2D) -> void:
	if _current_state == EnemyState.DEATH:
		return

	if (body.is_in_group("player") or body.name == "Player") and body is CharacterBody2D:
		var player: CharacterBody2D = body as CharacterBody2D
		# The player origin is at their feet. A descending player whose feet remain
		# above the enemy centre is unambiguously landing on the enemy.
		if player.velocity.y >= 0.0 and player.global_position.y < global_position.y:
			if player.has_method("apply_stomp_bounce"):
				player.apply_stomp_bounce()
			defeat()
		else:
			# Player touched enemy but NOT from above = take damage
			if player.has_method("take_damage"):
				player.take_damage()


## Handles lateral collision damage to the player.
## Called from _physics_process after move_and_slide detects collisions.
func _check_lateral_collision() -> void:
	if _current_state == EnemyState.DEATH:
		return

	for i in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = collision.get_collider()
		if collider is CharacterBody2D and (collider.is_in_group("player") or collider.name == "Player"):
			var player: CharacterBody2D = collider as CharacterBody2D
			# Only deal damage if player is NOT stomping from above
			if not (player.velocity.y > 0 and player.global_position.y < global_position.y - 5.0):
				if player.has_method("take_damage"):
					player.take_damage()
