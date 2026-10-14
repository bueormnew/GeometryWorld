## Rome Humanoid Enemy — soldado romano.
## Patrulla de lado a lado con pausa breve en los extremos.
## Cuando detecta al jugador, corre a perseguirlo.
## Comportamiento idéntico a la momia pero con mayor velocidad y rango.
extends "res://scripts/enemies/base_enemy.gd"

@export var pause_duration: float = 0.6

var _pause_timer: float = 0.0
var _is_pausing: bool = false


func _ready() -> void:
	patrol_speed    = 90.0
	chase_speed     = 160.0
	detection_range = 280.0
	lose_range      = 400.0
	super._ready()


func _state_patrol(delta: float) -> void:
	if _is_pausing:
		_pause_timer -= delta
		velocity.x = 0.0
		if _pause_timer <= 0.0:
			_is_pausing = false
			_switch_patrol_target()
		return

	var direction: float = sign(_patrol_target.x - global_position.x)
	if direction == 0.0:
		_start_pause()
		return

	velocity.x = direction * patrol_speed
	_update_facing(direction)

	if abs(global_position.x - _patrol_target.x) < 12.0:
		_start_pause()

	if _player_ref != null and is_instance_valid(_player_ref):
		if abs(global_position.x - _player_ref.global_position.x) <= detection_range:
			_change_state(EnemyState.CHASE)


func _start_pause() -> void:
	_is_pausing = true
	_pause_timer = pause_duration
	velocity.x = 0.0
