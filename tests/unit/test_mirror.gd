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
	assert_vec_almost_eq(body.global_position, Vector2(524, 2.0 * mirror.plane_y - 268), 0.01, "as far in as he is out")
	var sprite: AnimatedSprite2D = player.get_node(^"%Sprite")
	assert_eq(body.texture, sprite.sprite_frames.get_frame_texture(&"idle_s", 0), "back to us, front in the glass")
	assert_true(not mirror.get_item().visible, "nothing carried")
	kitchen.carry("GOOD PLATES")
	player.unlock_controls(&"test")
	Input.action_press(&"move_left")
	await physics_frames(20)
	assert_eq(body.texture, sprite.sprite_frames.get_frame_texture(&"walk_w", sprite.frame), "same step")
	assert_true(mirror.get_item().visible, "the plates show too")
