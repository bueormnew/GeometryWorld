## Checkpoint: an Area2D that stores the player's respawn position when entered.
## Activates only once per run and provides visual feedback on activation.
## Works standalone or in conjunction with base_level.gd's signal connections.
extends Area2D

# --- Exported Variables ---

## Unique identifier for this checkpoint within the level.
@export var checkpoint_id: int = 0

# --- Private Variables ---

## Whether this checkpoint has already been activated this run.
var _activated: bool = false


# --- Lifecycle ---

func _ready() -> void:
	# Connect body_entered signal to self.
	body_entered.connect(_on_body_entered)


# --- Signal Handlers ---

## Called when a body enters the checkpoint area.
## Only activates for the player, and only once per run.
func _on_body_entered(body: Node2D) -> void:
	if _activated:
		return

	# Only trigger for the player.
	if not body.is_in_group("player"):
		return

	if not body is CharacterBody2D:
		return

	var player := body as CharacterBody2D

	# Set the player's checkpoint respawn position.
	if player.has_method("set_checkpoint"):
		player.set_checkpoint(global_position)

	_activated = true

	# Apply visual feedback to indicate activation.
	_apply_activated_visual()


# --- Public Functions ---

## Resets the checkpoint to its initial state.
## Useful when the level restarts entirely.
func reset() -> void:
	_activated = false
	modulate = Color.WHITE


## Returns whether this checkpoint has been activated.
func is_activated() -> bool:
	return _activated


# --- Private Functions ---

## Changes the modulate color to indicate the checkpoint is active.
func _apply_activated_visual() -> void:
	modulate = Color(0.3, 1.0, 0.5, 1.0)
