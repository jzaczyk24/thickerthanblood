extends TestCase
## The 1990 prologue, played from New Game to the 2002 walkaround through
## real input, scenes and dialogue (tests/support/prologue_walkthrough.gd).

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")
const FILES: Array[String] = [
	"res://data/dialogue/prologue_1_garage.txt", "res://data/dialogue/prologue_2_one_flight.txt",
	"res://data/dialogue/prologue_3_three_fifty_eight.txt", "res://data/dialogue/prologue_4_kitchen_phone.txt",
	"res://data/dialogue/prologue_5_left_channel.txt", "res://data/dialogue/prologue_6_the_ride.txt",
	"res://data/dialogue/prologue_7_twelve_years.txt",
]
const SCENES: Array[String] = [P.MORALES_HOUSE, P.STREET, P.LOU_LANDING, P.BAKERY, P.MALBA_HOUSE, P.ALEX_ROOM, P.SERGIO_ROOM,
	FathersHandsMemory.SCENE]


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


func _check(walk: RefCounted) -> void:
	for message: String in walk.get(&"failures"):
		fail(message)


func _go(path: String, stage: StringName, spawn: StringName = &"") -> void:
	GameState.set_flag(P.STAGE_FLAG, String(stage))
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)


func test_every_prologue_file_parses_and_every_section_played_exists() -> void:
	for path: String in FILES:
		var script: DialogueScript = DialogueScript.load_file(path)
		assert_true(script.is_valid(), "%s: %s" % [path, "\n".join(script.errors)])
	var played: Dictionary[String, Array] = {
		FILES[0]: [&"start", &"hand_truck", &"mom_hand_truck", &"shoes", &"dad_again"],
		FILES[1]: [&"start", &"lou", &"lou_alex", &"landing", &"back_down", &"baker"],
		FILES[2]: [&"start", &"trunk", &"borrow", &"counter"],
		FILES[3]: [&"start", &"farther_away", &"dad", &"beat", &"tomorrow", &"upstairs"],
		FILES[4]: [&"start", &"crate", &"fifty_bucks", &"case", &"turn_down", &"sit_by_me", &"news", &"stay_up"],
		FILES[5]: [&"start", &"keys", &"bags", &"upstairs_talk", &"good_tape", &"car", &"top_one"],
		FILES[6]: [&"start", &"phone", &"busy", &"apparently", &"chapter"],
	}
	for path: String in played:
		var script: DialogueScript = DialogueScript.load_file(path)
		for section: StringName in played[path]:
			assert_true(script.sections.has(section), "%s has %s" % [path, section])


func test_every_prologue_portrait_exists() -> void:
	for path: String in FILES:
		var year: Dictionary[String, String] = P.PORTRAITS_2002 if path.ends_with("twelve_years.txt") else P.PORTRAITS_1990
		var script: DialogueScript = DialogueScript.load_file(path)
		for section: StringName in script.sections:
			for step: Dictionary in script.sections[section]:
				if step.get("kind") != DialogueScript.Kind.LINE or str(step["speaker"]).is_empty():
					continue
				var parts: PackedStringArray = DialogueBox.split_speaker(step["speaker"])
				var prefix: String = year.get(parts[0].to_lower(), "")
				assert_true(not prefix.is_empty(), "%s:%d %s has portraits" % [path, step["line"], parts[0]])
				assert_true(ResourceLoader.exists(prefix + parts[1] + ".png"), "%s:%d %s%s.png" % [path, step["line"], prefix, parts[1]])


func test_full_prologue_come_up_take_tape_stay_at_sink() -> void:
	await _new_game()
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"run", {"ride": "come_up", "take_tape": true, "exit": "stay"})
	_check(walk)
	assert_true(GameState.is_flag_set(&"pro_ride_come_up"))
	assert_true(GameState.is_flag_set(&"pro_good_tape_taken"), "the good tape went in the bag")
	assert_eq(GameState.get_flag(&"pro_kitchen_choice"), "stay")
	assert_true(GameState.is_flag_set(&"pro_complete"))
	assert_true(await walk.call(&"reach", GameState.FIRST_LEVEL), "out the back door onto 150th Street, 2002")
	var lines: PackedStringArray = walk.get(&"transcript")
	assert_true(lines.has("Alex: Look me in the eye before you say it."), "lines play as written")
	assert_true(lines.has("Kid: CAR!") and lines.has("Kid: GAME ON!"), "street hockey on the way")
	assert_true(lines.find("Kid: GAME ON!") < lines.find("Lou: Tell your old man I’ll bring it right back. Soon as I get this upstairs."),
			"the game comes before Lou")
	assert_eq(PrologueMemory.recall(PrologueMemory.LESSON), 2, "the boxing lesson")
	assert_eq(PrologueMemory.recall(PrologueMemory.HAND_TRUCK), "ettore_trunk")
	assert_eq(PrologueMemory.recall(PrologueMemory.GOOD_TAPE), "taken")
	assert_true(lines.has("Ettore: Yes."))
	assert_true(lines.count("Darius: You got the fifty?") == 1)
	assert_true(lines.has("Darius: I told you about the speaker, right?"))
	var at: int = lines.find("Dad: Where is it?")
	assert_true(at != -1 and at + 1 < lines.size() and lines[at + 1] == "…", "the empty beat on the phone (%s)" % ", ".join(lines.slice(maxi(at, 0), at + 3)))


func test_full_prologue_wait_in_car_socks_first_leave_tape_follow_alex() -> void:
	await _new_game()
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"run", {"ride": "wait", "socks_first": true, "take_tape": false, "exit": "follow",
			"watch": false, "shoes": false, "dad_again": false, "baker": false, "tapes": [1, 0, 1, 1],
			"lesson": false, "hockey_goal": false})
	_check(walk)
	assert_true(GameState.is_flag_set(&"pro_ride_wait"))
	assert_true(not GameState.is_flag_set(&"pro_good_tape_taken"), "the good tape stayed on the desk")
	assert_eq(GameState.get_flag(&"pro_kitchen_choice"), "follow")
	assert_true(await walk.call(&"reach", GameState.FIRST_LEVEL), "on 150th Street, 2002")
	var lines: PackedStringArray = walk.get(&"transcript")
	assert_true(lines.has("Ettore: Okay. I’ll be right outside."))
	assert_true(lines.has("Sergio: Apparently."))
	assert_eq(PrologueMemory.recall(PrologueMemory.LESSON), 0, "lesson skipped")
	assert_true(PrologueMemory.recall(PrologueMemory.STREET_HOCKEY, false), "the shift ends with the car either way")


## James, playtest 02: Chapter One replayed every time he went back to the
## lower right of the kitchen. Both endings, five loops, talking to Alex, then
## a save and Continue: one card, one capture, the back door still open.
func test_the_chapter_card_plays_exactly_once() -> void:
	for exit: String in ["follow", "stay"]:
		GameState.reset()
		var cards: Array[Node] = []
		var count := func(node: Node) -> void:
			if node.name == &"ChapterCard":
				cards.append(node)
		tree.node_added.connect(count)
		var completed: Array = []
		var record := func(flag: StringName, _value: Variant) -> void:
			if flag == &"pro_complete":
				completed.append(true)
		GameState.flag_changed.connect(record)
		_go(P.MALBA_HOUSE, &"2002", &"back_step")
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"twelve_years_later", {"exit": exit, "leave": false})
		_check(walk)
		for i: int in 5:
			await _loop_the_kitchen(walk)
		assert_eq(cards.size(), 1, "%s: one card" % exit)
		# Save, then Continue into the same kitchen.
		var saved: Dictionary = SaveGame.snapshot(GameState, Vector2(400, 290), Vector2.LEFT)
		GameState.reset()
		assert_true(SaveGame.restore(GameState, saved), "%s: the save restores" % exit)
		tree.change_scene_to_file(GameState.level_path)
		await tree.process_frame
		await walk.call(&"settle")
		for i: int in 2:
			await _loop_the_kitchen(walk)
		assert_eq(cards.size(), 1, "%s: one card after Continue" % exit)
		assert_eq(completed.size(), 2, "%s: completed once, then restored" % exit)
		# The way out still works.
		await walk.call(&"place", Vector2(118, 264), Vector2.UP)
		assert_true(await walk.call(&"reach", GameState.FIRST_LEVEL), "%s: out the back door" % exit)
		tree.node_added.disconnect(count)
		GameState.flag_changed.disconnect(record)


## Out of the lower right of the kitchen and back, talking to Alex on the way.
func _loop_the_kitchen(walk: RefCounted) -> void:
	await walk.call(&"place", Vector2(520, 290), Vector2.RIGHT)
	await walk.call(&"place", Vector2(628, 300), Vector2.RIGHT)
	await walk.call(&"settle")
	var alex: Npc = walk.call(&"node", "Alex")
	if alex.visible:
		await walk.call(&"use_npc", alex, Vector2.LEFT)
		await walk.call(&"settle")
	await walk.call(&"place", Vector2(400, 290), Vector2.LEFT)
	await walk.call(&"settle")


## James, playtest 02: a cream bar and a bag floated over Sergio's head. What he
## carries stays in his hands for every facing, with no stand-in rectangles.
func test_carried_things_stay_in_his_hands() -> void:
	_go(P.SERGIO_ROOM, &"packing", &"door")
	var level: PrologueScene = await _await_scene(P.SERGIO_ROOM)
	for thing: String in ["SOCKS", "BAG", "GOOD PLATES"]:
		level.carry("BAG")
		level.carry(thing)
		var markers: Array[Node] = level.player.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Carried"))
		assert_eq(markers.size(), 1, "%s: one thing carried" % thing)
		assert_eq(level.get_carried(), thing)
		assert_true(markers[0].find_children("*", "ColorRect", true, false).is_empty(), "%s: no rectangle" % thing)
		var marker: CarriedItem = markers[0] as CarriedItem
		for direction: int in Direction8.COUNT:
			level.player.facing = Direction8.VECTORS[direction]
			marker.update()
			assert_true(marker.position.y > -30.0 * MapScale.CHARACTER and absf(marker.position.x) <= 14.0 * MapScale.CHARACTER, "%s facing %d at %s" % [thing, direction, marker.position])
			assert_eq(marker.show_behind_parent, Direction8.VECTORS[direction].y < -0.5, "%s behind him facing away (%d)" % [thing, direction])
	level.carry("")
	assert_true(level.player.get_node_or_null(^"Carried") == null, "put down")


## Playtest 03: the phone cable is gone, both years; the wall phone stays.
func test_the_kitchen_has_a_wall_phone_and_no_floor_cable() -> void:
	var kitchen: Node = (load(P.MALBA_HOUSE) as PackedScene).instantiate()
	assert_true(kitchen.get_node_or_null(^"World/Cord") == null)
	assert_true(kitchen.find_children("*", "Line2D", true, false).is_empty())
	assert_true(kitchen.get_node_or_null(^"World/WallPhone") != null)
	kitchen.free()


## James, playtest 02: stray rectangles. A prop with no art draws nothing,
## except the named stand-ins still waiting for art.
func test_no_placeholder_rectangles_in_the_prologue() -> void:
	# The hockey goal hides its block at run time and draws a net.
	const STAND_INS: PackedStringArray = ["EttoreInCar", "Armchair", "Goal"]
	for path: String in SCENES:
		var level: Node = (load(path) as PackedScene).instantiate()
		for node: Node in level.find_children("*", "Node2D", true, false):
			var prop: StoryProp = node as StoryProp
			if prop == null or prop.art != null or String(prop.name) in STAND_INS:
				continue
			assert_eq(prop.color.a, 0.0, "%s: %s is a bare rectangle" % [path.get_file(), prop.name])
		level.free()


## James, playtest 02: the baker walked through the counter. Watch both of them,
## feet on every tick, for the whole silent pickup and his walk back.
func test_nobody_walks_through_the_bakery_counter() -> void:
	# The display case's front, as drawn (feet behind it are above y 146).
	var counter := Rect2(314, 146, 326, 108)
	_go(P.BAKERY, &"pickup", &"entry")
	var level: PrologueScene = await _await_scene(P.BAKERY)
	var through := PackedStringArray()
	var came_out: bool = false
	for i: int in 60 * 20:
		await tree.physics_frame
		if tree.current_scene != level:
			break
		for who: String in ["Baker", "Ettore"]:
			var npc: Node2D = level.world_node(who) as Node2D
			if npc.visible and counter.has_point(npc.global_position) and through.size() < 3:
				through.append("%s at %s" % [who, npc.global_position])
			came_out = came_out or (who == "Baker" and npc.global_position.distance_to(Vector2(290, 230)) < 2.0)
	assert_true(through.is_empty(), "through the counter: %s" % ", ".join(through))
	assert_true(came_out, "the baker came out to the cart")
	assert_true(tree.current_scene != level, "and the scene moved on to Malba")


## James, playtest 02: the back door cut straight to Whitestone. Now the
## brothers get in the car, the road goes by, and they pull up on 150th.
func test_the_back_door_drives_to_whitestone() -> void:
	GameState.set_flag(&"pro_complete")
	GameState.set_flag(&"pro_kitchen_choice", "follow")
	_go(P.MALBA_HOUSE, &"2002", &"back_step")
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"arrive", P.MALBA_HOUSE)
	await walk.call(&"place", Vector2(118, 264), Vector2.UP)
	assert_true(await walk.call(&"reach", TravelHome.SCENE), "the drive")
	var seen: Array[StringName] = []
	while tree.current_scene == null or tree.current_scene.scene_file_path != GameState.FIRST_LEVEL:
		if tree.current_scene is TravelHome and not (tree.current_scene as TravelHome).shot in seen:
			seen.append((tree.current_scene as TravelHome).shot)
		await tree.physics_frame
	assert_true(&"leaving" in seen and &"road" in seen, "both shots (%s)" % [seen])
	await walk.call(&"reach", GameState.FIRST_LEVEL)
	var street: Level = tree.current_scene as Level
	var arrival: CarArrival = street.get_node_or_null(^"World/CarArrival") as CarArrival
	if arrival == null:
		fail("no car pulled up")
		return
	assert_true(arrival.playing and not street.player.controls_enabled, "the car is pulling up")
	await arrival.finished
	await tree.physics_frame
	assert_true(street.player.visible and street.player.controls_enabled, "out of the car and free")
	assert_true(not GameState.is_flag_set(CarArrival.PENDING), "plays once")
	assert_true(not GameState.is_flag_set(WhitestoneStreet.DRIVE_PENDING), "not the hockey drive")
	assert_true(not GameState.is_flag_set(CarCallback.SEEN_FLAG), "the callback still waits")


func test_new_game_clears_every_prologue_choice() -> void:
	for flag: StringName in [&"pro_ride_wait", &"pro_good_tape_taken", &"pro_kitchen_choice", &"pro_stage", &"pro_complete"]:
		GameState.set_flag(flag)
	await _new_game()
	assert_true(await _await_scene(P.MORALES_HOUSE) != null, "the Morales kitchen")
	for flag: StringName in GameState.get_flags():
		assert_true(not String(flag).begins_with("pro_"), "%s cleared" % flag)


func test_held_interact_never_skips_a_line_or_picks_a_choice() -> void:
	_go(P.ALEX_ROOM, &"evening", &"door")
	var level: PrologueScene = await _await_scene(P.ALEX_ROOM)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	Input.action_press(&"interact")
	await physics_frames(2)
	level.say(&"start")
	await physics_frames(90)
	var text: Label = level.dialogue_box.get_node(^"%Text")
	assert_eq(text.text, "Hold this.", "still on the first line")
	Input.action_release(&"interact")
	await walk.call(&"talk")
	await walk.call(&"settle")
	Input.action_press(&"interact")
	await physics_frames(2)
	level.say(&"crate")
	await physics_frames(90)
	assert_true(level.dialogue_box.is_choosing(), "the tape menu is still open")
	assert_eq(MusicManager.get_current_key(), &"", "no tape picked")
	Input.action_release(&"interact")


func test_the_landing_recovers_from_any_approach() -> void:
	# Straight up, up-left diagonal, and from the far side with a stick held sideways.
	var approaches: Array = [
		[Vector2(450, 340), [&"move_up"], &"move_right"],
		[Vector2(450, 340), [&"move_up", &"move_left"], &"move_left"],
		[Vector2(380, 330), [&"move_up", &"move_right"], &"move_down"],
	]
	for approach: Array in approaches:
		GameState.reset()
		GameState.set_flag(P.CART_FLAG, "pushed")
		GameState.set_flag(P.CARGO_FLAG, HandTruck.Cargo.FRIDGE)
		_go(P.LOU_LANDING, &"carry", &"stairs")
		var level: PrologueScene = await _await_scene(P.LOU_LANDING)
		assert_true(level != null, "landing loaded")
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"settle")
		await walk.call(&"place", approach[0], Vector2.UP)
		for action: StringName in approach[1]:
			Input.action_press(action)
		for i: int in 600:
			await tree.physics_frame
			if level.dialogue_box.is_open():
				break
		for action: StringName in approach[1]:
			Input.action_release(action)
		assert_true(GameState.is_flag_set(&"pro_landing_done"), "reached the landing via %s (at %s)" % [approach[1], level.player.global_position])
		# Answer "Hold it." with a stick still held: nothing moves until it's let go.
		Input.action_press(approach[2])
		await walk.call(&"talk")
		await physics_frames(30)
		assert_true(not level.player.controls_enabled, "held still while the stick is held")
		Input.action_release(approach[2])
		await walk.call(&"settle")
		# Back down a bit, then on up: no second "Hold it.", and the climb finishes.
		await walk.call(&"hold", &"move_down", func() -> bool: return level.dialogue_box.is_open(), 20)
		assert_true(not level.dialogue_box.is_open(), "no second Hold it.")
		await walk.call(&"hold", &"move_left", func() -> bool: return GameState.is_flag_set(&"pro_fridge_done"), 400)
		if not GameState.is_flag_set(&"pro_fridge_done"):
			await walk.call(&"hold", &"move_up", func() -> bool: return GameState.is_flag_set(&"pro_fridge_done"), 300)
		assert_true(GameState.is_flag_set(&"pro_fridge_done"), "the fridge got upstairs (at %s)" % level.player.global_position)
		_check(walk)
		await physics_frames(5)
		if tree.current_scene != null:
			tree.current_scene.free()
			tree.current_scene = null
		await physics_frames(2)


func test_both_kitchens_share_one_camera() -> void:
	_go(P.MALBA_HOUSE, &"evening", &"kitchen")
	var evening: PrologueScene = await _await_scene(P.MALBA_HOUSE)
	await physics_frames(10)
	var then: Vector2 = evening.camera.get_screen_center_position()
	var hook: Vector2 = (evening.get_node(^"%KeyHook") as Node2D).global_position
	tree.current_scene.free()
	tree.current_scene = null
	_go(P.MALBA_HOUSE, &"2002", &"back_step")
	var later: PrologueScene = await _await_scene(P.MALBA_HOUSE)
	await physics_frames(10)
	assert_vec_almost_eq(later.camera.get_screen_center_position(), then, 0.5, "same framing")
	assert_vec_almost_eq((later.get_node(^"%KeyHook") as Node2D).global_position, hook, 0.01, "same hook")
	assert_true(not later.teen_cast, "adults in 2002")


func test_1990_has_no_money_shops_combat_or_items() -> void:
	for path: String in SCENES:
		var scene: Node = (load(path) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "", true, false):
			assert_true(not (node is EncounterTrigger or node is ShopMenu or node is ItemMenu or node is Door),
					"%s has %s" % [path, node.name])
		scene.free()


func _await_scene(path: String) -> Node:
	for i: int in 120:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


## QA handoff 2026-12-20 (P1): walk right up to Dad, the west goalpost and
## Lou with real movement until stopped or point-blank, and press interact
## there. Story beats run through the real input, never called directly.
func test_point_blank_route_dad_goalpost_lou() -> void:
	await _new_game()
	var walk: RefCounted = Walkthrough.new(tree)
	# Board, hand truck, garage, Mom's hint; no lesson yet (the walkthrough's
	# garage steps, minus its walk out the door).
	assert_true(await walk.call(&"arrive", P.MORALES_HOUSE), "the kitchen")
	await walk.call(&"place", Walkthrough.GARAGE_YARD)
	await walk.call(&"settle")
	await walk.call(&"use_prop", walk.call(&"node", "Board"), Vector2.DOWN)
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_hand_truck_asked"), "asked about the hand truck")
	await walk.call(&"place", Walkthrough.GARAGE_DOOR, Vector2.UP)
	assert_true(GameState.is_flag_set(&"pro_garage_checked"), "garage checked")
	await walk.call(&"place", Walkthrough.GARAGE_MOM)
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_mom_hint"), "Mom's hint")
	var lvl: PrologueScene = walk.call(&"level")
	var dad: Npc = walk.call(&"node", "Dad")
	# He walks round to the board's other end after the garage.
	assert_true(await _until_true(func() -> bool:
			return dad.global_position.is_equal_approx(lvl.get_script().get_script_constant_map()["RIGHT_END"]), 20.0),
			"Dad is measuring")
	await walk.call(&"walk_into", dad.global_position + Vector2(0, -8), Vector2(20, 20), Vector2.UP)
	assert_true(await _until_true(func() -> bool: return lvl.get(&"drill") != null, 20.0),
			"Dad walks to the stove and the palms come up")
	# A wrong direction first: the drill just waits, then L L R.
	for attempt: int in 2:
		assert_true(await _until_true(func() -> bool:
				return lvl.get(&"drill") != null and int(lvl.get(&"lesson_tries")) == attempt + 1, 20.0),
				"try %d" % (attempt + 1))
		await walk.call(&"frames", 20)
		if attempt == 0:
			await walk.call(&"press", &"move_right")
			await walk.call(&"frames", 26)
		for action: StringName in [&"move_left", &"move_left", &"move_right"]:
			await walk.call(&"press", action)
			await walk.call(&"frames", 26)
		if attempt == 0:
			assert_true(not GameState.is_flag_set(&"pro_lesson_done"), "the first right sails past (scripted)")
	await walk.call(&"until_free")
	assert_true(GameState.is_flag_set(&"pro_lesson_done"), "the second sequence lands")
	await walk.call(&"settle")
	await walk.call(&"place", Walkthrough.GARAGE_MAT, Vector2.DOWN)
	# The street: "CAR!", the west post at point-blank, GAME ON!, the net back.
	assert_true(await walk.call(&"reach", P.STREET), "out the door onto the street")
	await walk.call(&"settle")
	await walk.call(&"place", Vector2(305, 280), Vector2.RIGHT)
	lvl = walk.call(&"level")
	assert_true(await walk.call(&"until_talking", 10.0), "a kid calls out")
	await walk.call(&"talk")
	assert_true(await _until_true(func() -> bool: return int(lvl.get(&"hockey")) == 1, 10.0), "took a shift")
	assert_true(await walk.call(&"until_talking", 30.0), "CAR!")
	await walk.call(&"settle")
	var post: StoryProp = walk.call(&"node", "PostWest")
	await walk.call(&"walk_into", post.global_position + Vector2(0, -minf(post.size.y, 16.0) / 2.0), post.reach / 2.0,
			Vector2.UP)
	assert_true(await _until_true(func() -> bool: return int(lvl.get(&"hockey")) == 3, 10.0),
			"grabbed the west post at point-blank range")
	await walk.call(&"hold", &"move_up", func() -> bool: return int(lvl.get(&"hockey")) != 3, 600)
	assert_true(await walk.call(&"until_talking", 15.0), "GAME ON!")
	await walk.call(&"settle")
	# Again, without stepping away.
	await walk.call(&"press", &"interact")
	assert_true(await _until_true(func() -> bool: return int(lvl.get(&"hockey")) == 3, 10.0),
			"the second grab works from where he stands")
	await walk.call(&"hold", &"move_down", func() -> bool: return GameState.is_flag_set(&"pro_goal_back"), 600)
	assert_true(GameState.is_flag_set(&"pro_goal_back"), "the net is back")
	assert_true(await walk.call(&"until_talking", 20.0), "the boys spot the hand truck")
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_hockey_done"), "the game finished by itself")
	# Lou, from the left, walking right up to him.
	var lou: Npc = walk.call(&"node", "Lou")
	await walk.call(&"walk_into", lou.global_position + Vector2(0, -8), Vector2(20, 20), Vector2.LEFT)
	assert_true(await walk.call(&"until_talking", 10.0), "Lou starts talking")
	await walk.call(&"settle")
	assert_true(GameState.is_flag_set(&"pro_lou_met"), "pro_lou_met")
	var cart: HandTruck = walk.call(&"node", "HandTruck")
	await walk.call(&"use_cart", cart)
	assert_true(cart.is_pushed(), "the fridge cart is usable after the exchange")
	_check(walk)


func _until_true(done: Callable, max_seconds: float) -> bool:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < max_seconds * 1000.0:
		if done.call():
			return true
		await tree.physics_frame
	return false


# ---- playtest 03: the bakery errand --------------------------------------------

## The street with the stereo on the cart in Sergio's hands.
func _with_the_stereo_on_the_cart(spawn: StringName = &"lou_stoop") -> PrologueScene:
	for flag: StringName in [&"pro_alex_met", &"pro_hockey_done", &"pro_lou_met", &"pro_fridge_done",
			&"pro_cart_at_seller", &"pro_stereo_loaded", &"pro_seller_met"]:
		GameState.set_flag(flag)
	GameState.set_flag(P.CART_FLAG, "pushed")
	GameState.set_flag(P.CARGO_FLAG, HandTruck.Cargo.STEREO)
	_go(P.STREET, &"street", spawn)
	return await _await_scene(P.STREET) as PrologueScene


## Clicks through, collecting what's said, until the player is free.
func _hear(walk: RefCounted) -> PackedStringArray:
	walk.set(&"transcript", PackedStringArray())
	await walk.call(&"settle")
	return walk.get(&"transcript")


func test_the_baker_asks_for_the_hand_truck_once() -> void:
	var level: PrologueScene = await _with_the_stereo_on_the_cart()
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	var baker: Npc = level.world_node("Baker") as Npc
	assert_true(not baker.visible, "inside until the speakers are loaded")
	await walk.call(&"place", Vector2(840, 284), Vector2.LEFT)
	var lines: String = "\n".join(await _hear(walk))
	var order: Array[String] = ["You can get that in there", "Sergio knows the way", "You done with that hand truck",
			"Why?", "I got a delivery coming", "Where do you want it", "Behind the counter"]
	var at: int = -1
	for line: String in order:
		var found: int = lines.find(line, at + 1)
		assert_true(found > at, "%s, in order, in:\n%s" % [line, lines])
		at = found
	assert_eq(lines.count("You can get that in there"), 1)
	assert_true(GameState.is_flag_set(&"pro_baker_asked"))
	assert_true(level.cart.is_pushed() and level.cart.cargo == HandTruck.Cargo.EMPTY, "still in hand, empty")
	await physics_frames(150)
	assert_true(not baker.visible, "he led the way back in")
	# Out of the zone and back: not asked again.
	await walk.call(&"place", Vector2(1100, 284), Vector2.LEFT)
	await walk.call(&"place", Vector2(840, 284), Vector2.LEFT)
	await physics_frames(20)
	assert_true(not level.dialogue_box.is_open(), "once")
	# The trunk joke is still there to try.
	await walk.call(&"use_prop", walk.call(&"node", "Trunk"), Vector2.UP)
	lines = "\n".join(await _hear(walk))
	assert_true(lines.contains("Sergio knows the way"), lines)
	assert_true(not lines.contains("delivery"))
	_check(walk)


func test_heading_for_the_car_door_or_bakery_gets_the_request() -> void:
	for target: StringName in [&"_get_in_car", &"_into_the_bakery"]:
		GameState.reset()
		GameState.set_flag(&"pro_speakers_in_car")
		var level: PrologueScene = await _with_the_stereo_on_the_cart()
		var walk: RefCounted = Walkthrough.new(tree)
		# Asked as soon as the street is up, if it never happened.
		assert_true(await walk.call(&"until_talking", 10.0), "asked")
		var lines: String = "\n".join(await _hear(walk))
		assert_true(lines.contains("Behind the counter"), "%s: %s" % [target, lines])
		level.call(target)
		await physics_frames(5)
		assert_true(not level.dialogue_box.is_open(), "not asked twice")
		_check(walk)
		tree.current_scene.free()
		tree.current_scene = null
		await physics_frames(2)


func test_the_cart_goes_behind_the_counter_and_comes_back_without_a_word() -> void:
	GameState.set_flag(&"pro_speakers_in_car")
	GameState.set_flag(&"pro_baker_asked")
	GameState.set_flag(P.CART_FLAG, "pushed")
	GameState.set_flag(P.CARGO_FLAG, HandTruck.Cargo.EMPTY)
	_go(P.BAKERY, &"street", &"entry")
	var level: PrologueScene = await _await_scene(P.BAKERY)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	var spot: StoryProp = walk.call(&"node", "CounterSpot")
	await walk.call(&"place", Vector2(262, 280), Vector2.RIGHT)
	await physics_frames(5)
	assert_eq((level.player.find_interact_target()), spot.interactable, "offered at the counter")
	assert_eq(spot.interactable.get_prompt_verb(), "Set down")
	await walk.call(&"press", &"interact")
	var lines: String = "\n".join(await _hear(walk))
	assert_true(lines.contains("Before eleven") and lines.contains("six hundred loaves"), lines)
	assert_true(not lines.contains("leave this behind"), "the old request is gone")
	assert_true(level.cart.global_position.x > 312.0 and level.cart.global_position.y < 160.0, "behind the counter")
	assert_true(not spot.interactable.enabled, "nothing more to set down")
	await walk.call(&"press", &"interact")
	await physics_frames(5)
	assert_true(not level.dialogue_box.is_open(), "once")
	# Back out and in again: still behind the counter.
	tree.current_scene.free()
	tree.current_scene = null
	_go(P.BAKERY, &"street", &"entry")
	level = await _await_scene(P.BAKERY)
	await physics_frames(5)
	assert_true(level.cart.visible and level.cart.global_position.y < 160.0 and not level.cart.grabbable)
	# Next morning: no line, no dialogue box, and the cart goes to the trunk.
	tree.current_scene.free()
	tree.current_scene = null
	_go(P.BAKERY, &"pickup", &"entry")
	level = await _await_scene(P.BAKERY)
	var spoke: bool = false
	for i: int in 60 * 25:
		await tree.physics_frame
		if tree.current_scene != level:
			break
		spoke = spoke or level.dialogue_box.is_open()
	assert_true(tree.current_scene != level, "on to Malba")
	assert_true(not spoke, "silent")
	_check(walk)


func test_talking_to_ettore_upstairs_is_only_talking() -> void:
	for came_up: bool in [true, false]:
		GameState.reset()
		if came_up:
			GameState.set_flag(&"pro_ride_come_up")
		_go(P.SERGIO_ROOM, &"packing", &"door")
		var level: PrologueScene = await _await_scene(P.SERGIO_ROOM)
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"settle")
		var bag: StoryProp = walk.call(&"node", "Bag")
		assert_true(not bag.is_interactive(), "nothing to zip yet")
		if came_up:
			await walk.call(&"use_npc", walk.call(&"node", "Ettore"), Vector2.UP)
			var lines: String = "\n".join(await _hear(walk))
			assert_true(lines.contains("Take your time"), "answers before the bag is packed: " + lines)
		await walk.call(&"use_prop", walk.call(&"node", "Closet"), Vector2.DOWN)
		await walk.call(&"settle")
		await walk.call(&"use_prop", walk.call(&"node", "Drawer"), Vector2.DOWN)
		await walk.call(&"settle")
		assert_true(bag.is_interactive(), "ready")
		assert_eq(bag.interactable.get_prompt_verb(), "Zip up")
		if came_up:
			await walk.call(&"use_npc", walk.call(&"node", "Ettore"), Vector2.RIGHT)
			await _hear(walk)
			assert_true(not GameState.is_flag_set(&"pro_bag_zipped"), "talking never zips")
			assert_eq(tree.current_scene.scene_file_path, P.SERGIO_ROOM)
			assert_eq(bag.label_text, "BAG (ETTORE HOLDS IT OPEN): SHIRTS, SOCKS", "nothing twice")
		await walk.call(&"use_prop", bag, Vector2.RIGHT if came_up else Vector2.LEFT)
		assert_true(GameState.is_flag_set(&"pro_bag_zipped"), "zipped at the bag")
		assert_true(await walk.call(&"reach", P.STREET), "on to the car")
		_check(walk)
		tree.current_scene.free()
		tree.current_scene = null
		await physics_frames(2)


## Playtest 03: a white box beside seated Ettore. The folded laundry is
## resized after the time cut, which brought its placeholder rectangle back.
func test_resizing_an_art_backed_prop_keeps_the_placeholder_hidden() -> void:
	GameState.set_flag(&"pro_turned_up")
	_go(P.ALEX_ROOM, &"evening", &"door")
	var level: PrologueScene = await _await_scene(P.ALEX_ROOM)
	var walk: RefCounted = Walkthrough.new(tree)
	await walk.call(&"settle")
	var laundry: StoryProp = walk.call(&"node", "Laundry")
	var box: CanvasItem = laundry.get_node(^"Visual")
	assert_true(laundry.art_sprite != null and not box.visible, "art, no rectangle")
	level.call(&"_sit_down")
	assert_true(await walk.call(&"until_talking", 30.0), "the time cut")
	assert_eq(laundry.size, Vector2(30, 14), "resized")
	assert_true(not box.visible, "still no rectangle")
	var before: Vector2 = laundry.global_position
	for i: int in 60 * 30:
		await tree.physics_frame
		if tree.current_scene != level:
			break
		if level.dialogue_box.is_open():
			await walk.call(&"talk")
			continue
		if laundry.global_position.distance_to((level.get_node(^"%Alex") as Node2D).global_position + Vector2(0, 6)) < 1.0:
			break
	assert_true(laundry.global_position != before, "moved onto Alex's lap")
	assert_true(not box.visible and laundry.art_sprite.is_visible_in_tree())


## The same rule for every art-backed prop in the prologue.
func test_no_art_backed_prop_shows_its_placeholder_after_a_resize() -> void:
	for path: String in SCENES:
		var scene: Node = (load(path) as PackedScene).instantiate()
		scratch.add_child(scene)
		scene.set_process_mode(Node.PROCESS_MODE_DISABLED)
		for node: Node in scene.find_children("*", "", true, false):
			var prop: StoryProp = node as StoryProp
			if prop == null or prop.art == null:
				continue
			prop.size += Vector2.ONE
			assert_true(not (prop.get_node(^"Visual") as CanvasItem).visible, "%s %s" % [path.get_file(), prop.name])
		scene.free()


## Playtest 03: Sergio seemed to stand on the kitchen table. Furniture he can
## get behind is redrawn in front of him, and its feet are solid.
func test_painted_furniture_covers_whoever_is_behind_it_and_blocks_its_feet() -> void:
	for entry: Array in [[P.MALBA_HOUSE, "ForeTable", "kitchens"], [P.MALBA_HOUSE, "ForeNearChair", "kitchens"],
			[P.BAKERY, "ForeCase", "whitestone"]]:
		var room: Node = (load(entry[0]) as PackedScene).instantiate()
		var piece: Polygon2D = room.get_node_or_null(NodePath("World/" + str(entry[1]))) as Polygon2D
		assert_true(piece != null and (room.get_node(^"World") as Node2D).y_sort_enabled, "%s in the y-sort" % [entry])
		if piece != null:
			assert_true(piece.texture.resource_path.ends_with("%s.png" % entry[2]), "cut from the backdrop, no copy")
		room.free()
	# The Morales kitchen's furniture stands on its own, not cut from the backdrop.
	for path: String in [P.MORALES_HOUSE, FathersHandsMemory.SCENE]:
		var kitchen: Node = (load(path) as PackedScene).instantiate()
		assert_true((kitchen.get_node(^"World") as Node2D).y_sort_enabled)
		for piece: String in ["Table", "TableChairLeft", "TableChairRight"]:
			var prop: StoryProp = kitchen.get_node(NodePath("World/" + piece))
			assert_true(prop.art != null and prop.solid and prop.art_rect.end.y == 0.0, "%s stands on its base" % piece)
		kitchen.free()
	for entry: Array in [[P.MALBA_HOUSE, [Vector2(60, 310), Vector2(110, 290)]], [P.ALEX_ROOM, [Vector2(100, 222), Vector2(440, 220)]],
			[P.SERGIO_ROOM, [Vector2(345, 275)]], [P.BAKERY, [Vector2(400, 258)]]]:
		var room: Node2D = (load(entry[0]) as PackedScene).instantiate()
		for point: Vector2 in entry[1]:
			var blocked: bool = false
			for node: Node in room.find_children("Solid*", "StaticBody2D", true, false):
				var block: PlaceholderBlock = node as PlaceholderBlock
				blocked = blocked or Rect2(block.position - Vector2(block.size.x / 2.0, block.size.y), block.size).has_point(point)
			assert_true(blocked, "%s solid at %s" % [(entry[0] as String).get_file(), point])
		room.free()
