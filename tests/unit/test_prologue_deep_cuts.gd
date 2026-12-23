extends TestCase
## The prologue's newer beats (STORY_BIBLE.md, TTB-Playable-Prologue.md,
## QUEENS_DEEP_CUTS.md): Dad's boxing lesson, the Gloria Pizza plate and the
## JHS 914 gym shirt, the street hockey game ("CAR!", the goal moved
## together, "GAME ON!"), the framing kept for 2002, what the prologue
## remembers, and the late-game His Father's Hands memory.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")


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


func _go(path: String, stage: StringName, spawn: StringName = &"") -> void:
	GameState.set_flag(P.STAGE_FLAG, String(stage))
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)


func _await_scene(path: String) -> Node:
	for i: int in 120:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _check(walk: RefCounted) -> void:
	for message: String in walk.get(&"failures"):
		fail(message)


# ---- 1990 kitchen -----------------------------------------------------------------

func test_kitchen_has_the_plate_and_the_gym_shirt() -> void:
	_go(P.MORALES_HOUSE, &"")
	var level: PrologueScene = await _await_scene(P.MORALES_HOUSE)
	assert_eq((level.get_node(^"%GloriaPlate") as StoryProp).label_text, "GLORIA PIZZA PLATE")
	assert_true("JHS 914" in (level.get_node(^"%GymShirt") as StoryProp).label_text)
	assert_true("MORALES" in (level.get_node(^"%GymShirt") as StoryProp).label_text)
	assert_true(PrologueMemory.recall(PrologueMemory.GLORIA_PLATE, false))
	assert_eq(PrologueMemory.recall(PrologueMemory.GYM_SHIRT), "morales_kitchen")
	# Polish pass: the kitchen is discovered, not captioned.
	assert_true(level.interact_prompt != null, "the level made its interact prompt")
	for prop_name: String in ["Coffee", "GloriaPlate", "GymShirt"]:
		var label: Label = level.get_node(NodePath("%" + prop_name)).get_node(^"DebugLabel")
		assert_true(not (label.is_visible_in_tree()), "%s has no floating label" % prop_name)
	for node: Node in level.find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree() and node.get_parent() is StoryProp:
			fail("visible prop label: %s" % (node as Label).text)


func test_boxing_lesson_sails_past_then_lands() -> void:
	GameState.set_flag(&"pro_dad_asked")
	GameState.set_flag(&"pro_board_carried")
	GameState.set_flag(&"pro_hand_truck_asked")
	_go(P.MORALES_HOUSE, &"")
	await _await_scene(P.MORALES_HOUSE)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	await walk.call(&"lesson")
	_check(walk)
	var level: PrologueScene = tree.current_scene
	assert_eq(level.get(&"lesson_tries"), 2, "the first right sails past, the second lands")
	assert_true(GameState.is_flag_set(&"pro_lesson_done"))
	assert_eq(PrologueMemory.recall(PrologueMemory.LESSON), 2)
	assert_eq((level.get_node(^"%Coffee") as StoryProp).label_text, "COFFEE (READY)")
	assert_true(level.player.controls_enabled)
	assert_eq(level.get(&"drill"), null, "palms down")


func test_lesson_ignores_wrong_presses() -> void:
	var drill := PalmDrill.make(scratch, Vector2.ZERO, [PalmDrill.LEFT, PalmDrill.RIGHT] as Array[StringName])
	var done := [false]
	var run := func() -> void:
		await drill.expect(0)
		await drill.expect(1)
		done[0] = true
	run.call()
	for action: StringName in [&"move_right", &"move_left", &"move_left", &"move_right"]:
		Input.action_press(action)
		await physics_frames(2)
		Input.action_release(action)
		await physics_frames(12)
	assert_true(done[0], "finished")
	assert_eq(drill.presses_seen, [PalmDrill.LEFT, PalmDrill.RIGHT] as Array[StringName], "wrong ones ignored")


# ---- street hockey -------------------------------------------------------------------

func test_framing_reference_holds_the_shot() -> void:
	var view: Rect2 = FRAMING.view_rect()
	assert_true(view.has_point(FRAMING.landmark()), "the bakery door is in view")
	assert_true(view.has_point(FRAMING.goal_play()) and view.has_point(FRAMING.goal_curb()))
	var lane_y: float = FRAMING.curb_anchor.y + FRAMING.car_lane_offset_y
	assert_true(FRAMING.goal_play().y > lane_y - 50.0, "the goal in play is in the car's way")
	assert_true(FRAMING.goal_curb().y < lane_y - 60.0, "at the curb it's clear of a 60 px car")
	var moved: Vector2 = Vector2(2000, 900)
	assert_vec_almost_eq(FRAMING.camera_center(moved) - moved, FRAMING.camera_center() - FRAMING.curb_anchor,
			0.01, "the same shot from any curb")


func test_hockey_lines_as_written() -> void:
	var script: DialogueScript = DialogueScript.load_file("res://data/dialogue/prologue_2_street_hockey.txt")
	assert_true(script.is_valid())
	assert_eq(script.sections[&"start"][0]["text"], "CAR!")
	assert_eq(script.sections[&"game_on"][0]["text"], "GAME ON!")


func _street_with_alex() -> PrologueScene:
	GameState.set_flag(&"pro_alex_met")
	_go(P.STREET, &"street", &"morales_front")
	var level: PrologueScene = await _await_scene(P.STREET)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	return level


func test_street_hockey_car_game_on() -> void:
	var level: PrologueScene = await _street_with_alex()
	# Lou waits until the boys have had their shift.
	level.call(&"_talk_to_lou")
	assert_true(not GameState.is_flag_set(&"pro_lou_met"))
	var walk: RefCounted = Walkthrough.new(tree)
	var seen := {}
	walk.set(&"on_beat", func(beat: String) -> void:
		if beat == "2_car":
			seen["camera"] = level.camera.get_screen_center_position()
			seen["goal"] = (level.get_node(^"%Goal") as Node2D).global_position
		elif beat == "2_goal_at_the_curb":
			seen["curb"] = (level.get_node(^"%Goal") as Node2D).global_position
			seen["alex"] = level.alex.global_position)
	await walk.call(&"street_hockey", {})
	_check(walk)
	assert_true(level.get(&"goals") >= 1, "scored")
	assert_vec_almost_eq(seen.get("camera", Vector2.ZERO), FRAMING.camera_center(), 1.0, "the reference shot")
	assert_vec_almost_eq(seen.get("goal", Vector2.ZERO), FRAMING.goal_play(), 0.5)
	assert_vec_almost_eq(seen.get("curb", Vector2.ZERO), FRAMING.goal_curb(), 0.5, "dragged to the curb")
	assert_almost_eq(seen.get("alex", Vector2.ZERO).y, FRAMING.goal_curb().y + 8.0, 1.0, "Alex came along on his post")
	assert_vec_almost_eq((level.get_node(^"%Goal") as Node2D).global_position, FRAMING.goal_play(), 0.5, "and back")
	var lines: PackedStringArray = walk.get(&"transcript")
	assert_true(lines.has("Kid: CAR!") and lines.has("Kid: GAME ON!"), ", ".join(lines))
	assert_true(lines.find("Kid: CAR!") < lines.find("Kid: GAME ON!"))
	assert_true(GameState.is_flag_set(&"pro_hockey_done"))
	assert_true(PrologueMemory.recall(PrologueMemory.STREET_HOCKEY, false))
	assert_true(not (level.get_node(^"%PassingCar") as Node2D).visible, "the car cleared")
	assert_true(level.camera.target == level.player, "the camera goes back to Sergio")


func test_goal_moves_only_with_both_on_it() -> void:
	var level: PrologueScene = await _street_with_alex()
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"street_hockey", {"hockey_goal": false, "stop_at_car": true})
	var goal: Node2D = level.get_node(^"%Goal")
	assert_eq(int(level.get(&"hockey")), 2, "the car is waiting")
	# Pressing up without holding a post moves nothing.
	await walk.call(&"hold", &"move_up", func() -> bool: return false, 40)
	assert_vec_almost_eq(goal.global_position, FRAMING.goal_play(), 0.5)


func test_after_the_game_the_kids_keep_playing() -> void:
	GameState.set_flag(&"pro_hockey_done")
	var level: PrologueScene = await _street_with_alex()
	assert_eq(int(level.get(&"hockey")), 6)
	assert_true(not (level.get_node(^"%HockeyZone") as StoryZone).enabled)
	assert_true((level.get_node(^"%StickKid") as Npc).visible)


# ---- what the prologue remembers ---------------------------------------------------------

func test_memory_captures_the_prologue() -> void:
	GameState.set_flag(&"pro_turned_up")
	GameState.set_flag(&"pro_tape", "cash_only")
	GameState.set_flag(&"pro_ride_wait")
	PrologueMemory.record(PrologueMemory.HAND_TRUCK, "ettore_trunk")
	PrologueMemory.capture()
	assert_eq(PrologueMemory.recall(PrologueMemory.STEREO), "alex_room")
	assert_eq(PrologueMemory.recall(PrologueMemory.LAST_TAPE), "cash_only")
	assert_eq(PrologueMemory.recall(PrologueMemory.GOOD_TAPE), "left")
	assert_eq(PrologueMemory.recall(PrologueMemory.RIDE), "wait")
	assert_eq(PrologueMemory.recall(PrologueMemory.HAND_TRUCK), "ettore_trunk")
	assert_eq(PrologueMemory.recall(PrologueMemory.LESSON), 0, "skipped")
	GameState.reset()
	for key: StringName in PrologueMemory.ALL:
		assert_true(not GameState.is_flag_set(key), "New Game clears %s" % key)


# ---- His Father's Hands --------------------------------------------------------------------

func test_memory_unlock_conditions() -> void:
	assert_eq(FathersHandsMemory.why_locked(), "Finish Sergio's personal story.")
	GameState.set_flag(FathersHandsMemory.STORY_FLAG)
	assert_true(FathersHandsMemory.why_locked().begins_with("Master every neighborhood discipline (0 of 6)"))
	var trees: Array[TrainingData] = Progression.get_training()
	for i: int in trees.size() - 1:
		GameState.progression.add_training(trees[i].id, trees[i].steps)
	assert_true(not FathersHandsMemory.is_available(), "five of six isn't enough")
	GameState.progression.add_training(trees[-1].id, trees[-1].steps)
	assert_true(FathersHandsMemory.is_available())
	GameState.set_flag(FathersHandsMemory.SEEN_FLAG)
	assert_eq(FathersHandsMemory.why_locked(), "Already remembered.")


func test_locked_visit_is_only_a_kitchen() -> void:
	FathersHandsMemory.visit(tree)
	var level: PrologueScene = await _await_scene(FathersHandsMemory.SCENE)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	await walk.call(&"place", FathersHandsMemory.FATHER_SPOT)
	await physics_frames(30)
	assert_eq(level.get(&"phase"), "kitchen")
	assert_true(level.player.controls_enabled)
	assert_true(not GameState.is_flag_set(GameStateNode.FATHERS_HANDS_FLAG))


func test_fathers_hands_memory_plays_and_unlocks() -> void:
	GameState.set_flag(FathersHandsMemory.STORY_FLAG)
	for t: TrainingData in Progression.get_training():
		GameState.progression.add_training(t.id, t.steps)
	FathersHandsMemory.visit(tree)
	var level: PrologueScene = await _await_scene(FathersHandsMemory.SCENE)
	assert_true(not level.teen_cast, "adult Sergio in 2002")
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	await walk.call(&"place", FathersHandsMemory.FATHER_SPOT + Vector2(-30, 0))
	await walk.call(&"place", FathersHandsMemory.FATHER_SPOT)
	await walk.call(&"until_talking", 30.0)
	assert_eq(level.get(&"phase"), "memory")
	await walk.call(&"talk")
	# Hold out a hand. Let the player take it.
	await physics_frames(20)
	assert_true(not GameState.is_flag_set(GameStateNode.FATHERS_HANDS_FLAG), "waits for the hand")
	await walk.call(&"press", &"interact")
	for i: int in 400:
		if level.get(&"drill") != null:
			break
		await tree.physics_frame
	assert_eq(level.get(&"phase"), "catches", "back in the kitchen, from his father's side")
	await physics_frames(20)
	for action: StringName in [&"move_right", &"move_right", &"move_left"]:
		await walk.call(&"press", action)
		await physics_frames(16)
	await walk.call(&"until_free", 20.0)
	_check(walk)
	assert_eq(level.get(&"phase"), "done")
	assert_true(GameState.is_flag_set(GameStateNode.FATHERS_HANDS_FLAG))
	assert_true(GameState.player.fathers_hands, "the weapon slot reads His Father's Hands")
	var lines: PackedStringArray = walk.get(&"transcript")
	assert_eq(lines, PackedStringArray(["Father: You know what these are for?", "Sergio: Fighting.",
			"Father: Sometimes. What else?", "Sergio: I don’t know.", "Father: Helping somebody back up."]))
	assert_true(not FathersHandsMemory.is_available(), "once")


func test_weapon_slot_reveal_once() -> void:
	GameState.set_flag(GameStateNode.FATHERS_HANDS_FLAG)
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	menu.open()
	menu.slot = EquipmentData.Slot.WEAPON
	menu.call(&"_show_slot")
	assert_eq(menu.get_message(), "He taught you more than you realized.")
	menu.set_message("")
	menu.call(&"_show_slot")
	assert_eq(menu.get_message(), "", "only the first time")
