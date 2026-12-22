extends TestCase
## Whitestone playtest 01 (2026-12-21): the 1990 errand has to be legible.
## The regression cases from James's brief, outside the scripted route: the
## game finishes itself, the wrong target answers, the fence holds, the walk
## home works, and the camera never cuts.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")
## The painted back edge of the sidewalk.
const BACK_EDGE: float = 224.0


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


func _street(flags: Array[StringName] = [&"pro_alex_met"], spawn: StringName = &"morales_front") -> PrologueScene:
	for flag: StringName in flags:
		GameState.set_flag(flag)
	GameState.set_flag(P.STAGE_FLAG, "street")
	GameState.set_location(P.STREET, spawn)
	tree.change_scene_to_file(P.STREET)
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == P.STREET and tree.current_scene.is_node_ready():
			break
	await physics_frames(2)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	return tree.current_scene as PrologueScene


func _after_hockey(extra: Array[StringName] = []) -> PrologueScene:
	var flags: Array[StringName] = [&"pro_alex_met", &"pro_hockey_done", &"pro_goal_back"]
	flags.append_array(extra)
	return await _street(flags)


func _press(actions: Array[StringName], frames: int) -> void:
	for action: StringName in actions:
		Input.action_press(action)
	await physics_frames(frames)
	for action: StringName in actions:
		Input.action_release(action)
	await physics_frames(2)


func test_a_save_from_before_the_handoff_completes_once() -> void:
	var level: PrologueScene = await _street([&"pro_alex_met", &"pro_hockey_sticks", &"pro_goal_back"])
	assert_true(GameState.is_flag_set(&"pro_hockey_done"), "no hidden second conversation")
	assert_true(PrologueMemory.recall(PrologueMemory.STREET_HOCKEY, false))
	assert_eq(int(level.get(&"hockey")), 6)
	assert_true(level.camera.target == level.player, "camera on Sergio")
	assert_true(not level.is_locked())


func test_a_half_played_shift_starts_again() -> void:
	GameState.set_flag(&"pro_hockey_sticks")
	var level: PrologueScene = await _street([&"pro_alex_met"], &"bakery_front")
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	assert_eq(int(level.get(&"hockey")), 1, "playing, not stranded past the zone")
	# Running off stays in the shot.
	await _press([&"move_right"], 240)
	assert_true(FRAMING.view_rect().has_point(level.player.global_position), "visible at %s" % level.player.global_position)


func test_an_idle_player_gets_the_car_and_the_cue() -> void:
	var level: PrologueScene = await _street([&"pro_alex_met"])
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"place", Vector2(305, 280), Vector2.RIGHT)
	await walk.call(&"settle")
	assert_eq(int(level.get(&"hockey")), 1)
	assert_true(await walk.call(&"until_talking", 30.0), "CAR! with no input at all")
	var car: StoryProp = level.get_node(^"%PassingCar")
	await physics_frames(40)
	assert_true(car.visible and FRAMING.view_rect().has_point(car.global_position), "the car is in the shot")
	await walk.call(&"settle")
	assert_true(level.hint.get_text().contains("Grab post"), level.hint.get_text())
	# Take a post, pull part way, let go, back down, up again.
	await walk.call(&"use_prop", walk.call(&"node", "PostEast"), Vector2.UP)
	await physics_frames(60)
	assert_eq(int(level.get(&"hockey")), 3, "dragging")
	assert_true(level.hint.get_text().contains("Hold ↑"), level.hint.get_text())
	var goal: Node2D = level.get_node(^"%Goal")
	await _press([&"move_up"], 20)
	var part: float = goal.global_position.y
	await physics_frames(30)
	assert_eq(goal.global_position.y, part, "stays put with the stick let go")
	await _press([&"move_down"], 10)
	assert_true(goal.global_position.y > part, "and can be reversed")
	await walk.call(&"hold", &"move_up", func() -> bool: return int(level.get(&"hockey")) != 3, 600)
	assert_eq(level.hint.get_text(), "", "the hint goes with the step")
	assert_true(car.art_sprite.scale.x > 1.0)


func test_lou_and_the_loaded_cart_are_one_conversation() -> void:
	for first: String in ["cart", "lou"]:
		GameState.reset()
		var level: PrologueScene = await _after_hockey()
		var walk: RefCounted = Walkthrough.new(tree)
		var cart: HandTruck = level.cart
		if first == "cart":
			await walk.call(&"use_cart", cart)
		else:
			await walk.call(&"use_npc", level.get_node(^"%Lou"), Vector2.DOWN)
		assert_true(await walk.call(&"until_talking", 5.0), "%s first: Lou speaks" % first)
		assert_true(not cart.is_pushed(), "the press that starts it doesn't take the cart")
		await walk.call(&"settle")
		assert_true(GameState.is_flag_set(&"pro_lou_met"))
		assert_true(not cart.is_pushed(), "nor does the press that ends it")
		var lines: PackedStringArray = walk.get(&"transcript")
		assert_eq(lines.count("Alex: Look me in the eye before you say it."), 1)
		# Lou again: a pointer, not the conversation again.
		await walk.call(&"use_npc", level.get_node(^"%Lou"), Vector2.DOWN)
		await physics_frames(5)
		assert_true(not level.dialogue_box.is_open(), "no repeat")
		assert_true(level.hint.get_text().contains("grab it"), level.hint.get_text())
		await walk.call(&"go_to", cart.global_position + Vector2(0, 28), Vector2.UP)
		level.interact_prompt.refresh()
		assert_true(level.interact_prompt.get_text().ends_with("Grab hand truck"), level.interact_prompt.get_text())
		await walk.call(&"use_cart", cart)
		assert_true(cart.is_pushed(), "%s first: usable cart" % first)
		tree.current_scene.free()
		tree.current_scene = null
		await physics_frames(2)


func test_the_fence_holds_under_diagonal_pressure() -> void:
	var level: PrologueScene = await _after_hockey()
	var walk: RefCounted = Walkthrough.new(tree)
	var player: Player = level.player
	var highest: float = INF
	var x: float = 16.0
	while x < 1600.0:
		# The bakery's own door lets him in; that's not the fence.
		if x > 780.0 and x < 884.0:
			x += 48.0
			continue
		for side: StringName in [&"move_left", &"move_right"]:
			player.global_position = Vector2(x, 250)
			player.reset_physics_interpolation()
			await _press([&"move_up", side], 24)
			highest = minf(highest, player.global_position.y)
			assert_true(level.alex.global_position.y >= BACK_EDGE - 1.0, "Alex at %s" % level.alex.global_position)
		x += 48.0
	assert_true(highest >= BACK_EDGE, "nobody gets past the back edge (reached y %.1f)" % highest)
	_check_walk(walk)


func test_walking_home_and_trying_the_door() -> void:
	var level: PrologueScene = await _after_hockey()
	var walk: RefCounted = Walkthrough.new(tree)
	var player: Player = level.player
	await walk.call(&"place", Vector2(450, 280))
	await physics_frames(4)
	# All the way home on foot: no cut, no jump.
	var last: Vector2 = level.camera.get_screen_center_position()
	var biggest: float = 0.0
	Input.action_press(&"move_left")
	for i: int in 600:
		await tree.physics_frame
		var now: Vector2 = level.camera.get_screen_center_position()
		biggest = maxf(biggest, now.distance_to(last))
		last = now
		if player.global_position.x <= 168.0:
			break
	Input.action_release(&"move_left")
	assert_true(player.global_position.x <= 172.0, "got home (%s)" % player.global_position)
	assert_true(biggest < 24.0, "no camera jump (%.1f px in a frame)" % biggest)
	assert_eq(int(level.get(&"hockey")), 6, "no repeated shift")
	assert_true(not level.dialogue_box.is_open(), "walking past the door says nothing")
	Input.action_press(&"move_up")
	assert_true(await walk.call(&"until_talking", 5.0), "trying the door")
	var at: Vector2 = player.global_position
	await walk.call(&"talk")
	await physics_frames(40)
	assert_true(not level.dialogue_box.is_open(), "once, though the stick is still held")
	Input.action_release(&"move_up")
	assert_vec_almost_eq(player.global_position, at, 2.0, "left where he is")
	assert_eq((walk.get(&"transcript") as PackedStringArray).count("Sergio: Nah, I gotta go pick up the stereo."), 1)


func test_wrong_targets_answer_and_the_seller_takes_the_cart() -> void:
	GameState.set_flag(P.CART_FLAG, "lou_stoop")
	var level: PrologueScene = await _after_hockey([&"pro_lou_met", &"pro_fridge_done", &"pro_back_down"])
	var walk: RefCounted = Walkthrough.new(tree)
	# The stereo before the cart, and the car before there's anything to do.
	await walk.call(&"use_prop", walk.call(&"node", "Stereo"), Vector2.DOWN)
	assert_true(level.hint.get_text().contains("Set the hand truck down"), level.hint.get_text())
	var cart: HandTruck = level.cart
	await walk.call(&"use_cart", cart)
	assert_true(cart.is_pushed())
	# Walk up to the seller with the cart in the spot and just talk to him.
	await walk.call(&"place", Vector2(1268, 290), Vector2.UP)
	await physics_frames(3)
	var seller: Npc = level.get_node(^"%Seller")
	assert_true((level.get_node(^"SpotMarker") as StageMarker).visible, "the empty spot shows")
	seller.talk_to(level.player)
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_cart_at_seller"), "talking to him set it down")
	assert_true(not cart.is_pushed())
	await walk.call(&"use_prop", walk.call(&"node", "Stereo"), Vector2.DOWN)
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_stereo_loaded"))
	await walk.call(&"use_cart", cart)
	assert_true(cart.is_pushed() and cart.cargo == HandTruck.Cargo.STEREO)
	_check_walk(walk)


func test_stick_drift_does_not_hold_the_landing() -> void:
	GameState.set_flag(&"pro_alex_met")
	var level: PrologueScene = await _after_hockey()
	# The dead zone is 0.25, measured on the stick as a whole.
	for axis: JoyAxis in [JOY_AXIS_LEFT_X]:
		var drift := InputEventJoypadMotion.new()
		drift.axis = axis
		drift.axis_value = 0.2
		Input.parse_input_event(drift)
	await physics_frames(3)
	assert_eq(level.player.read_move_input(), Vector2.ZERO, "drift inside the dead zone reads as let go")
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var rest := InputEventJoypadMotion.new()
		rest.axis = axis
		Input.parse_input_event(rest)


func test_hints_use_the_last_device() -> void:
	var level: PrologueScene = await _after_hockey()
	level.show_hint(&"post_first", 0.0)
	assert_true(level.hint.get_text().begins_with("E "), level.hint.get_text())
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_DPAD_LEFT
	button.pressed = false
	Input.parse_input_event(button)
	await physics_frames(3)
	assert_true(level.hint.get_text().begins_with("A "), level.hint.get_text())
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	Input.parse_input_event(key)
	await physics_frames(3)
	assert_true(level.hint.get_text().begins_with("E "), level.hint.get_text())


func _check_walk(walk: RefCounted) -> void:
	for message: String in walk.get(&"failures"):
		fail(message)


func _pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	Input.parse_input_event(event)


## Simulated controller events through the real input map: A to talk and
## grab, D-pad up to drag to the curb, left stick down to put the net back.
func test_the_goal_moves_with_a_controller() -> void:
	var level: PrologueScene = await _street([&"pro_alex_met"])
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"place", Vector2(305, 280), Vector2.RIGHT)
	await walk.call(&"settle")
	assert_true(await walk.call(&"until_talking", 30.0), "CAR!")
	await walk.call(&"settle")
	for leg: Array in [["PostWest", 2], ["PostEast", 5]]:
		var post: StoryProp = walk.call(&"node", leg[0])
		await walk.call(&"go_to", post.global_position + Vector2(0, -16), Vector2.DOWN)
		_pad(JOY_BUTTON_A, true)
		await physics_frames(3)
		_pad(JOY_BUTTON_A, false)
		await physics_frames(90)
		assert_eq(int(level.get(&"hockey")), 3, "A took the %s" % leg[0])
		assert_true(level.interact_prompt.using_gamepad)
		var up: bool = leg[0] == "PostWest"
		if up:
			_pad(JOY_BUTTON_DPAD_UP, true)
		else:
			_stick(1.0)
		for i: int in 600:
			await tree.physics_frame
			if int(level.get(&"hockey")) != 3:
				break
		if up:
			_pad(JOY_BUTTON_DPAD_UP, false)
		else:
			_stick(0.0)
		await physics_frames(3)
		assert_true(int(level.get(&"hockey")) != 3, "the drag finished")
		if up:
			assert_true(await walk.call(&"until_talking", 15.0), "GAME ON!")
			await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_hockey_done"))
