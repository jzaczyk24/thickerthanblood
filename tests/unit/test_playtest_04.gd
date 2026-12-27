extends TestCase
## Playtest 04: the way out of the Morales kitchen, Alex before a tape, the
## drawer line, the plates, the joke outside Jimmy's, and the party's faces in
## Whitestone.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")
const LIFE_STREET: String = GameStateNode.FIRST_LEVEL
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const QUEST_FLAG: StringName = &"quest_substory_01_pinche_gato"


func before_each() -> void:
	GameState.reset()
	MusicManager.stop(0.0)


func after_each() -> void:
	for action: StringName in [&"interact", &"move_up", &"move_down"]:
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _open(path: String, stage: StringName = &"", spawn: StringName = &"") -> Node:
	GameState.set_flag(P.STAGE_FLAG, String(stage))
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 600:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene
	fail("never reached %s" % path)
	return null


func _until(done: Callable, max_frames: int = 1200) -> bool:
	for i: int in max_frames:
		if done.call():
			return true
		await tree.physics_frame
	return false


func test_the_front_door_is_marked_once_mom_has_said_where_the_cart_is() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE)
	var door: ExitCue = level.get_node("%FrontDoor")
	var zone: StoryZone = level.get_node("%FrontDoorZone")
	assert_false(door.visible, "nothing to see before")
	assert_false(zone.enabled)
	var shape: CollisionShape2D = zone.get_node(^"Shape")
	var trigger := Rect2(zone.position + shape.shape.get_rect().position, shape.shape.get_rect().size)
	assert_true(trigger.encloses(door.mat_rect()), "the trigger is where the mat is")
	assert_true(trigger.size.x <= door.mat_rect().size.x, "and no wider than it")


func test_the_front_door_is_still_open_after_coming_back() -> void:
	for flag: StringName in [&"pro_board_carried", &"pro_dad_asked", &"pro_hand_truck_asked", &"pro_garage_checked", &"pro_mom_hint"]:
		GameState.set_flag(flag)
	var level: PrologueScene = await _open(P.MORALES_HOUSE)
	var door: ExitCue = level.get_node("%FrontDoor")
	assert_true(door.visible)
	assert_true((level.get_node("%FrontDoorZone") as StoryZone).enabled)
	assert_true(await _until(func() -> bool: return level.player.controls_enabled))
	level.player.global_position = door.global_position + Vector2(0, -40)
	level.player.facing = Vector2.DOWN
	level.player.reset_physics_interpolation()
	await physics_frames(3)
	level.interact_prompt.refresh()
	assert_true(level.interact_prompt.get_text().ends_with("Go outside"), level.interact_prompt.get_text())


func test_talking_to_alex_first_starts_the_wire_and_again_points_at_the_tapes() -> void:
	var level: PrologueScene = await _open(P.ALEX_ROOM, &"evening", &"door")
	assert_true(await _until(func() -> bool: return level.player.controls_enabled))
	var alex: Npc = level.get_node("%Alex")
	var walk: RefCounted = Walkthrough.new(tree)
	alex.talk_to(level.player)
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_wire_held"))
	var sprite: DirectionalSprite = alex.get_node("%Sprite")
	assert_eq(sprite.get_pose(), &"hold_wire")
	alex.talk_to(level.player)
	await physics_frames(3)
	assert_eq(sprite.get_pose(), &"hold_wire", "he doesn't let go to talk")
	assert_false(level.hint.get_text().is_empty(), "and sends Sergio to the tapes")
	assert_true((level.get("tape") as StringName).is_empty(), "no tape picked for him")


func test_the_three_of_them_sit_on_the_bed() -> void:
	await _open(P.ALEX_ROOM, &"evening", &"door")
	var walk: RefCounted = Walkthrough.new(tree)
	var seen: Dictionary = {}
	var watch: Callable = func() -> void:
		var room: PrologueScene = tree.current_scene as PrologueScene
		if room == null or room.scene_file_path != P.ALEX_ROOM or not room.is_node_ready():
			return
		var sergio: StringName = (room.player.get_node("%Sprite") as DirectionalSprite).get_pose()
		var alex: Npc = room.get_node("%Alex")
		var ettore: Npc = room.get_node("%Ettore")
		var alex_sits: bool = (alex.get_node("%Sprite") as DirectionalSprite).get_pose() == &"sit"
		var ettore_sits: bool = ettore.visible and (ettore.get_node("%Sprite") as DirectionalSprite).get_pose() == &"sit"
		if sergio == &"sit" and alex_sits and not ettore.visible:
			seen["listening"] = room.player.global_position.distance_to(alex.global_position)
		if sergio == &"sit" and alex_sits and ettore_sits:
			seen["beside"] = room.player.global_position.distance_to(ettore.global_position)
	tree.physics_frame.connect(watch)
	await walk.call(&"left_channel", {"tapes": [0]})
	tree.physics_frame.disconnect(watch)
	assert_eq(walk.get(&"failures"), PackedStringArray())
	assert_true(seen.get("listening", 999.0) < 40.0, "the boys sit together: %s" % str(seen))
	# James's seats on the people-size bed are 39 px apart (docs/pt06/README.md).
	assert_true(seen.get("beside", 999.0) < 40.0, "Sergio ends up beside Ettore: %s" % str(seen))


func test_alex_says_top_ones_yours_as_sergio_comes_in_once() -> void:
	for come_up: bool in [true, false]:
		GameState.reset()
		GameState.set_flag(&"pro_ride_come_up" if come_up else &"pro_ride_wait")
		var level: PrologueScene = await _open(P.ALEX_ROOM, &"bag", &"door")
		assert_true(await _until(func() -> bool: return level.dialogue_box.is_open()), "he speaks on the way in")
		assert_false(level.player.controls_enabled, "Sergio stands and hears it")
		assert_eq(MusicManager.get_current_key(), &"under_my_roof", "the house cue is already up")
		assert_true(level.dialogue_box.get_portrait().resource_path.ends_with("alex_1990_reassure.png"))
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"settle")
		assert_true(GameState.is_flag_set(&"pro_top_drawer"))
		assert_true((level.get_node("%Dresser") as StoryProp).is_interactive())
	# A save made after the line: no repeat, and the dresser still works.
	var again: PrologueScene = await _open(P.ALEX_ROOM, &"bag", &"door")
	assert_true(await _until(func() -> bool: return again.player.controls_enabled))
	assert_false(again.dialogue_box.is_open())
	assert_true((again.get_node("%Dresser") as StoryProp).is_interactive())


func test_the_plates_sit_on_the_counter_and_the_request_is_not_repeated() -> void:
	GameState.set_flag(&"pro_keys_hung")
	GameState.set_flag(&"pro_plates_asked")
	var level: PrologueScene = await _open(P.MALBA_HOUSE, &"2002", &"back_step")
	assert_false(level.dialogue_box.is_open(), "not asked twice")
	assert_true((level.get_node("%Cabinet") as StoryProp).is_interactive(), "the cupboard works after Continue")
	var plates: StoryProp = level.get_node("%Plates")
	var drawn := Rect2(plates.position + plates.art_rect.position, plates.art_rect.size)
	# The painted worktop runs from y 124 to its front edge at y 137, and the
	# floor starts at y 180 (Playtest 06, people-size kitchen).
	assert_true(drawn.end.y >= 124.0 and drawn.end.y <= 137.0, "on the worktop: %s" % drawn.end.y)
	var by_sink := level.get_node("%BySink") as StoryProp
	assert_true(by_sink.position.y + by_sink.reach.y / 2.0 > 180.0, "set down from the floor")


func test_the_mans_stage_directions_are_played_not_printed() -> void:
	var text: String = FileAccess.get_file_as_string("res://data/dialogue/pinche_gato_pizza_man.txt")
	assert_false("He gestures" in text)
	assert_false("starts walking" in text)
	for rushed: bool in [false, true]:
		GameState.reset()
		GameState.set_flag(QUEST_FLAG, 1)
		var level: Level = await _open(LIFE_STREET)
		var man: Npc = level.get_node("World/WhitestoneLife/PincheGatoCast/PizzaMan")
		var walk_off: PizzaWalkOff = man.get_node(^"WalkOff")
		level.player.global_position = man.global_position + Vector2(0, 34)
		level.player.reset_physics_interpolation()
		level.player.facing = Vector2.UP
		await physics_frames(2)
		man.talk_to(level.player)
		var box: DialogueBox = level.dialogue_box
		var pointed: bool = false
		var lines := PackedStringArray()
		var moved_during_line: float = 0.0
		for i: int in 3000:
			if not box.is_open():
				break
			var line: String = (box.get_node("%Text") as Label).text
			pointed = pointed or (man.get_node(^"%Sprite") as DirectionalSprite).get_pose() == &"point"
			if lines.is_empty() or lines[-1] != line:
				lines.append(line)
			if "litter box" in line and not rushed and moved_during_line == 0.0:
				# Still going while this is on screen.
				var from: Vector2 = level.player.global_position
				await physics_frames(20)
				moved_during_line = level.player.global_position.distance_to(from)
				await physics_frames(200)
			if i % 4 == 0:
				Input.action_press(&"interact")
			elif i % 4 == 2:
				Input.action_release(&"interact")
			await tree.physics_frame
		Input.action_release(&"interact")
		await physics_frames(5)
		assert_false(box.is_open())
		assert_true(pointed or rushed, "he points with his own arm")
		if not rushed:
			assert_true(moved_during_line > 5.0, "Sergio is already leaving (%s)" % moved_during_line)
		assert_true(level.player.global_position.distance_to(walk_off.end_point()) < 2.0,
				"ends at the end of the walk, rushed %s" % rushed)
		assert_true(level.player.controls_enabled, "and free")
		assert_eq(GameState.get_flag(QUEST_FLAG), 2)
		var stood: Vector2 = level.player.global_position
		man.talk_to(level.player)
		await physics_frames(30)
		assert_eq(level.player.global_position, stood, "no second walk")


func test_sergio_and_mrs_russo_each_have_their_own_face() -> void:
	GameState.reset()
	var level: Level = await _open(ROAD)
	var box: DialogueBox = level.dialogue_box
	box.reveal_speed = 0.0
	box.play(DialogueScript.load_file("res://data/dialogue/pinche_gato_russo.txt"), &"scene_1")
	var seen: bool = false
	for i: int in 30:
		var line: String = (box.get_node("%Text") as Label).text
		if line == "What's the little guy look like?":
			seen = true
			assert_true(box.get_portrait() != null and box.get_portrait().resource_path.ends_with("adviser_neutral.png"), "Sergio's face")
		if line.begins_with("Oh, Sergio"):
			assert_true(box.get_portrait() != null and box.get_portrait().resource_path.ends_with("mrs_russo_neutral.png"), "her own face, not his")
		if not box.is_open():
			break
		await physics_frames(2)
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
	assert_true(seen, "reached the line")


func test_two_men_can_have_different_faces() -> void:
	var driveway: Dictionary = DialoguePortraits.for_conversation("res://data/dialogue/pinche_gato_driveway.txt")
	var pizza: Dictionary = DialoguePortraits.for_conversation("res://data/dialogue/pinche_gato_pizza_man.txt")
	assert_true(driveway["man 1"] != driveway["man 2"])
	assert_true(pizza["man"] != driveway["man 1"])


func test_new_game_opens_without_the_double_beep() -> void:
	var source: String = FileAccess.get_file_as_string("res://src/levels/prologue/morales_house.gd")
	assert_false("horn" in source)


func assert_false(condition: bool, message: String = "expected false") -> void:
	assert_true(not condition, message)
