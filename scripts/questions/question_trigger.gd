## Self-contained question trigger: an Area2D that activates the Question Panel
## when the player overlaps it. Works standalone or in conjunction with
## base_level.gd's signal connections.
## Connects to GameManager state (QUESTION) and handles correct/incorrect outcomes.
extends Area2D

# --- Exported Variables ---

## Index of the question to fetch from QuestionManager for this level.
@export var question_index: int = 0

## If true, the trigger disables itself after a single activation.
@export var one_shot: bool = true

## The level_id used to look up questions in QuestionManager.
## If empty, the trigger will attempt to find the level_id from the parent level.
@export var level_id: String = ""

# --- Private Variables ---

## Whether this trigger has already been activated (for one_shot mode).
var _activated: bool = false

## Cached reference to the player that entered the trigger.
var _player: CharacterBody2D = null

## Cached reference to the QuestionPanel.
var _question_panel: CanvasLayer = null


# --- Lifecycle ---

func _ready() -> void:
	# Connect body_entered signal to self.
	body_entered.connect(_on_body_entered)

	# Attempt to find the QuestionPanel in the scene tree.
	_question_panel = _find_question_panel()


# --- Signal Handlers ---

## Called when a body enters the trigger area.
## Only activates for the player. Fetches a question and shows it.
func _on_body_entered(body: Node2D) -> void:
	if _activated and one_shot:
		return

	# Only trigger for the player.
	if not body.is_in_group("player"):
		return

	if not body is CharacterBody2D:
		return

	_player = body as CharacterBody2D
	_activate_question()


## Fetches the question from QuestionManager, shows it in the panel,
## and connects the answer_submitted signal for consequence handling.
func _activate_question() -> void:
	_activated = true

	# Resolve level_id if not set.
	var resolved_level_id: String = _resolve_level_id()
	if resolved_level_id.is_empty():
		push_warning("QuestionTrigger: Could not resolve level_id. Skipping question.")
		return

	# Get the question from QuestionManager.
	var question_manager := _get_question_manager()
	if question_manager == null:
		push_warning("QuestionTrigger: QuestionManager not available.")
		return

	var question: QuestionResource = question_manager.get_question_at_index(resolved_level_id, question_index)
	if question == null:
		push_warning("QuestionTrigger: No question at index %d for level '%s'." % [question_index, resolved_level_id])
		return

	# Show in the QuestionPanel.
	if _question_panel == null:
		_question_panel = _find_question_panel()

	if _question_panel == null:
		push_warning("QuestionTrigger: QuestionPanel not found in the scene tree.")
		return

	# Connect the answer_submitted signal (one-shot) for consequence handling.
	if not _question_panel.answer_submitted.is_connected(_on_answer_submitted):
		_question_panel.answer_submitted.connect(_on_answer_submitted, CONNECT_ONE_SHOT)

	_question_panel.show_question(question)

	# Disable monitoring if one_shot to prevent re-triggering.
	if one_shot:
		_disable_monitoring()

	# Visual feedback: modulate to indicate used state.
	_apply_used_visual()


## Called when the player submits an answer to the question.
## On correct: allows progression (no penalty).
## On incorrect: applies life loss via player.take_damage().
func _on_answer_submitted(correct: bool) -> void:
	if correct:
		# Unlock progression — the base level or door system handles unlocking.
		# Emit a custom signal or call a method on a nearby door if needed.
		pass
	else:
		# Apply life loss consequence.
		if _player and _player.has_method("take_damage"):
			_player.take_damage()


# --- Private Functions ---

## Disables the Area2D monitoring so it won't trigger again.
func _disable_monitoring() -> void:
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


## Applies a visual change to indicate the trigger has been used.
func _apply_used_visual() -> void:
	modulate = Color(0.5, 0.5, 0.5, 0.6)


## Resolves the level_id: uses the export value if set, otherwise searches
## the parent hierarchy for a node with a level_id property.
func _resolve_level_id() -> String:
	if not level_id.is_empty():
		return level_id

	# Walk up the tree looking for a parent with a level_id property.
	var current: Node = get_parent()
	while current != null:
		if "level_id" in current and not current.get("level_id").is_empty():
			return current.get("level_id")
		current = current.get_parent()

	return ""


## Finds the QuestionPanel CanvasLayer in the scene tree.
## Searches siblings and common parent locations.
func _find_question_panel() -> CanvasLayer:
	# Check if there's a QuestionPanel sibling or in the level root.
	var root := get_tree().current_scene
	if root == null:
		return null

	# Direct child of root named "QuestionPanel".
	if root.has_node("QuestionPanel"):
		return root.get_node("QuestionPanel") as CanvasLayer

	# Search recursively for a node in the "question_panel" group.
	var panels := get_tree().get_nodes_in_group("question_panel")
	if panels.size() > 0:
		return panels[0] as CanvasLayer

	return null


## Safely retrieves the QuestionManager autoload.
func _get_question_manager() -> Node:
	if has_node("/root/QuestionManager"):
		return get_node("/root/QuestionManager")
	return null
