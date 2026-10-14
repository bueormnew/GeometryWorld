## Escape Airplane: Appears when all level questions are solved.
## Triggers flight departure animation to complete level.
extends Area2D

signal departure_started

var _is_unlocked: bool = false
var _departing: bool = false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _prompt_label: Label = $PromptLabel


func _ready() -> void:
	visible = false
	monitoring = false
	if _prompt_label:
		_prompt_label.visible = false
	body_entered.connect(_on_body_entered)


func unlock_airplane() -> void:
	_is_unlocked = true
	visible = true
	monitoring = true
	# Flash / Pulse animation when appearing
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5).from(0.0)


func _on_body_entered(body: Node2D) -> void:
	if not _is_unlocked or _departing:
		return
	if body.is_in_group("player") or body.name == "Player":
		_start_departure(body)


func _start_departure(player: Node2D) -> void:
	_departing = true
	departure_started.emit()
	
	# Hide player inside plane
	if player:
		player.visible = false
		if "set_physics_process" in player:
			player.set_physics_process(false)

	# Fly plane off into top-right sky
	var tween := create_tween()
	var target_pos := global_position + Vector2(600, -300)
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", target_pos, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation", -0.2, 1.5)
	
	await tween.finished