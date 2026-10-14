## China Humanoid Enemy — guerrero de la dinastía china.
## Patrulla veloz de lado a lado.
## Al detectar al jugador lo persigue a mayor velocidad que otros humanoides.
## Agresivo: menor distancia de pérdida.
extends "res://scripts/enemies/base_enemy.gd"


func _ready() -> void:
	patrol_speed    = 100.0
	chase_speed     = 180.0
	detection_range = 260.0
	lose_range      = 350.0
	super._ready()


func _state_patrol(delta: float) -> void:
	var direction: float = sign(_patrol_target.x - global_position.x)
	if direction == 0.0:
		_switch_patrol_target()
		direction = sign(_patrol_target.x - global_position.x)

	velocity.x = direction * patrol_speed
	_update_facing(direction)

	if abs(global_position.x - _patrol_target.x) < 10.0:
		_switch_patrol_target()

	if _player_ref != null and is_instance_valid(_player_ref):
		if abs(global_position.x - _player_ref.global_position.x) <= detection_range:
			_change_state(EnemyState.CHASE)
