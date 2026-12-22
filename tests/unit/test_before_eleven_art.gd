extends TestCase
## James's Before Eleven art pack wired into the prologue
## (assets/environment/prologue/before_eleven, tools/bake_before_eleven.gd).

const P := preload("res://src/levels/prologue/prologue_scene.gd")
const CAST: Array[String] = [
	"sergio_1990", "alex_1990", "dad", "mom", "ettore_1990", "ettore_2002", "lou", "baker", "seller",
]
const POSES: Array[String] = ["push", "carry", "seated", "reach_high", "hold_wire", "cradle", "reach_back"]


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func test_every_cast_sheet_has_eight_directions_and_the_poses() -> void:
	for cast_name: String in CAST:
		var frames: SpriteFrames = load(P.CAST_DIR + cast_name + "_frames.tres")
		for direction: int in 8:
			for moving: bool in [false, true]:
				var animation: StringName = DirectionalSprite.animation_name(direction, moving)
				assert_true(frames.has_animation(animation), "%s lacks %s" % [cast_name, animation])
		for pose: String in POSES:
			assert_true(frames.has_animation(StringName("pose_" + pose)), "%s lacks pose %s" % [cast_name, pose])
		assert_eq(frames.get_frame_texture(&"idle_s", 0).get_size(), Vector2(48, 64), cast_name)
		assert_eq(frames.get_frame_count(&"walk_e"), 4, cast_name)


func test_street_draws_the_painting_not_the_blockout() -> void:
	GameState.set_flag(P.STAGE_FLAG, "street")
	var street: Node = (load(P.STREET) as PackedScene).instantiate()
	tree.root.add_child(street)
	tree.current_scene = street
	await tree.process_frame
	assert_true(street.get_node(^"Ground/StreetArt") is Sprite2D, "street art missing")
	for child: Node in street.get_node(^"World").get_children():
		# The street hockey goal has no art yet (docs/PROLOGUE.md, missing art).
		if child is StoryProp and child.name != &"Goal":
			var prop: StoryProp = child
			var visual: ColorRect = prop.get_node(^"Visual")
			assert_true(not visual.visible or visual.color.a == 0.0, "%s still draws its block" % prop.name)
	var car: StoryProp = street.get_node(^"%Car")
	assert_true(car.art_sprite != null, "the sedan has no art")
	# Drawn at MapScale.VEHICLE about the old sedan's middle and wheel line.
	assert_vec_almost_eq(car.global_position + car.art_sprite.position, Vector2(684.2, 265), 0.1)


func test_lou_stands_beside_the_refrigerator() -> void:
	var street: Node = (load(P.STREET) as PackedScene).instantiate()
	var lou: Node2D = street.get_node(^"World/Lou")
	var cart: Node2D = street.get_node(^"World/HandTruck")
	assert_true(absf(lou.position.x - cart.position.x) >= 30.0, "Lou is behind the fridge")
	street.free()


func test_hand_truck_turns_with_the_push() -> void:
	assert_eq(HandTruck.view_for(Vector2.RIGHT), HandTruck.View.EAST)
	assert_eq(HandTruck.view_for(Vector2.LEFT), HandTruck.View.WEST)
	assert_eq(HandTruck.view_for(Vector2.UP), HandTruck.View.NORTH)
	assert_eq(HandTruck.view_for(Vector2.DOWN), HandTruck.View.SOUTH)
	assert_eq(HandTruck.view_for(Vector2(1, 1).normalized()), HandTruck.View.EAST)


func test_pose_holds_until_a_walk_unless_kept() -> void:
	var sprite := DirectionalSprite.new()
	sprite.sprite_frames = load(P.CAST_DIR + "alex_1990_frames.tres")
	tree.root.add_child(sprite)
	assert_true(sprite.set_pose(&"seated"))
	sprite.show_state(Direction8.SOUTH, false)
	assert_eq(sprite.animation, &"pose_seated")
	sprite.show_state(Direction8.SOUTH, true)
	assert_eq(sprite.animation, &"walk_s", "a walk ends the pose")
	assert_true(sprite.set_pose(&"push", true, true, true))
	sprite.show_state(Direction8.WEST, true)
	assert_eq(sprite.animation, &"pose_push")
	assert_true(sprite.flip_h, "west mirrors the east-facing pose")
	sprite.clear_pose()
	assert_true(not sprite.flip_h)
	assert_true(not sprite.set_pose(&"no_such_pose"))
	sprite.free()
