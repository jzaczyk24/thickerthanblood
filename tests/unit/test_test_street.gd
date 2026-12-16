extends TestCase
## Smoke test for the placeholder level: it loads, wires the camera to the
## player and keeps the player inside the street bounds.

const StreetScene: PackedScene = preload("res://src/levels/test_street/test_street.tscn")


func test_level_wires_camera_to_player() -> void:
	var level: Node = StreetScene.instantiate()
	scratch.add_child(level)
	await tree.process_frame
	var player: Player = level.get_node("%Player")
	var camera: GameCamera = level.get_node("%GameCamera")
	assert_true(player != null, "player exists")
	assert_eq(camera.target, player, "camera target")
	assert_true(camera.is_current(), "camera is current")
	assert_eq(camera.limit_right, 1920, "camera right limit")
	assert_eq(camera.limit_bottom, 704, "camera bottom limit")


func test_camera_follows_player() -> void:
	var level: Node = StreetScene.instantiate()
	scratch.add_child(level)
	var player: Player = level.get_node("%Player")
	var camera: GameCamera = level.get_node("%GameCamera")
	Input.action_press(&"move_right")
	await physics_frames(45)
	await tree.process_frame
	assert_true(player.global_position.x > 360.0, "player moved")
	assert_true(camera.global_position.distance_to(player.global_position) < 1.0, "camera on target")


func test_world_edge_stops_player() -> void:
	var level: Node = StreetScene.instantiate()
	scratch.add_child(level)
	var player: Player = level.get_node("%Player")
	player.global_position = Vector2(60, 352)  # middle of the road
	await tree.physics_frame
	Input.action_press(&"move_left")
	await physics_frames(60)
	assert_true(player.global_position.x >= 0.0, "stayed inside left edge (x=%f)" % player.global_position.x)
	assert_true(player.global_position.x < 12.0, "reached left edge (x=%f)" % player.global_position.x)
