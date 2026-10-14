## Kill zone that triggers player death when they fall below the level.
## Attach to an Area2D positioned below the playable area.
extends Area2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage()
