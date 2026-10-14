## Educational Sign: An interactive sign that displays geometry information.
## Uses Area2D with proximity detection (64px range).
## Shows interaction prompt when player is nearby, opens popup on interact input.
extends Area2D

## The title displayed at the top of the educational popup.
@export var sign_title: String = ""

## The educational text content displayed in the popup (≤60 words).
@export var sign_content: String = ""

## Optional illustration texture displayed in the popup.
@export var sign_illustration: Texture2D = null

## Reference to the interaction prompt label (child node).
@onready var _interaction_prompt: Label = $InteractionPrompt

## Whether the player is currently within interaction range.
var _player_in_range: bool = false

## Reference to the currently displayed popup (if any).
var _active_popup: Node = null

## Explicit preload ensures this scene is included in exported builds.
const POPUP_SCENE: PackedScene = preload("res://scenes/ui/educational_popup.tscn")


func _ready() -> void:
	# Hide the interaction prompt initially.
	_interaction_prompt.visible = false

	# Connect Area2D signals for proximity detection.
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return

	if event.is_action_pressed("interact") and _active_popup == null:
		_show_popup()
		get_viewport().set_input_as_handled()


## Called when a body enters the sign's detection area.
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		_interaction_prompt.visible = true


## Called when a body exits the sign's detection area.
func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		_interaction_prompt.visible = false


## Instantiates and displays the educational popup overlay.
func _show_popup() -> void:
	_active_popup = POPUP_SCENE.instantiate()
	get_tree().root.add_child(_active_popup)

	# Pass content to the popup.
	if _active_popup.has_method("show_content"):
		_active_popup.show_content(sign_title, sign_content, sign_illustration)

	# Connect popup closed signal for cleanup.
	if _active_popup.has_signal("popup_closed"):
		_active_popup.popup_closed.connect(_on_popup_closed)

	# Pause gameplay via GameManager.
	GameManager.enter_question_state()


## Called when the popup is closed. Cleans up the popup and resumes gameplay.
func _on_popup_closed() -> void:
	if _active_popup != null:
		_active_popup.queue_free()
		_active_popup = null

	# Resume gameplay via GameManager.
	GameManager.exit_question_state()
