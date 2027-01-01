extends TestCase
## The Flushing club interior (source/art/transit02, item 4): the painted room
## over the same 448x320 world, the bar moved to its painted counter, the
## dance floor open and the bouncer in reach.

const CLUB: String = "res://src/levels/queens/flushing_club.tscn"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func test_the_club_room() -> void:
	GameState.set_location(CLUB, &"entrance")
	tree.change_scene_to_file(CLUB)
	for i: int in 180:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == CLUB \
				and tree.current_scene.is_node_ready():
			break
	await physics_frames(3)
	var level: Level = tree.current_scene as Level
	assert_eq(level.music_cue, &"cash_only")
	assert_eq((level.get_node(^"Club") as Sprite2D).position, Vector2(-96, -40))
	assert_eq((level.get_node(^"World/Bouncer") as Node2D).position, Vector2(96, 224))
	assert_true(level.get_node_or_null(^"World/DanceFloor") == null)
	assert_eq([level.camera.limit_left, level.camera.limit_top, level.camera.limit_right, level.camera.limit_bottom],
			[-96, -40, 544, 320])
	var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
	var free := func(at: Vector2) -> bool:
		var probe := PhysicsShapeQueryParameters2D.new()
		var feet := CircleShape2D.new()
		feet.radius = 9.5
		probe.shape = feet
		probe.transform = Transform2D(0.0, at + Vector2(0, -8))
		probe.collision_mask = level.player.collision_mask
		probe.exclude = [level.player.get_rid()]
		return space.intersect_shape(probe, 1).is_empty()
	assert_true(not free.call(Vector2(90, 150)), "the painted bar")
	assert_true(not free.call(Vector2(300, 118)), "the stage")
	for at: Vector2 in [Vector2(288, 160), Vector2(160, 196), Vector2(224, 240), Vector2(224, 288),
			Vector2(96, 196), Vector2(130, 224), Vector2(200, 140)]:
		assert_true(free.call(at), "%s is open" % at)
