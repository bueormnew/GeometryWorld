## Base class for property-based tests in Geometry World.
## Extends GutTest with utilities for running property checks over many iterations.
##
## Usage:
##   extends "res://tests/helpers/property_test_base.gd"
##
##   func test_my_property():
##       run_property("My property description", func(i):
##           var input = helper.random_int(0, 100)
##           assert_true(input >= 0 and input <= 100)
##       )
extends GutTest


## The test helper instance with random generators.
var helper: TestHelper

## Default number of iterations for property tests.
var iterations: int = TestHelper.DEFAULT_ITERATIONS

## Tracks the last seed used for reproducibility on failure.
var _last_seed: int = 0


func before_all() -> void:
	helper = TestHelper.new()
	_last_seed = helper.get_seed()


## Run a property test for the configured number of iterations.
## The callable receives the iteration index (0-based).
##
## Parameters:
##   property_name: Human-readable description of the property being tested.
##   test_fn: A Callable that takes an int (iteration index) and performs assertions.
##   custom_iterations: Optional override for the number of iterations.
func run_property(property_name: String, test_fn: Callable, custom_iterations: int = -1) -> void:
	var num_iterations := custom_iterations if custom_iterations > 0 else iterations
	var failed_at := -1

	for i in range(num_iterations):
		test_fn.call(i)
		if is_failing():
			failed_at = i
			break

	if failed_at >= 0:
		print("[PBT] FAILED at iteration %d/%d: %s" % [failed_at + 1, num_iterations, property_name])
		print("[PBT] Seed: %d (use this to reproduce)" % _last_seed)
	else:
		print("[PBT] PASSED %d iterations: %s" % [num_iterations, property_name])


## Run a property test with a custom generator function.
## The generator returns the input data, and the property function checks it.
##
## Parameters:
##   property_name: Human-readable description of the property.
##   generator: Callable that returns generated input data.
##   property_fn: Callable that takes generated data and performs assertions.
##   custom_iterations: Optional override for iterations.
func run_property_with_generator(
	property_name: String,
	generator: Callable,
	property_fn: Callable,
	custom_iterations: int = -1
) -> void:
	var num_iterations := custom_iterations if custom_iterations > 0 else iterations
	var failed_at := -1
	var failing_input = null

	for i in range(num_iterations):
		var input = generator.call()
		property_fn.call(input)
		if is_failing():
			failed_at = i
			failing_input = input
			break

	if failed_at >= 0:
		print("[PBT] FAILED at iteration %d/%d: %s" % [failed_at + 1, num_iterations, property_name])
		print("[PBT] Failing input: %s" % str(failing_input))
		print("[PBT] Seed: %d (use this to reproduce)" % _last_seed)
	else:
		print("[PBT] PASSED %d iterations: %s" % [num_iterations, property_name])
