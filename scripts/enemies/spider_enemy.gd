## Spider Enemy: Permanece quieta en su posición de origen.
## Cuando detecta al jugador cerca, corre rápido hacia él.
## Si el jugador se escapa, regresa velozmente a su punto de origen.
extends "res://scripts/enemies/base_enemy.gd"

# --- Enums adicionales ---
enum SpiderState { WAITING, CHASING, RETURNING }

# --- Exported ---
@export var rush_speed: float = 280.0
@export var return_speed: float = 220.0
@export var chase_trigger_range: float = 180.0
@export var return_trigger_range: float = 300.0

# --- Private ---
var _origin_position: Vector2 = Vector2.ZERO
var _spider_state: SpiderState = SpiderState.WAITING


func _ready() -> void:
	patrol_speed    = 0.0
	chase_speed     = rush_speed
	detection_range = chase_trigger_range
	lose_range      = return_trigger_range
	super._ready()
	# Guardar posición de origen al inicio
	_origin_position = global_position
	# La araña empieza quieta
	_change_state(EnemyState.IDLE)
	_spider_state = SpiderState.WAITING


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	# Limpiar referencia si el jugador murió
	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("get_current_state") and _player_ref.get_current_state() == 5:
			_player_ref = null

	if _current_state == EnemyState.DEATH:
		_state_death(delta)
		move_and_slide()
		return

	_state_spider(delta)
	_update_spider_animation()
	move_and_slide()
	_check_stomp_overlaps()
	_check_lateral_collision()


func _state_spider(_delta: float) -> void:
	match _spider_state:
		SpiderState.WAITING:
			velocity.x = 0.0
			# Detectar jugador
			if _player_ref != null and is_instance_valid(_player_ref):
				var dist: float = abs(global_position.x - _player_ref.global_position.x)
				if dist <= chase_trigger_range:
					_spider_state = SpiderState.CHASING
					_change_state(EnemyState.CHASE)

		SpiderState.CHASING:
			if _player_ref == null or not is_instance_valid(_player_ref):
				_start_returning()
				return

			var dist: float = abs(global_position.x - _player_ref.global_position.x)
			if dist > return_trigger_range:
				_start_returning()
				return

			var dir: float = sign(_player_ref.global_position.x - global_position.x)
			velocity.x = dir * rush_speed
			_update_facing(dir)

		SpiderState.RETURNING:
			var dist_to_origin: float = abs(global_position.x - _origin_position.x)
			if dist_to_origin < 8.0:
				# Llegó al origen
				global_position.x = _origin_position.x
				velocity.x = 0.0
				_spider_state = SpiderState.WAITING
				_change_state(EnemyState.IDLE)
				return

			var dir: float = sign(_origin_position.x - global_position.x)
			velocity.x = dir * return_speed
			_update_facing(dir)

			# Si el jugador vuelve a acercarse mientras regresa, perseguir de nuevo
			if _player_ref != null and is_instance_valid(_player_ref):
				var dist: float = abs(global_position.x - _player_ref.global_position.x)
				if dist <= chase_trigger_range:
					_spider_state = SpiderState.CHASING
					_change_state(EnemyState.CHASE)


func _start_returning() -> void:
	_spider_state = SpiderState.RETURNING
	_change_state(EnemyState.PATROL)  # reutiliza estado PATROL para la animación de movimiento


func _update_spider_animation() -> void:
	if not _animated_sprite:
		return
	var anim: String = "idle"
	match _spider_state:
		SpiderState.WAITING:
			anim = "idle"
		SpiderState.CHASING:
			anim = "chase" if _animated_sprite.sprite_frames.has_animation("chase") else "idle"
		SpiderState.RETURNING:
			anim = "patrol" if _animated_sprite.sprite_frames.has_animation("patrol") else "idle"

	if _animated_sprite.animation != anim:
		_animated_sprite.play(anim)
