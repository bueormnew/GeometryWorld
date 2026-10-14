## Question Activator: Standalone physical object that triggers a geometry question when interacted with.
extends Area2D

signal question_activated(question_index: int)
signal question_solved

@export var question_index: int = 0
var _player_in_range: bool = false
var _is_solved: bool = false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _prompt_label: Label = $PromptLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if _prompt_label:
		_prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _is_solved or not _player_in_range:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		activate_question()


func activate_question() -> void:
	if _is_solved:
		return
	question_activated.emit(question_index)


func mark_solved(correct: bool = true) -> void:
	_is_solved = true
	if _prompt_label:
		_prompt_label.visible = false
	if _sprite:
		# Verde si acertó, rojo si falló
		_sprite.modulate = Color(0.4, 1.0, 0.4, 1.0) if correct else Color(1.0, 0.3, 0.3, 1.0)
	question_solved.emit()


func _on_body_entered(body: Node2D) -> void:
	if _is_solved:
		return
	if body.is_in_group("player") or body.name == "Player":
		_player_in_range = true
		if _prompt_label:
			_prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		_player_in_range = false
		if _prompt_label:
			_prompt_label.visible = false