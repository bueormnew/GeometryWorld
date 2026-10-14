## Lion Enemy: Permanece quieto, pero cada cierto tiempo realiza una caminata corta
## y luego vuelve a su posición de origen. No persigue al jugador activamente,
## pero hace daño al contacto como cualquier enemigo.
extends "res://scripts/enemies/base_enemy.gd"

# --- Enums adicionales ---
enum LionState { RESTING, WALKING_AWAY, RETURNING }

# --- Exported ---
@export var walk_speed: float = 90.0
@export var walk_distance: float = 120.0  # distancia máxima desde el origen
@export var rest_duration: float = 3.0    # segundos quieto antes de caminar
@export var walk_duration: float = 1.5    # segundos caminando antes de regresar

# --- Private ---
var _origin_position: Vector2 = Vector2.ZERO
var _lion_state: LionState = LionState.RESTING
var _state_timer: float = 0.0
var _walk_direction: float = 1.0


func _ready() -> void:
	patrol_speed    = walk_speed
	chase_speed     = 120.0
	detection_range = 250.0
	lose_range      = 350.0
	super._ready()
	_origin_position = global_position
	_lion_state = LionState.RESTING
	_state_timer = rest_duration
	# Alterna la dirección de caminata de forma aleatoria al inicio
	_walk_direction = 1.0 if randf() > 0.5 else -1.0
	# Sobrescribir el estado a IDLE (no patrulla por defecto)
	_change_state(EnemyState.IDLE)


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if _current_state == EnemyState.DEATH:
		_state_death(delta)
		move_and_slide()
		return

	# Si está persiguiendo al jugador, manejar chase directamente
	if _current_state == EnemyState.CHASE:
		_state_chase_lion(delta)
		move_and_slide()
		_check_stomp_overlaps()
		_check_lateral_collision()
		return

	_state_lion(delta)
	_update_lion_animation()
	move_and_slide()
	_check_stomp_overlaps()
	_check_lateral_collision()


func _state_lion(delta: float) -> void:
	_state_timer -= delta

	# Detección del jugador desde RESTING o WALKING_AWAY
	if _player_ref != null and _current_state != EnemyState.CHASE:
		var dist: float = global_position.distance_to(_player_ref.global_position)
		if dist <= detection_range:
			_change_state(EnemyState.CHASE)
			return

	match _lion_state:
		LionState.RESTING:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				# Iniciar caminata
				_lion_state = LionState.WALKING_AWAY
				_state_timer = walk_duration
				_change_state(EnemyState.PATROL)

		LionState.WALKING_AWAY:
			var dist_from_origin: float = global_position.x - _origin_position.x
			# Si superó la distancia máxima, empezar a regresar
			if abs(dist_from_origin) >= walk_distance or _state_timer <= 0.0:
				_lion_state = LionState.RETURNING
				_state_timer = walk_duration * 1.2
				return

			velocity.x = _walk_direction * walk_speed
			_update_facing(_walk_direction)

		LionState.RETURNING:
			var dist_to_origin: float = abs(global_position.x - _origin_position.x)
			if dist_to_origin < 8.0 or _state_timer <= 0.0:
				# Llegó de vuelta
				global_position.x = _origin_position.x
				velocity.x = 0.0
				_lion_state = LionState.RESTING
				_state_timer = rest_duration
				# Alternar dirección para el próximo ciclo
				_walk_direction = -_walk_direction
				_change_state(EnemyState.IDLE)
				return

			var dir: float = sign(_origin_position.x - global_position.x)
			velocity.x = dir * walk_speed
			_update_facing(dir)


func _update_lion_animation() -> void:
	if not _animated_sprite:
		return
	var anim: String = "idle"
	match _lion_state:
		LionState.RESTING:
			anim = "idle"
		LionState.WALKING_AWAY, LionState.RETURNING:
			anim = "patrol" if _animated_sprite.sprite_frames.has_animation("patrol") else "idle"

	if _animated_sprite.animation != anim:
		_animated_sprite.play(anim)

func _state_chase_lion(delta: float) -> void:
	if _player_ref == null:
		_lion_state = LionState.RESTING
		_state_timer = rest_duration
		_change_state(EnemyState.IDLE)
		return

	var dist: float = global_position.distance_to(_player_ref.global_position)
	if dist > lose_range:
		# Perdió al jugador — volver a descansar en la posición actual
		_origin_position = global_position
		_lion_state = LionState.RESTING
		_state_timer = rest_duration
		_change_state(EnemyState.IDLE)
		velocity.x = 0.0
		return

	var dir: float = sign(_player_ref.global_position.x - global_position.x)
	velocity.x = dir * chase_speed
	_update_facing(dir)

	# Animación durante la persecución
	if _animated_sprite:
		var anim: String = "patrol" if _animated_sprite.sprite_frames.has_animation("patrol") else "idle"
		if _animated_sprite.animation != anim:
			_animated_sprite.play(anim)
