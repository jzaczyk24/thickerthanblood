class_name TestCase
extends RefCounted
## Base class for tests run by tests/run_tests.gd.
##
## Any method whose name starts with "test_" is a test. Tests may await
## (for example `await tree.physics_frame`). A test passes if no assertion
## fails. Nodes added under [member scratch] are freed after every test.

var tree: SceneTree
## Parent for nodes a test creates. Recreated before and freed after each test.
var scratch: Node2D

var _failures: PackedStringArray = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func get_failures() -> PackedStringArray:
	return _failures


func clear_failures() -> void:
	_failures = []


func fail(message: String) -> void:
	_failures.append(message)


func assert_true(condition: bool, message: String = "expected true") -> void:
	if not condition:
		fail(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		fail("%s expected %s, got %s" % [message, str(expected), str(actual)])


func assert_almost_eq(actual: float, expected: float, tolerance: float = 0.001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		fail("%s expected %f ±%f, got %f" % [message, expected, tolerance, actual])


func assert_vec_almost_eq(actual: Vector2, expected: Vector2, tolerance: float = 0.001, message: String = "") -> void:
	if actual.distance_to(expected) > tolerance:
		fail("%s expected %s ±%f, got %s" % [message, str(expected), tolerance, str(actual)])


## Waits [param count] physics ticks.
func physics_frames(count: int) -> void:
	for i: int in count:
		await tree.physics_frame
