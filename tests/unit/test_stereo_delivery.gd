extends TestCase
## The stereo delivery from every side the loaded hand truck can reach
## Ettore's car (friends-and-family playtest: pushed against the trunk, the
## prompt only said "Check" and then to wheel the stereo over).

const P := preload("res://src/levels/prologue/prologue_scene.gd")
const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")

## Where Sergio stands and which way he pushes, for each side of the car.
## The trunk end is the west one; the street side is south of the car.
const APPROACHES: Array = [
	["trunk end, from the west", Vector2(590, 340), Vector2.RIGHT],
	["front end, from the east", Vector2(1020, 334), Vector2.LEFT],
	["street side, from the south", Vector2(800, 440), Vector2.UP],
	["street side at the trunk", Vector2(706, 440), Vector2.UP],
	["street corner, south-west", Vector2(630, 420), Vector2(1, -1)],
	["street corner, south-east", Vector2(960, 430), Vector2(-1, -1)],
]


func before_each() -> void:
	GameState.reset()
	Engine.time_scale = 4.0


func after_each() -> void:
	Engine.time_scale = 1.0
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _street_with_the_stereo() -> PrologueScene:
	for flag: StringName in [&"pro_alex_met", &"pro_hockey_done", &"pro_lou_met", &"pro_fridge_done",
			&"pro_seller_met", &"pro_stereo_loaded", &"pro_cart_at_seller", &"pro_back_down"]:
		GameState.set_flag(flag)
	GameState.set_flag(P.CART_FLAG, "pushed")
	GameState.set_flag(P.CARGO_FLAG, HandTruck.Cargo.STEREO)
	GameState.set_flag(&"pro_stage", &"errand")
	tree.change_scene_to_file("res://src/levels/prologue/street_1990.tscn")
	for i: int in 120:
		await tree.physics_frame
		var level: PrologueScene = tree.current_scene as PrologueScene
		if level != null and level.player != null and level.player.controls_enabled:
			return level
	return tree.current_scene as PrologueScene


## Holds the stick [param way] until [param done] or about four seconds.
func _push(level: PrologueScene, way: Vector2, done: Callable) -> void:
	for action: Array in [[&"move_right", way.x > 0.0], [&"move_left", way.x < 0.0],
			[&"move_down", way.y > 0.0], [&"move_up", way.y < 0.0]]:
		if action[1]:
			Input.action_press(action[0])
	for i: int in 240:
		await tree.physics_frame
		if done.call():
			break
	for action: StringName in [&"move_right", &"move_left", &"move_down", &"move_up"]:
		Input.action_release(action)
	await physics_frames(3)


func _prompt(level: PrologueScene) -> String:
	var target: Interactable = level.player.find_interact_target()
	return target.get_prompt_verb() if target != null and target.enabled else ""


func test_every_side_of_the_car_offers_to_load_the_stereo() -> void:
	for approach: Array in APPROACHES:
		GameState.reset()
		var level: PrologueScene = await _street_with_the_stereo()
		var walk: RefCounted = Walkthrough.new(tree)
		assert_true(level.cart.is_pushed(), "cart in hand")
		await walk.call(&"place", approach[1], (approach[2] as Vector2).normalized())
		await physics_frames(3)
		var loaded: Callable = func() -> bool: return GameState.is_flag_set(&"pro_speakers_in_car")
		# Until the car stops him, as a player would.
		await _push(level, approach[2], func() -> bool: return loaded.call() or _prompt(level) == "Load stereo")
		if _prompt(level) != "Load stereo":
			await _push(level, approach[2], loaded)
		if not loaded.call():
			assert_eq(_prompt(level), "Load stereo", "%s at %s" % [approach[0], level.player.global_position])
			await walk.call(&"press", &"interact")
			await physics_frames(3)
		assert_true(loaded.call(), "%s delivers" % approach[0])
		tree.current_scene.free()
		tree.current_scene = null
		await physics_frames(2)


func test_the_offer_and_the_delivery_share_one_condition() -> void:
	var level: PrologueScene = await _street_with_the_stereo()
	var walk: RefCounted = Walkthrough.new(tree)
	# Well away from the car: no offer, and nothing to deliver.
	await walk.call(&"place", Vector2(520, 340), Vector2.RIGHT)
	await physics_frames(3)
	assert_true(not level.call(&"can_load_car"))
	assert_true(_prompt(level) != "Load stereo")
	# Empty hand truck at the trunk: the trunk is itself again.
	level.cart.cargo = HandTruck.Cargo.EMPTY
	await walk.call(&"place", Vector2(650, 340), Vector2.RIGHT)
	await physics_frames(3)
	assert_true(not level.call(&"can_load_car"))
	assert_true(_prompt(level) != "Load stereo")
