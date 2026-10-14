## Unit tests for Player state machine, damage system, and double jump.
## Tests the pure logic portions of the Player character controller.
##
## Validates: Requirements 2.1, 2.2, 2.3, 2.4, 3.1, 3.2, 3.3, 3.7
extends GutTest


const PlayerScript = preload("res://scripts/player/player.gd")

## The Player instance used for testing.
var _player: CharacterBody2D

## Signal tracking for manual signal assertion.
var _signals_received: Dictionary = {}


func before_each() -> void:
	_signals_received = {}
	_player = CharacterBody2D.new()
	_player.set_script(PlayerScript)
	# Add required child nodes that the player script references via @onready.
	var sprite := AnimatedSprite2D.new()
	sprite.name = "PlayerVisual"
	# Create a SpriteFrames resource with the required animations.
	var frames := SpriteFrames.new()
	for anim_name in ["idle", "walk", "run", "jump", "fall", "death"]:
		if not frames.has_animation(anim_name):
			frames.add_animation(anim_name)
	sprite.sprite_frames = frames
	_player.add_child(sprite)

	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	_player.add_child(collision)

	# Add to scene tree so @onready vars are resolved.
	add_child(_player)

	# Connect signals for tracking.
	_player.life_lost.connect(_on_life_lost)
	_player.life_count_changed.connect(_on_life_count_changed)
	_player.died.connect(_on_died)


func after_each() -> void:
	if _player and is_instance_valid(_player):
		_player.queue_free()
	_player = null


func _on_life_lost(remaining_lives: int) -> void:
	_signals_received["life_lost"] = remaining_lives


func _on_life_count_changed(new_count: int) -> void:
	_signals_received["life_count_changed"] = new_count


func _on_died() -> void:
	_signals_received["died"] = true


# ===================================================
# STATE MACHINE TESTS
# ===================================================

## Test that player starts in IDLE state.
func test_initial_state_is_idle() -> void:
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.IDLE,
		"Player should start in IDLE state")


## Test that _change_state correctly updates current state.
func test_change_state_updates_current_state() -> void:
	_player._change_state(PlayerScript.PlayerState.WALK)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.WALK,
		"State should change to WALK")


## Test that _change_state stores previous state.
func test_change_state_stores_previous_state() -> void:
	_player._change_state(PlayerScript.PlayerState.WALK)
	_player._change_state(PlayerScript.PlayerState.RUN)
	assert_eq(_player._previous_state, PlayerScript.PlayerState.WALK,
		"Previous state should be WALK after transitioning to RUN")


## The visual must stop using walk frames immediately when the player is idle.
func test_idle_state_plays_idle_animation() -> void:
	_player._change_state(PlayerScript.PlayerState.WALK)
	_player._change_state(PlayerScript.PlayerState.IDLE)
	var visual := _player.get_node("PlayerVisual") as AnimatedSprite2D
	assert_eq(visual.animation, &"idle",
		"Idle state should select the idle animation")


func test_walk_state_plays_walk_animation() -> void:
	_player._change_state(PlayerScript.PlayerState.WALK)
	var visual := _player.get_node("PlayerVisual") as AnimatedSprite2D
	assert_eq(visual.animation, &"walk",
		"Walk state should select the walk animation")


func test_world_right_limit_prevents_leaving_level() -> void:
	_player.max_world_x = 6800.0
	_player.global_position.x = 6900.0
	_player.velocity.x = 200.0
	_player._enforce_world_bounds()
	assert_eq(_player.global_position.x, 6800.0,
		"The player should remain inside the configured right boundary")
	assert_eq(_player.velocity.x, 0.0,
		"Outward horizontal velocity should be removed at the boundary")


## Test IDLE → WALK → RUN → JUMP → FALL → IDLE sequence via _change_state.
func test_full_state_transition_sequence() -> void:
	# IDLE → WALK
	_player._change_state(PlayerScript.PlayerState.WALK)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.WALK)

	# WALK → RUN
	_player._change_state(PlayerScript.PlayerState.RUN)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.RUN)

	# RUN → JUMP
	_player._change_state(PlayerScript.PlayerState.JUMP)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.JUMP)

	# JUMP → FALL
	_player._change_state(PlayerScript.PlayerState.FALL)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.FALL)

	# FALL → IDLE
	_player._change_state(PlayerScript.PlayerState.IDLE)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.IDLE)


## Test transition to DEATH state.
func test_transition_to_death_state() -> void:
	_player._change_state(PlayerScript.PlayerState.DEATH)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.DEATH,
		"Player should transition to DEATH state")


# ===================================================
# DAMAGE AND LIVES TESTS
# ===================================================

## Test that player starts with 3 lives.
func test_initial_lives_count() -> void:
	assert_eq(_player.get_lives(), 3, "Player should start with 3 lives")


## Test take_damage reduces lives by 1 when not invulnerable.
func test_take_damage_reduces_lives_when_vulnerable() -> void:
	_player._is_invulnerable = false
	_player.take_damage()
	assert_eq(_player.get_lives(), 2,
		"Lives should decrease from 3 to 2 after taking damage")


## Test take_damage sets invulnerability state.
func test_take_damage_sets_invulnerable() -> void:
	_player._is_invulnerable = false
	_player.take_damage()
	assert_true(_player._is_invulnerable,
		"Player should become invulnerable after taking damage")


## Test take_damage does nothing when invulnerable.
func test_take_damage_ignored_when_invulnerable() -> void:
	_player._is_invulnerable = true
	_player.take_damage()
	assert_eq(_player.get_lives(), 3,
		"Lives should not change when player is invulnerable")


## Test take_damage does nothing in DEATH state.
func test_take_damage_ignored_in_death_state() -> void:
	_player._change_state(PlayerScript.PlayerState.DEATH)
	_player._is_invulnerable = false
	_player.take_damage()
	assert_eq(_player.get_lives(), 3,
		"Lives should not change when player is in DEATH state")


## Test that take_damage emits life_lost signal.
func test_take_damage_emits_life_lost_signal() -> void:
	_player._is_invulnerable = false
	_player.take_damage()
	assert_true(_signals_received.has("life_lost"),
		"life_lost signal should be emitted on damage")
	assert_eq(_signals_received["life_lost"], 2,
		"life_lost should report 2 remaining lives")


## Test that take_damage emits life_count_changed signal.
func test_take_damage_emits_life_count_changed_signal() -> void:
	_player._is_invulnerable = false
	_player.take_damage()
	assert_true(_signals_received.has("life_count_changed"),
		"life_count_changed signal should be emitted on damage")
	assert_eq(_signals_received["life_count_changed"], 2,
		"life_count_changed should report 2 lives")


## Test game over: take_damage with 1 life emits died signal.
func test_take_damage_with_one_life_emits_died() -> void:
	_player.set_lives(1)
	_signals_received = {}
	_player._is_invulnerable = false
	_player.take_damage()
	assert_true(_signals_received.has("died"),
		"died signal should be emitted when lives reach 0")


## Test game over: take_damage with 1 life changes state to DEATH.
func test_take_damage_with_one_life_changes_to_death_state() -> void:
	_player.set_lives(1)
	_player._is_invulnerable = false
	_player.take_damage()
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.DEATH,
		"State should be DEATH when lives reach 0")


## Test multiple damage hits reduce lives correctly.
func test_multiple_damage_hits() -> void:
	# First hit: 3 → 2
	_player._is_invulnerable = false
	_player.take_damage()
	assert_eq(_player.get_lives(), 2)

	# Remove invulnerability manually for test purposes
	_player._is_invulnerable = false

	# Second hit: 2 → 1
	_player.take_damage()
	assert_eq(_player.get_lives(), 1)

	# Remove invulnerability again
	_player._is_invulnerable = false

	# Third hit: 1 → 0 (death)
	_player.take_damage()
	assert_eq(_player.get_lives(), 0)
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.DEATH)


# ===================================================
# DOUBLE JUMP TESTS
# ===================================================

## Test that _has_double_jump starts as true.
func test_double_jump_available_initially() -> void:
	assert_true(_player._has_double_jump,
		"Double jump should be available at start")


## Test that _perform_double_jump consumes the double jump.
func test_perform_double_jump_consumes_double_jump() -> void:
	_player._has_double_jump = true
	_player._perform_double_jump()
	assert_false(_player._has_double_jump,
		"Double jump should be consumed after use")


## Test that _perform_double_jump sets correct velocity.
func test_perform_double_jump_sets_velocity() -> void:
	_player._has_double_jump = true
	_player._perform_double_jump()
	assert_eq(_player.velocity.y, PlayerScript.DOUBLE_JUMP_VELOCITY,
		"Double jump should set velocity.y to DOUBLE_JUMP_VELOCITY")


## Test that _perform_double_jump changes state to JUMP.
func test_perform_double_jump_changes_state_to_jump() -> void:
	_player._change_state(PlayerScript.PlayerState.FALL)
	_player._has_double_jump = true
	_player._perform_double_jump()
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.JUMP,
		"State should be JUMP after double jump")


## Test that double jump cannot be used twice in one airborne sequence.
func test_double_jump_only_once_per_airborne() -> void:
	# Simulate airborne: set to JUMP state
	_player._change_state(PlayerScript.PlayerState.JUMP)
	_player._has_double_jump = true

	# First double jump: should work
	_player._perform_double_jump()
	assert_false(_player._has_double_jump,
		"Double jump should be consumed")

	# Attempting second double jump: _has_double_jump is false
	# The state machine's _state_jump won't call _perform_double_jump
	# because _has_double_jump is false. We verify the flag directly.
	assert_false(_player._has_double_jump,
		"Double jump should remain consumed (no second jump allowed)")


# ===================================================
# STOMP BOUNCE TESTS
# ===================================================

## Test apply_stomp_bounce sets correct velocity.
func test_apply_stomp_bounce_sets_velocity() -> void:
	_player.apply_stomp_bounce()
	assert_eq(_player.velocity.y, PlayerScript.STOMP_BOUNCE,
		"Stomp bounce should set velocity.y to STOMP_BOUNCE (-300)")


## Test apply_stomp_bounce resets double jump.
func test_apply_stomp_bounce_resets_double_jump() -> void:
	_player._has_double_jump = false
	_player.apply_stomp_bounce()
	assert_true(_player._has_double_jump,
		"Stomp bounce should reset double jump availability")


## Test apply_stomp_bounce changes state to JUMP.
func test_apply_stomp_bounce_changes_state_to_jump() -> void:
	_player._change_state(PlayerScript.PlayerState.FALL)
	_player.apply_stomp_bounce()
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.JUMP,
		"State should be JUMP after stomp bounce")


# ===================================================
# RESPAWN TESTS
# ===================================================

## Test respawn resets position.
func test_respawn_resets_position() -> void:
	var respawn_pos := Vector2(500.0, 200.0)
	_player.respawn(respawn_pos)
	assert_eq(_player.global_position, respawn_pos,
		"Player should be at respawn position")


## Test respawn resets velocity to zero.
func test_respawn_resets_velocity() -> void:
	_player.velocity = Vector2(200.0, -400.0)
	_player.respawn(Vector2(100.0, 100.0))
	assert_eq(_player.velocity, Vector2.ZERO,
		"Velocity should be zero after respawn")


## Test respawn resets state to IDLE.
func test_respawn_resets_state_to_idle() -> void:
	_player._change_state(PlayerScript.PlayerState.FALL)
	_player.respawn(Vector2(0.0, 0.0))
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.IDLE,
		"State should be IDLE after respawn")


## Test respawn resets double jump.
func test_respawn_resets_double_jump() -> void:
	_player._has_double_jump = false
	_player.respawn(Vector2(0.0, 0.0))
	assert_true(_player._has_double_jump,
		"Double jump should be available after respawn")


# ===================================================
# CHECKPOINT TESTS
# ===================================================

## Test set_checkpoint updates the checkpoint position.
func test_set_checkpoint_updates_position() -> void:
	var checkpoint_pos := Vector2(1000.0, 300.0)
	_player.set_checkpoint(checkpoint_pos)
	assert_eq(_player._checkpoint_position, checkpoint_pos,
		"Checkpoint position should be updated")


## Test set_checkpoint with different positions.
func test_set_checkpoint_overwrites_previous() -> void:
	_player.set_checkpoint(Vector2(100.0, 100.0))
	_player.set_checkpoint(Vector2(500.0, 200.0))
	assert_eq(_player._checkpoint_position, Vector2(500.0, 200.0),
		"Checkpoint should be overwritten with latest position")


# ===================================================
# JUMP TESTS
# ===================================================

## Test _perform_jump sets correct velocity.
func test_perform_jump_sets_velocity() -> void:
	_player._perform_jump()
	assert_eq(_player.velocity.y, PlayerScript.JUMP_VELOCITY,
		"Jump should set velocity.y to JUMP_VELOCITY (-400)")


## Test _perform_jump changes state to JUMP.
func test_perform_jump_changes_state_to_jump() -> void:
	_player._perform_jump()
	assert_eq(_player.get_current_state(), PlayerScript.PlayerState.JUMP,
		"State should be JUMP after performing jump")


# ===================================================
# CHARACTER SKIN & SELECTION TESTS
# ===================================================

func test_settings_manager_character_gender() -> void:
	SettingsManager.set_character_gender("girl")
	assert_eq(SettingsManager.get_character_gender(), "girl", "Gender should be girl")
	SettingsManager.set_character_gender("boy")
	assert_eq(SettingsManager.get_character_gender(), "boy", "Gender should be boy")


func test_character_skin_application() -> void:
	_player._apply_character_skin("boy")
	var visual := _player.get_node("PlayerVisual") as AnimatedSprite2D
	assert_eq(visual.sprite_frames, PlayerScript.BOY_FRAMES, "Player should have boy sprite frames")

	_player._apply_character_skin("girl")
	assert_eq(visual.sprite_frames, PlayerScript.GIRL_FRAMES, "Player should have girl sprite frames")
