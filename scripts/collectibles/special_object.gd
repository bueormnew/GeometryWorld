## Special hidden object collectible that detects player overlap and triggers collection.
## Uses Area2D body_entered to detect the player CharacterBody2D.
## Plays a collection animation before removing itself from the scene.
extends Area2D


# --- Signals ---

## Emitted when this special object is collected by the player.
signal collected


# --- Constants ---

const COLLECTION_ANIM_DURATION: float = 0.5


# --- Private Variables ---

var _is_collected: bool = false


var _base_y: float = 0.0
var _anim_time: float = 0.0

func _ready() -> void:
	_base_y = position.y
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if not _is_collected:
		_anim_time += delta * 3.0
		position.y = _base_y + sin(_anim_time) * 6.0


# --- Private Functions ---

## Handles a body entering the special object's detection area.
## If the body is the player, triggers the collection sequence.
func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	if not body.has_method("collect_special"):
		return

	_is_collected = true
	body.collect_special()
	collected.emit()
	_play_collection_animation()


## Plays a brief scale/fade/float animation before removing the object from the scene.
func _play_collection_animation() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(2.0, 2.0), COLLECTION_ANIM_DURATION)
	tween.tween_property(self, "modulate:a", 0.0, COLLECTION_ANIM_DURATION)
	tween.tween_property(self, "position:y", position.y - 30.0, COLLECTION_ANIM_DURATION)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
