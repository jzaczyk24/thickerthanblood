extends TestCase
## Drives the real player scene through the real input actions and physics.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	scratch.add_child(player)
	await tree.physics_frame


func _add_wall(rect: Rect2) -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	wall.position = rect.get_center()
	wall.add_child(shape)
	scratch.add_child(wall)


func test_starts_idle_facing_south() -> void:
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.get_facing_index(), Direction8.SOUTH)


func test_cardinal_movement_uses_move_speed() -> void:
	Input.action_press(&"move_right")
	await physics_frames(2)
	assert_vec_almost_eq(player.velocity, Vector2.RIGHT * player.move_speed, 0.01)


func test_diagonal_speed_equals_cardinal_speed() -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await physics_frames(2)
	assert_almost_eq(player.velocity.length(), player.move_speed, 0.01, "diagonal speed")
	assert_eq(player.get_facing_index(), Direction8.SOUTH_EAST)


func test_moves_expected_distance() -> void:
	var start: Vector2 = player.global_position
	Input.action_press(&"move_left")
	await physics_frames(60)
	var travelled: float = start.x - player.global_position.x
	# 60 ticks at 60 Hz is one second, give or take a tick of latency.
	assert_almost_eq(travelled, player.move_speed, player.move_speed / 30.0, "distance in 1s")


func test_partial_analog_input_moves_at_full_speed() -> void:
	Input.action_press(&"move_right", 0.6)
	Input.action_press(&"move_up", 0.5)
	await physics_frames(2)
	assert_almost_eq(player.velocity.length(), player.move_speed, 0.01, "speed")
	assert_eq(player.get_facing_index(), Direction8.NORTH_EAST)


func test_facing_is_kept_after_release() -> void:
	Input.action_press(&"move_left")
	await physics_frames(2)
	Input.action_release(&"move_left")
	await physics_frames(2)
	assert_eq(player.velocity, Vector2.ZERO, "stopped")
	assert_eq(player.get_facing_index(), Direction8.WEST, "still facing west")


func test_wall_blocks_movement() -> void:
	_add_wall(Rect2(80, -100, 32, 200))
	Input.action_press(&"move_right")
	await physics_frames(90)
	var x: float = player.global_position.x
	assert_true(x > 40.0, "player moved toward wall (x=%f)" % x)
	# Feet circle radius 10: the centre must stop at or before the wall's left face.
	assert_true(x <= 80.0 - 10.0 + 0.5, "player passed into wall (x=%f)" % x)


func test_slides_along_wall_on_diagonal() -> void:
	_add_wall(Rect2(40, -400, 32, 800))
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await physics_frames(60)
	assert_true(player.global_position.x <= 30.5, "blocked on x")
	assert_true(player.global_position.y > 60.0, "kept sliding on y (y=%f)" % player.global_position.y)
