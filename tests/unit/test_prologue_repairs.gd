extends TestCase
## Playtest 06 prologue repairs: people walk where they used to jump, second
## conversations have an answer, and one press never does two things.

const P := preload("res://src/levels/prologue/prologue_scene.gd")
const Walkthrough: GDScript = preload("res://tests/support/prologue_walkthrough.gd")
## More than anyone covers in one physics frame on foot.
const JUMP: float = 6.0


func before_each() -> void:
	super()
	GameState.reset()


func after_each() -> void:
	GameState.reset()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	super()


func test_dad_walks_round_the_board_to_measure_the_other_end() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE, [&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked"])
	var dad: Npc = level.get_node(^"%Dad")
	var board: StoryProp = level.get_node(^"%Board")
	var board_at: Vector2 = board.global_position
	var planks := Rect2(board_at - Vector2(board.size.x / 2.0, board.size.y), board.size)
	level.player.global_position = Walkthrough.GARAGE_DOOR
	var last: Vector2 = dad.global_position
	var arrived: bool = false
	for i: int in 900:
		await tree.physics_frame
		assert_true(dad.global_position.distance_to(last) < JUMP, "no jump from %s to %s" % [last, dad.global_position])
		assert_true(not planks.has_point(dad.global_position), "never through the board: %s" % dad.global_position)
		last = dad.global_position
		# In and out of the garage while he's on his way: he keeps going.
		if i == 40:
			level.player.global_position = Vector2(90, 230)
		elif i == 60:
			level.player.global_position = Walkthrough.GARAGE_DOOR
		if dad.global_position.distance_to(level.get_script().get_script_constant_map()["RIGHT_END"]) < 0.5:
			arrived = true
			break
	assert_true(arrived, "he got there: %s" % dad.global_position)
	assert_eq(board.global_position, board_at, "the board stayed on its chairs")
	await physics_frames(3)
	assert_eq(dad.facing, Direction8.WEST, "measuring back along it")


func test_continue_finds_dad_where_he_got_to() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE,
			[&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked", &"pro_garage_checked"])
	assert_vec_almost_eq((level.get_node(^"%Dad") as Npc).global_position,
			level.get_script().get_script_constant_map()["RIGHT_END"], 0.5, "already at the far end")


func test_mom_answers_again_after_the_shoes_but_the_hand_truck_comes_first() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE, [&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked"])
	var mom: Npc = level.get_node(^"%Mom")
	assert_eq(await _said_by(level, mom), &"shoes", "the shoes, once")
	assert_true(GameState.is_flag_set(&"pro_shoes_seen"))
	for i: int in 2:
		assert_eq(await _said_by(level, mom), &"mom_again", "her second word, every time after")
	GameState.set_flag(&"pro_garage_checked")
	assert_eq(await _said_by(level, mom), &"mom_hand_truck", "the way on beats small talk")
	assert_true(GameState.is_flag_set(&"pro_mom_hint"))
	assert_eq(await _said_by(level, mom), &"mom_again")


func test_the_stereo_seller_is_darius_and_no_clock_floats_on_the_wall() -> void:
	var level: PrologueScene = await _open(P.STREET, [&"pro_alex_met", &"pro_hockey_done", &"pro_lou_met", &"pro_fridge_done"], "street", &"lou_stoop")
	assert_true(level.get_node_or_null(^"World/Clock") == null, "no clock")
	var seller: Npc = level.get_node(^"%Seller")
	assert_true(seller.frames.resource_path.ends_with("pt06/darius_1990.frames.tres"), "his own sheet")
	for direction: int in Direction8.COUNT:
		seller.face(direction)
		var sprite: AnimatedSprite2D = seller.get_node(^"%Sprite")
		assert_true(sprite.sprite_frames.has_animation(sprite.animation), "a cell for every facing (%d)" % direction)


func test_the_groceries_end_up_on_the_counter_and_stay_there() -> void:
	var level: PrologueScene = await _open(P.MALBA_HOUSE, [], "evening", &"kitchen")
	var groceries: StoryProp = level.get_node(^"%Groceries")
	var ettore: Npc = level.get_node(^"%Ettore")
	assert_true(groceries.visible, "set down")
	assert_true(ettore.get_node_or_null(^"Groceries") == null, "out of his arms")
	var bottom: float = groceries.global_position.y + groceries.art_sprite.position.y + groceries.art_sprite.texture.get_height()
	assert_almost_eq(bottom, 134.0, 1.0, "on the worktop")
	var rests_at: Vector2 = groceries.art_sprite.global_position
	for i: int in 700:
		await tree.physics_frame
		if not ettore.visible:
			break
	assert_true(not ettore.visible, "he went up")
	assert_eq(groceries.art_sprite.global_position, rests_at)


const PLATES_HELD: Array[StringName] = [&"pro_keys_hung", &"pro_plates_asked", &"pro_mirror_passed", &"pro_plates_held"]


## Playtest 06: setting the stack down and pressing again picked an ending.
func test_setting_the_plates_down_chooses_nothing() -> void:
	for held: bool in [true, false]:
		GameState.reset()
		var level: PrologueScene = await _open(P.MALBA_HOUSE, PLATES_HELD, "2002", &"back_step")
		await _stand(level, Vector2(384, 192), Vector2.UP)
		assert_true(level.interact_prompt.get_text().ends_with("Set down"), level.interact_prompt.get_text())
		if held:
			Input.action_press(&"interact")
			await physics_frames(90)
			assert_true(GameState.is_flag_set(&"pro_plates_down"), "down")
			Input.action_release(&"interact")
			await physics_frames(20)
		for i: int in 10:
			await _tap(&"interact")
			await physics_frames(5)
		assert_true(GameState.is_flag_set(&"pro_plates_down"), "down")
		assert_true(level.player.controls_enabled, "free to choose")
		assert_true(not GameState.is_flag_set(&"pro_kitchen_choice"), "nothing chosen (%s)" % ("held" if held else "tapped"))
		# A word with Ettore, and a walk past Alex to the edge of the room.
		(level.get_node(^"%Ettore") as Npc).talk_to(level.player)
		for at: Vector2 in [Vector2(520, 290), Vector2(628, 320), Vector2(560, 200)]:
			await _stand(level, at, Vector2.RIGHT)
		assert_true(not GameState.is_flag_set(&"pro_kitchen_choice"), "still nothing chosen")
		tree.current_scene.free()
		tree.current_scene = null


func test_drying_and_following_are_two_places_with_their_own_prompts() -> void:
	for entry: Array in [["Towel", "Dry dishes", "stay"], ["FollowAlex", "Follow Alex", "follow"]]:
		GameState.reset()
		# As a save made with the plates down comes back.
		var level: PrologueScene = await _open(P.MALBA_HOUSE, PLATES_HELD + ([&"pro_plates_down"] as Array[StringName]), "2002", &"back_step")
		var alex: Npc = level.get_node(^"%Alex")
		assert_true(Rect2(20, 80, 600, 280).has_point(alex.global_position), "Alex is in the picture")
		var at := Vector2(278, 192) if entry[0] == "Towel" else Vector2(568, 254)
		await _stand(level, at, Vector2.UP if entry[0] == "Towel" else Vector2.RIGHT)
		assert_true(level.interact_prompt.get_text().ends_with(entry[1]), "%s: %s" % [entry[0], level.interact_prompt.get_text()])
		await _tap(&"interact")
		assert_eq(GameState.get_flag(&"pro_kitchen_choice"), entry[2])
		tree.current_scene.free()
		tree.current_scene = null


func test_both_rooms_hint_only_when_someone_stops() -> void:
	var level: PrologueScene = await _open(P.ALEX_ROOM, [], "evening", &"door")
	var nudge: IdleNudge = level.get(&"nudge")
	nudge.patience = 0.4
	var alex: Npc = level.get_node(^"%Alex")
	Input.action_press(&"move_left")
	await physics_frames(50)
	assert_eq(level.hint.get_text(), "", "nothing while he's walking")
	Input.action_release(&"move_left")
	await physics_frames(45)
	assert_true("wire" in level.hint.get_text(), level.hint.get_text())
	assert_true(Direction8.VECTORS[alex.facing].x < 0.0, "Alex looks over at it")
	GameState.set_flag(&"pro_wire_held")
	assert_eq(level.call(&"next_step"), &"tapes")
	level.set(&"tape", &"cash_only")
	assert_eq(level.call(&"next_step"), &"turn_up")
	GameState.set_flag(&"pro_turned_up")
	assert_eq(level.call(&"next_step"), &"sit")


func test_the_stereo_says_what_is_missing() -> void:
	var level: PrologueScene = await _open(P.ALEX_ROOM, [], "evening", &"door")
	await _stand(level, Vector2(128, 216), Vector2.UP)
	await _tap(&"interact")
	assert_true(not level.hint.get_text().is_empty(), "the wire or the tape first")
	assert_true(not GameState.is_flag_set(&"pro_turned_up"))


func test_a_half_packed_bag_is_still_packed_after_continue() -> void:
	for up: bool in [true, false]:
		GameState.reset()
		var flags: Array[StringName] = [&"pro_shirts_packed", &"pro_socks_packed", &"pro_good_tape_taken"]
		if up:
			flags.append(&"pro_ride_come_up")
		var level: PrologueScene = await _open(P.SERGIO_ROOM, flags, "packing", &"door")
		var bag: StoryProp = level.get_node(^"%Bag")
		assert_true(bag.visible and bag.is_interactive(), "ready to zip")
		assert_true(not (level.get_node(^"%DeskTape") as StoryProp).visible, "the tape is in it")
		tree.current_scene.free()
		tree.current_scene = null


func _stand(level: PrologueScene, at: Vector2, facing: Vector2) -> void:
	level.player.global_position = at
	level.player.facing = facing
	level.player.reset_physics_interpolation()
	await physics_frames(4)
	level.interact_prompt.refresh()


## Talks to [param who] and plays the conversation out; returns its section.
func _said_by(level: PrologueScene, who: Npc) -> StringName:
	who.talk_to(level.player)
	await physics_frames(2)
	var said: String = (level.dialogue_box.get_node(^"%Text") as Label).text if level.dialogue_box.is_open() else ""
	await _finish_talk(level)
	var sections: Dictionary = DialogueScript.load_file(level.dialogue_path).sections
	for section: StringName in sections:
		if str(sections[section][0].get("text", "")) == said:
			return section
	return StringName(said)


func _finish_talk(level: PrologueScene) -> void:
	for i: int in 200:
		if not level.dialogue_box.is_open():
			break
		await _tap(&"interact")
		await physics_frames(3)
	await physics_frames(4)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _open(path: String, flags: Array[StringName], stage: String = "", spawn: StringName = &"") -> PrologueScene:
	for flag: StringName in flags:
		GameState.set_flag(flag)
	if not stage.is_empty():
		GameState.set_flag(&"pro_stage", stage)
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 600:
		await tree.physics_frame
		var level: PrologueScene = tree.current_scene as PrologueScene
		if level != null and level.is_node_ready() and level.player.controls_enabled:
			return level
	assert_true(false, "%s never gave control" % path)
	return tree.current_scene as PrologueScene


# --- Sound plan ---------------------------------------------------------------------------

func test_the_first_morning_has_its_own_light_cue() -> void:
	await _open(P.MORALES_HOUSE, [])
	assert_eq(MusicManager.get_current_key(), MusicManager.config.morning_cue)
	assert_eq(MusicManager.get_current_key(), &"kitchen_table")
	for key: StringName in [&"kitchen_keys", &"kitchen_pulse"]:
		assert_true(MusicManager.manifest.has_cue(key), "both takes are there to choose from")


func test_the_errand_plays_150th_street_after_continue_and_indoors() -> void:
	for room: Array in [[P.STREET, &"morales_front"], [P.BAKERY, &"entry"], [P.LOU_LANDING, &"stairs"]]:
		MusicManager.stop(0.0)
		await _open(room[0], [&"pro_alex_met"], "street", room[1])
		assert_eq(MusicManager.get_current_key(), &"150th_street", str(room[0]))
		tree.current_scene.free()
		tree.current_scene = null


func test_groceries_comes_in_on_arrival_and_is_gone_before_the_stereo() -> void:
	var level: PrologueScene = await _open(P.MALBA_HOUSE, [], "evening", &"kitchen")
	assert_eq(MusicManager.get_current_key(), &"groceries")
	level.call(&"_go_upstairs")
	assert_eq(MusicManager.get_current_key(), &"", "faded before Alex's room")
	assert_true(await Walkthrough.new(tree).arrive(P.ALEX_ROOM))
	assert_eq(MusicManager.get_current_key(), &"", "no underscore")
	# Leaving the room takes the one-sided effects off the bus.
	tree.current_scene.free()
	tree.current_scene = null
	var bus: int = AudioServer.get_bus_index(&"Music")
	for i: int in AudioServer.get_bus_effect_count(bus):
		var effect: AudioEffect = AudioServer.get_bus_effect(bus, i)
		assert_true(not (effect is AudioEffectPanner or effect is AudioEffectAmplify), "bus left clean")


func test_return_with_the_bag_keeps_under_my_roof() -> void:
	await _open(P.MALBA_HOUSE, [], "bag", &"kitchen")
	assert_eq(MusicManager.get_current_key(), &"under_my_roof")


func test_approved_music_imports_match_the_scene_cues() -> void:
	for key: StringName in [&"kitchen_table", &"groceries", &"malba_sunday", &"paid", &"count_up"]:
		var cue: MusicCue = MusicManager.manifest.get_cue(key)
		assert_true(cue != null, str(key))
		if cue == null:
			continue
		var audio := load(cue.path) as AudioStreamOggVorbis
		assert_eq(cue.loop, key != &"paid", str(key))
		assert_eq(audio.loop, cue.loop, str(key))
		assert_eq(audio.loop_offset, 0.0, str(key))
		assert_eq(audio.bpm, cue.bpm, str(key))
		assert_eq(audio.beat_count, cue.bars * 4, str(key))
		assert_true(absf(audio.get_length() - cue.get_length()) < 0.001, str(key))


func test_the_morning_after_is_quiet() -> void:
	MusicManager.play(&"under_my_roof", 0.0)
	await _open(P.MALBA_HOUSE, [], "morning", &"kitchen")
	assert_eq(MusicManager.get_current_key(), &"")


## The button that sat Sergio down, still held, reads nothing of the news.
func test_the_press_that_sits_down_never_reaches_the_first_line() -> void:
	var level: PrologueScene = await _open(P.ALEX_ROOM, [&"pro_wire_held", &"pro_turned_up"], "evening", &"door")
	level.dialogue_box.reveal_speed = 0.0
	Input.action_press(&"interact")
	level.call(&"_sit_down")
	assert_true(await Walkthrough.new(tree).until_talking(30.0))
	await physics_frames(60)
	assert_eq((level.dialogue_box.get_node("%Text") as Label).text, "Alex. Turn that down for me.")
	assert_true((level.dialogue_box.get_node(^"Panel") as Control).get_global_rect().end.y < 200.0, "clear of the bed")
	Input.action_release(&"interact")
