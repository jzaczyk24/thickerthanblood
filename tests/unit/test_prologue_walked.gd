extends TestCase
## The prologue played on foot (QA pass, 2026-12-20): every approach walked
## with held move actions along a planned route (tests/support/walker.gd),
## nothing placed, so an object nobody can reach, a door that opens early or
## a beat that strands the player shows up here. See docs/QA_PLAYTHROUGH.md.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const Walker := preload("res://tests/support/walker.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")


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


func _new_game() -> void:
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	for i: int in 30:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	(tree.current_scene as TitleScreen).choose(0)


func _go(path: String, spawn: StringName = &"") -> PrologueScene:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	var walk: RefCounted = Walkthrough.new(tree)
	if not await walk.call(&"arrive", path):
		fail("never got control in %s" % path)
		return null
	await walk.call(&"settle")
	return tree.current_scene as PrologueScene


func _zone_center(level: Node, zone_name: String) -> Vector2:
	var zone: Area2D = level.get_node("%" + zone_name)
	for child: Node in zone.get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null:
			return shape.global_position + shape.shape.get_rect().get_center()
	return zone.global_position


func _pro_flags() -> PackedStringArray:
	var flags: PackedStringArray = []
	for key: Variant in GameState._flags.keys():
		if String(key).begins_with("pro_"):
			flags.append("%s=%s" % [key, GameState._flags[key]])
	flags.sort()
	return flags


func test_whole_prologue_walked_on_foot() -> void:
	# Real time: at 4x a held step covers 4x the ground per physics frame,
	# so the precise approaches (the wire, the tape deck) overshoot.
	Engine.time_scale = 1.0
	await _new_game()
	var walk: RefCounted = Walkthrough.new(tree)
	walk.set(&"walking", true)
	await walk.call(&"run", {"ride": "come_up", "take_tape": true, "exit": "stay"})
	for message: String in walk.get(&"failures"):
		fail(message)
	assert_eq((walk.get(&"walk_misses") as PackedStringArray).size(), 0, "every approach made on foot")
	assert_true(float(walk.call(&"distance_walked")) > 3000.0, "actually walked (%d px)" % walk.call(&"distance_walked"))
	assert_true(GameState.is_flag_set(&"pro_complete"))
	for i: int in 400:
		if tree.current_scene != null and tree.current_scene.scene_file_path == GameState.FIRST_LEVEL:
			break
		await tree.process_frame
	assert_eq(tree.current_scene.scene_file_path if tree.current_scene else "", GameState.FIRST_LEVEL, "out onto 150th Street, 2002")


## The kitchen's front door is the way out only once Mom has said where the
## hand truck is: walking down there first does nothing.
func test_kitchen_front_door_waits_for_the_errand() -> void:
	var level: PrologueScene = await _go(P.MORALES_HOUSE)
	if level == null:
		return
	var before: PackedStringArray = _pro_flags()
	var walker: RefCounted = Walker.new(tree)
	var door: Vector2 = _zone_center(level, "FrontDoorZone")
	await walker.call(&"walk_to", level.player, door + Vector2(0, -6))
	await walker.call(&"face", level.player, Vector2.DOWN)
	Input.action_press(&"move_down")
	await physics_frames(30)
	Input.action_release(&"move_down")
	await physics_frames(10)
	assert_eq(tree.current_scene.scene_file_path, P.MORALES_HOUSE, "still in the kitchen")
	# Walking past the yard asks for help (that's the first beat), nothing else.
	for flag: String in _pro_flags():
		if not before.has(flag) and not flag.begins_with("pro_dad_asked"):
			fail("walking to the front door set %s" % flag)


## On the street after the hockey game, before Lou: his door and Ettore's
## car can't be used out of order. The bakery is open any time (an optional
## stop): in and back out changes nothing.
func test_street_doors_wait_their_turn() -> void:
	GameState.set_flag(&"pro_dad_asked")
	GameState.set_flag(&"pro_board_carried")
	GameState.set_flag(&"pro_hand_truck_asked")
	GameState.set_flag(&"pro_garage_checked")
	GameState.set_flag(&"pro_mom_hint")
	GameState.set_flag(&"pro_alex_met")
	GameState.set_flag(&"pro_hockey_done")
	var level: PrologueScene = await _go(P.STREET, &"morales_front")
	if level == null:
		return
	var walker: RefCounted = Walker.new(tree)
	for zone_name: String in ["LouDoorZone", "CarZone"]:
		var before: PackedStringArray = _pro_flags()
		var why: String = await walker.call(&"walk_to", level.player, _zone_center(level, zone_name))
		await physics_frames(20)
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"settle", 10.0)
		assert_eq(tree.current_scene.scene_file_path, P.STREET, "%s didn't lead anywhere yet (%s)" % [zone_name, why])
		for flag: String in _pro_flags():
			if not before.has(flag):
				fail("walking into %s before Lou set %s" % [zone_name, flag])
	# The bakery: in, and straight back out.
	var story: PackedStringArray = _story_flags()
	await walker.call(&"walk_to", level.player, _zone_center(level, "BakeryDoorZone"))
	var bakery: PrologueScene = null
	for i: int in 200:
		await tree.physics_frame
		bakery = tree.current_scene as PrologueScene
		if bakery != null and bakery.scene_file_path == P.BAKERY and bakery.is_node_ready() and bakery.player.controls_enabled:
			break
	assert_eq(tree.current_scene.scene_file_path, P.BAKERY, "the bakery is open")
	await walker.call(&"walk_to", bakery.player, _zone_center(bakery, "DoorZone"))
	var back: Walkthrough = Walkthrough.new(tree)
	assert_true(await back.arrive(P.STREET), "and back out onto the street")
	assert_eq(_story_flags(), story, "a look inside changes nothing")
	assert_true(not GameState.is_flag_set(&"pro_lou_met"))
	assert_true(not GameState.is_flag_set(&"pro_fridge_done"))


## pro_* flags except the stage marker, which every room change rewrites.
func _story_flags() -> PackedStringArray:
	var flags: PackedStringArray = _pro_flags()
	var out: PackedStringArray = []
	for flag: String in flags:
		if not flag.begins_with("pro_stage=") and not flag.begins_with("pro_cart"):
			out.append(flag)
	return out
