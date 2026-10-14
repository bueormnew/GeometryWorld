## Key collectible that detects player overlap and triggers collection.
## Uses Area2D body_entered to detect the player CharacterBody2D.
## Plays a collection animation before removing itself from the scene.
extends Area2D


# --- Signals ---

## Emitted when this key is collected by the player.
signal collected


# --- Constants ---

const COLLECTION_ANIM_DURATION: float = 0.4


# --- Exported Variables ---

## Unique identifier for this key within the level.
@export var key_id: String = "key_01"


# --- Private Variables ---

var _is_collected: bool = false


# --- Lifecycle ---

func _ready() -> void:
	body_entered.connect(_on_body_entered)


# --- Private Functions ---

## Handles a body entering the key's detection area.
## If the body is the player, triggers the collection sequence.
func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	if not body.has_method("collect_key"):
		return

	_is_collected = true
	body.collect_key(key_id)
	collected.emit()
	_play_collection_animation()


## Plays a brief scale/fade animation before removing the key from the scene.
func _play_collection_animation() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), COLLECTION_ANIM_DURATION)
	tween.tween_property(self, "modulate:a", 0.0, COLLECTION_ANIM_DURATION)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
