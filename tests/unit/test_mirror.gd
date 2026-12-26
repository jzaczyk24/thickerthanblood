extends TestCase
## Playtest 02: Sergio shows in the Malba kitchen mirror, clipped to the
## glass, with his facing, walk step and whatever he carries.

const P := preload("res://src/levels/prologue/prologue_scene.gd")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	Input.action_release(&"move_left")
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _kitchen() -> PrologueScene:
	GameState.set_flag(P.STAGE_FLAG, "2002")
	GameState.set_location(P.MALBA_HOUSE, &"back_step")
	tree.change_scene_to_file(P.MALBA_HOUSE)
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene is PrologueScene and tree.current_scene.is_node_ready():
			break
	await physics_frames(10)
	return tree.current_scene as PrologueScene


func test_reflection_swaps_toward_and_away_but_not_left_and_right() -> void:
	assert_eq(MirrorReflection.reflect(Direction8.EAST), Direction8.EAST)
	assert_eq(MirrorReflection.reflect(Direction8.WEST), Direction8.WEST)
	assert_eq(MirrorReflection.reflect(Direction8.SOUTH), Direction8.NORTH)
	assert_eq(MirrorReflection.reflect(Direction8.NORTH_EAST), Direction8.SOUTH_EAST)
	assert_eq(MirrorReflection.reflect(Direction8.SOUTH_WEST), Direction8.NORTH_WEST)


func test_reflection_follows_position_facing_step_and_load() -> void:
	var kitchen: PrologueScene = await _kitchen()
	var mirror: MirrorReflection = kitchen.get_node(^"Ground/Reflection")
	var player: Player = kitchen.player
	assert_true(mirror.clip_contents, "clipped to the glass")
	assert_eq(mirror.find_children("*", "CollisionObject2D", true, false).size(), 0, "nothing to bump into")
	player.lock_controls(&"test")
	player.global_position = Vector2(524, 268)
	player.facing = Vector2.UP
	await physics_frames(2)
	var body: Sprite2D = mirror.get_body()
	assert_vec_almost_eq(body.global_position, mirror.image_of(Vector2(524, 268)), 0.01, "standing in the glass")
	var sprite: AnimatedSprite2D = player.get_node(^"%Sprite")
	assert_eq(body.texture, sprite.sprite_frames.get_frame_texture(&"idle_s", 0), "back to us, front in the glass")
	assert_true(not mirror.get_item().visible, "nothing carried")
	kitchen.carry("GOOD PLATES")
	player.unlock_controls(&"test")
	Input.action_press(&"move_left")
	await physics_frames(20)
	assert_eq(body.texture, sprite.sprite_frames.get_frame_texture(&"walk_w", sprite.frame), "same step")
	assert_true(mirror.get_item().visible, "the plates show too")


## His reflection's frame as drawn, in room coordinates.
func _frame_in_room(mirror: MirrorReflection) -> Rect2:
	var body: Sprite2D = mirror.get_body()
	var size: Vector2 = body.texture.get_size() * body.scale
	return Rect2(body.global_position + body.offset * body.scale - size / 2.0, size)


## Playtest 03: only his legs showed at the top of the glass. Near, middle and
## far, facing either way, feet and head are both in the frame, upright.
func test_he_is_whole_in_the_glass_from_near_to_far_and_at_both_edges() -> void:
	var kitchen: PrologueScene = await _kitchen()
	var mirror: MirrorReflection = kitchen.get_node(^"Ground/Reflection")
	var player: Player = kitchen.player
	var glass := Rect2(mirror.global_position, mirror.size)
	player.lock_controls(&"test")
	var last_feet: float = INF
	# As near as he can stand, then 44 and 89 px out into the room.
	for y: float in [mirror.near_feet_y, mirror.near_feet_y + 44.0, mirror.near_feet_y + 89.0]:
		for x: float in [glass.position.x, glass.get_center().x, glass.end.x]:
			for facing: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				player.global_position = Vector2(x, y)
				player.facing = facing
				await physics_frames(2)
				var frame: Rect2 = _frame_in_room(mirror)
				var where: String = "at %s facing %s: %s" % [player.global_position, facing, frame]
				assert_true(frame.intersects(glass), "seen " + where)
				assert_true(frame.end.y > glass.position.y + glass.size.y * 0.6 and frame.end.y <= glass.end.y + 1.0,
						"feet on the floor in the glass " + where)
				assert_true(frame.position.y >= glass.position.y, "head under the frame " + where)
				assert_true(mirror.get_body().scale.y > 0.0, "upright")
		assert_true(mirror.image_of(Vector2(0, y)).y < last_feet, "farther out, farther in")
		last_feet = mirror.image_of(Vector2(0, y)).y
	# Off to one side he leaves the glass whole, sideways.
	player.global_position = Vector2(glass.position.x - 80.0, 300)
	await physics_frames(2)
	assert_true(not _frame_in_room(mirror).intersects(glass), "gone")


func test_the_sneaker_gesture_and_alex_nearby_stay_in_step() -> void:
	var kitchen: PrologueScene = await _kitchen()
	var mirror: MirrorReflection = kitchen.get_node(^"Ground/Reflection")
	var player: Player = kitchen.player
	player.lock_controls(&"test")
	player.global_position = Vector2(520, 268)
	player.facing = Vector2.UP
	assert_true((kitchen.world_node("Alex") as Npc).visible, "Alex at the tie")
	var sprite: Node2D = player.get_node(^"%Sprite")
	await physics_frames(2)
	var still: Vector2 = mirror.get_body().position
	sprite.position = Vector2(1, -3)
	await physics_frames(2)
	assert_vec_almost_eq(mirror.get_body().position, still + Vector2(1, -3) * mirror.shrink_at(player.global_position),
			0.01, "the foot comes up in the glass too")
	assert_true(_frame_in_room(mirror).end.y <= mirror.global_position.y + mirror.size.y, "where it can be seen")
