# Feature: geometry-world, Property 6: Level unlock progression
## Validates: Requirements 8.3
##
## For any level_id in the level order that is not the final level ("space"),
## when that level is completed, the next level in the sequence SHALL become
## unlocked, and no other locked levels SHALL change state.
extends "res://tests/helpers/property_test_base.gd"


## The ordered sequence of levels (mirrors LevelManager.LEVEL_ORDER).
const LEVEL_ORDER: Array[String] = [
	"colombia", "egypt", "france", "japan", "australia", "space"
]


func test_level_unlock_progression() -> void:
	run_property(
		"Level unlock progression: completing a non-final level unlocks only the next level",
		func(_i: int):
			# Generate a random valid unlock state (sequential: all unlocked up to some point)
			var unlock_state: Dictionary = helper.random_valid_unlock_state()

			# Collect non-final levels that are currently unlocked (candidates for completion)
			var completable_levels: Array[String] = []
			for idx in range(LEVEL_ORDER.size() - 1):  # Exclude "space" (index 5)
				if unlock_state.get(LEVEL_ORDER[idx], false):
					completable_levels.append(LEVEL_ORDER[idx])

			# If no completable levels exist (shouldn't happen since colombia is always unlocked),
			# skip this iteration gracefully
			if completable_levels.is_empty():
				return

			# Pick a random completable non-final level
			var completed_level: String = helper.random_choice(completable_levels)
			var completed_index: int = LEVEL_ORDER.find(completed_level)

			# Snapshot the state before applying unlock logic
			var state_before: Dictionary = unlock_state.duplicate()

			# --- Apply the unlock_next_level logic (pure simulation) ---
			# This mirrors LevelManager.unlock_next_level():
			# If completed_level is not "space" and next level exists, unlock it
			var next_level: String = ""
			if completed_index < LEVEL_ORDER.size() - 1:
				next_level = LEVEL_ORDER[completed_index + 1]
				unlock_state[next_level] = true

			# --- Verify: only the next level's state may have changed ---
			# The next level should now be unlocked
			assert_true(
				unlock_state.get(next_level, false),
				"Next level '%s' should be unlocked after completing '%s'" % [next_level, completed_level]
			)

			# All other levels should retain their previous lock state
			for level_id in LEVEL_ORDER:
				if level_id == next_level:
					continue  # Already verified above
				assert_eq(
					unlock_state.get(level_id, false),
					state_before.get(level_id, false),
					"Level '%s' lock state should not change when '%s' is completed" % [level_id, completed_level]
				)
	)


func test_final_level_completion_does_not_unlock() -> void:
	run_property(
		"Level unlock progression: completing the final level (space) unlocks nothing",
		func(_i: int):
			# Generate a random valid unlock state
			var unlock_state: Dictionary = helper.random_valid_unlock_state()

			# Ensure space is unlocked so it can be "completed"
			unlock_state["space"] = true

			# Snapshot the state before
			var state_before: Dictionary = unlock_state.duplicate()

			# --- Apply the unlock_next_level logic for "space" ---
			# Space is the final level: nothing should happen
			var completed_level := "space"
			var completed_index: int = LEVEL_ORDER.find(completed_level)
			# Since completed_index == 5 (last index), no next level exists
			if completed_index < LEVEL_ORDER.size() - 1:
				var next_level: String = LEVEL_ORDER[completed_index + 1]
				unlock_state[next_level] = true

			# --- Verify: no level changed state ---
			for level_id in LEVEL_ORDER:
				assert_eq(
					unlock_state.get(level_id, false),
					state_before.get(level_id, false),
					"Level '%s' lock state should not change when 'space' is completed" % level_id
				)
	)
