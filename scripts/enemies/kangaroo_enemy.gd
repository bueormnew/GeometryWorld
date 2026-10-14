## Kangaroo Enemy: Se desplaza de un lado a otro mediante saltos, como una patrulla
## pero usando impulsos de salto en lugar de caminar. Persigue al jugador si lo detecta.
extends "res://scripts/enemies/base_enemy.gd"

# --- Constants ---
const JUMP_FORCE: float = -420.0
const HORIZONTAL_JUMP_SPEED: float = 200.0

# --- State ---
var _jump_timer: float = 0.0
var _jump_interval: float = 1.1   # segundos entre saltos en patrulla
var _is_in_air: bool = false
var _jump_direction: float = 1.0  # dirección actual del salto

func _ready() -> void:
	patrol_speed   = 0.0   # no usa velocidad horizontal clásica en patrulla
	chase_speed    = 240.0
	detection_range = 260.0
	lose_range      = 380.0
	super._ready()
	_jump_direction = 1.0
	_jump_timer = 0.3  # pequeño delay inicial


# --- Override Physics ---

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	# Limpiar referencia si el jugador murió
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("get_current_state") and _player_ref.get_current_state() == 5:
			_player_ref = null

	match _current_state:
		EnemyState.PATROL:
			_state_kangaroo_patrol(delta)
		EnemyState.CHASE:
			_state_kangaroo_chase(delta)
		EnemyState.DEATH:
			_state_death(delta)
		_:
			pass

	if _current_state != EnemyState.DEATH:
		_update_kangaroo_animation()

	move_and_slide()
	_check_stomp_overlaps()
	_check_lateral_collision()

	# Detectar aterrizaje
	if is_on_floor():
		_is_in_air = false


# --- Patrol por saltos ---

func _state_kangaroo_patrol(delta: float) -> void:
	if _is_in_air:
		# Mantener velocidad horizontal del salto en curso
		velocity.x = _jump_direction * HORIZONTAL_JUMP_SPEED
		return

	# En suelo: esperar timer y luego saltar
	_jump_timer -= delta
	if _jump_timer <= 0.0:
		_check_patrol_bounds()
		_do_jump(_jump_direction)

	# Detección del jugador
	if _player_ref != null and is_instance_valid(_player_ref):
		var dist: float = abs(global_position.x - _player_ref.global_position.x)
		if dist <= detection_range:
			_change_state(EnemyState.CHASE)


## Cambia la dirección si el canguro llegó a los límites de patrulla.
func _check_patrol_bounds() -> void:
	var dist_a: float = abs(global_position.x - patrol_point_a.x)
	var dist_b: float = abs(global_position.x - patrol_point_b.x)
	# Si está más cerca del extremo en su dirección actual, voltear
	if _jump_direction > 0 and global_position.x >= patrol_point_b.x - 60.0:
		_jump_direction = -1.0
	elif _jump_direction < 0 and global_position.x <= patrol_point_a.x + 60.0:
		_jump_direction = 1.0


# --- Chase por saltos rápidos ---

func _state_kangaroo_chase(delta: float) -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		_change_state(EnemyState.PATROL)
		return

	var dist: float = abs(global_position.x - _player_ref.global_position.x)
	if dist > lose_range:
		_change_state(EnemyState.PATROL)
		return

	if _is_in_air:
		velocity.x = _jump_direction * chase_speed
		return

	# En suelo: saltar inmediatamente hacia el jugador
	_jump_timer -= delta
	if _jump_timer <= 0.0:
		_jump_direction = sign(_player_ref.global_position.x - global_position.x)
		_do_jump(_jump_direction)


## Ejecuta un salto en la dirección indicada.
func _do_jump(direction: float) -> void:
	_is_in_air = true
	_jump_timer = 0.7
	velocity.y = JUMP_FORCE
	_jump_direction = direction
	_update_facing(direction)


# --- Animación ---

func _update_kangaroo_animation() -> void:
	if not _animated_sprite:
		return
	var anim: String = ""
	if _current_state == EnemyState.DEATH:
		return
	elif _is_in_air:
		anim = "jump" if _animated_sprite.sprite_frames.has_animation("jump") else "idle"
	elif _current_state == EnemyState.CHASE:
		anim = "chase" if _animated_sprite.sprite_frames.has_animation("chase") else "idle"
	else:
		anim = "idle"

	if anim != "" and _animated_sprite.animation != anim:
		_animated_sprite.play(anim)
