## Mexico Jumper Enemy — atleta saltador mesoamericano.
## Permanece quieto en su posición.
## Cuando el jugador entra en rango, salta hacia él con fuerza.
## Al aterrizar espera un cooldown antes de volver a saltar.
## Comportamiento equivalente al snake_enemy pero con el sprite de México.
extends "res://scripts/enemies/base_enemy.gd"

@export var jump_attack_force: float = -380.0

var _cooldown_timer: float = 0.0
var _is_jumping: bool = false


func _ready() -> void:
	patrol_speed = 0.0
	chase_speed  = 0.0
	super._ready()
	_change_state(EnemyState.IDLE)


func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

	_apply_gravity(delta)

	if _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.has_method("get_current_state") and _player_ref.get_current_state() == 5:
			_player_ref = null

	if _current_state == EnemyState.DEATH:
		_state_death(delta)
	else:
		_state_idle()

	# Animación
	if _current_state != EnemyState.DEATH:
		if _animated_sprite:
			var anim := "jump" if _is_jumping else "idle"
			if _animated_sprite.sprite_frames.has_animation(anim) and _animated_sprite.animation != anim:
				_animated_sprite.play(anim)

	move_and_slide()
	_check_lateral_collision()


func _state_idle() -> void:
	if is_on_floor() and _is_jumping:
		_is_jumping = false
		velocity.x = 0.0

	if not _is_jumping:
		velocity.x = 0.0

	if _player_ref != null and is_instance_valid(_player_ref) and _cooldown_timer <= 0.0:
		var dist_x: float = abs(global_position.x - _player_ref.global_position.x)
		var dist_y: float = abs(global_position.y - _player_ref.global_position.y)
		if dist_x < 160.0 and dist_y < 180.0 and is_on_floor():
			_perform_jump()


func _perform_jump() -> void:
	_is_jumping = true
	_cooldown_timer = 2.2
	velocity.y = jump_attack_force
	var dir: float = sign(_player_ref.global_position.x - global_position.x)
	velocity.x = dir * 90.0
	_update_facing(dir)
