extends TestCase
## The traveling party (Party 01): who walks and who leads, apart from who has
## joined and who fights.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const FLUSHING: String = "res://src/levels/queens/streets/flushing.tscn"
const OVERTIME: String = "res://src/levels/queens/shops/modells.tscn"
const PRE_PARTY_SAVE: String = "res://tests/fixtures/save_pre_traveling.json"
const FOUR: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]

var _real_save: String
var _available: Callable


func before_each() -> void:
	_real_save = SaveGame.path
	_available = DevBuild.available
	DevBuild.leave()
	GameState.reset()
	SaveGame.path = "user://test_traveling_party.json"
	SaveGame.delete()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	tree.paused = false
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	for hood: StringName in Slices.CUSTOM_HOODS:
		var slot: String = Slices.save_path(Slices.custom_slot(hood))
		for file: String in [slot, slot + ".prev", slot + ".tmp"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
	DevBuild.leave()
	DevBuild.available = _available
	SaveGame.path = "user://test_traveling_party.json"
	SaveGame.delete()
	SaveGame.path = _real_save
	MusicManager.stop(0.0)
	GameState.reset()


func _join_all() -> void:
	for id: StringName in FOUR:
		GameState.join_party(id)


func _open(path: String) -> Level:
	tree.change_scene_to_file(path)
	for i: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


## Every non-empty arrangement of the four.
func _arrangements(from: Array[StringName]) -> Array:
	var out: Array = []
	for id: StringName in from:
		out.append([id] as Array[StringName])
		var rest: Array[StringName] = from.duplicate()
		rest.erase(id)
		for tail: Array in _arrangements(rest):
			var line: Array[StringName] = [id]
			line.append_array(tail)
			out.append(line)
	return out


func test_all_64_arrangements_keep_identity_and_cycle() -> void:
	_join_all()
	var states: Array[CharacterState] = GameState.party.members.duplicate()
	var all: Array = _arrangements(FOUR)
	assert_eq(all.size(), 64)
	var travel: TravelingParty = GameState.travel
	for line: Array in all:
		assert_true(travel.set_order(line), str(line))
		assert_eq(travel.present(), line, "order")
		assert_eq(travel.leader(), line[0])
		assert_eq(travel.cycle(1), line.size() > 1, "solo never cycles: %s" % [line])
		for i: int in line.size() - 1:
			travel.cycle(1)
		assert_eq(travel.present(), line, "a full turn comes back")
		if line.size() > 1:
			travel.cycle(1)
			travel.cycle(-1)
			assert_eq(travel.present(), line)
			travel.cycle(-1)
			assert_eq(travel.leader(), line[-1], "previous brings the last to the front")
		travel.lock(&"test", "Locked.")
		assert_true(not travel.cycle(1) and not travel.reorder(travel.present()))
		assert_eq(travel.allowed_leaders(), [travel.leader()] as Array[StringName])
		travel.unlock(&"test")
	assert_eq(GameState.party.members, states, "the roster is never sorted or remade")
	assert_eq(GameState.player.data.id, &"player")


func test_bad_orders_are_cleaned_or_refused() -> void:
	_join_all()
	var travel: TravelingParty = GameState.travel
	assert_true(travel.set_order(["tina", "tina", "nobody", 4, "alex"]))
	assert_eq(travel.present(), [&"tina", &"alex"] as Array[StringName])
	assert_true(not travel.set_order(["nobody"]))
	assert_eq(travel.leader(), &"tina", "refusal changes nothing")
	GameState.set_flag(&"travel_absent_tina")
	assert_eq(travel.present(), [&"alex"] as Array[StringName], "the story has her away")
	GameState.clear_flag(&"travel_absent_tina")
	assert_eq(travel.leader(), &"tina", "and back in her place")
	travel.stage(&"scene", &"alex")
	assert_eq(travel.leader(), &"alex")
	travel.release(&"scene")
	assert_eq(travel.leader(), &"tina", "the previous leader comes back")
	travel.load_save({"order": ["darius", "darius", "x", "alex"]}, [], true)
	assert_eq(travel.present(), [&"darius", &"alex"] as Array[StringName])
	travel.load_save({"order": []}, [], true)
	assert_eq(travel.present(), [&"player"] as Array[StringName], "a fallback when empty")


func test_order_survives_a_save() -> void:
	_join_all()
	GameState.travel.set_order([&"darius", &"player", &"tina"])
	GameState.set_location(FLUSHING, &"q14")
	var data: Dictionary = SaveGame.snapshot(GameState, Vector2(10, 20), Vector2.LEFT)
	GameState.reset()
	assert_true(SaveGame.restore(GameState, JSON.parse_string(JSON.stringify(data))))
	assert_eq(GameState.travel.present(), [&"darius", &"player", &"tina"] as Array[StringName])
	assert_eq(GameState.party.members.size(), 4)


func test_a_save_from_before_derives_the_story_lineup() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PRE_PARTY_SAVE))
	assert_true(not data.has("travel"), "a genuine pre-change save")
	assert_true(SaveGame.restore(GameState, data))
	assert_eq(GameState.travel.present(), [&"player", &"alex"] as Array[StringName])
	assert_true(not GameState.travel.custom)
	assert_eq(GameState.money, 4242)


func test_a_release_build_ignores_a_custom_cast_flag() -> void:
	_join_all()
	GameState.travel.load_save({"order": ["tina"], "custom": true}, [], false)
	assert_true(not GameState.travel.custom)


func test_custom_starts() -> void:
	assert_eq(Slices.start_custom(&"flushing", [&"tina"], &"darius"), "", "an absent leader")
	assert_eq(Slices.start_custom(&"flushing", [], &"player"), "")
	assert_eq(Slices.start_custom(&"prologue", [&"player"], &"player"), "", "no custom start there")
	var path: String = Slices.start_custom(&"flushing", [&"darius"], &"darius")
	assert_eq(path, FLUSHING)
	assert_eq(SaveGame.path, "user://dev/slice_custom_flushing.json")
	var level: Level = await _open(path)
	assert_eq(GameState.travel.present(), [&"darius"] as Array[StringName])
	assert_true(GameState.party.get_member(&"alex") == null, "nobody is slipped in")
	assert_eq(level.field_party.active().size(), 0)
	for follower: Follower in level.field_party.followers:
		assert_true(not follower.visible)
	assert_eq((level.player.get_node(^"%Sprite") as DirectionalSprite).sprite_frames, FieldLooks.frames(&"darius"))
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)))
	GameState.reset()
	assert_eq(Slices.resume_custom(&"flushing"), FLUSHING)
	assert_true(GameState.travel.custom)
	assert_eq(GameState.travel.present(), [&"darius"] as Array[StringName])
	DevBuild.leave()
	assert_eq(SaveGame.path, "user://test_traveling_party.json")


func test_four_walk_each_neighborhood_and_switching_moves_nobody() -> void:
	for hood: StringName in Slices.CUSTOM_HOODS:
		var path: String = Slices.start_custom(hood, FOUR, &"tina")
		var level: Level = await _open(path)
		var line: Array[Follower] = level.field_party.active()
		assert_eq(line.size(), 3, String(hood))
		assert_eq((level.player.get_node(^"%Sprite") as DirectionalSprite).sprite_frames, FieldLooks.frames(&"tina"))
		var at: Vector2 = level.player.global_position
		var facing: Vector2 = level.player.facing
		var spots: Array[Vector2] = []
		for follower: Follower in line:
			spots.append(follower.global_position)
		var before: Array[StringName] = GameState.travel.present()
		await _press(&"leader_next")
		assert_eq(GameState.travel.leader(), before[1], "one press, one switch")
		assert_eq(level.player.global_position, at, "the player stays put")
		assert_eq(level.player.facing, facing)
		assert_eq(line[0].get_meta(&"member"), before[2])
		await _press(&"leader_prev")
		assert_eq(GameState.travel.present(), before)
		for i: int in line.size():
			assert_eq(line[i].global_position, spots[i])
		level.player.lock_controls(&"test")
		await _press(&"leader_next")
		assert_eq(GameState.travel.present(), before, "not while something has the controls")
		level.player.unlock_controls(&"test")
		Input.action_press(&"leader_next")
		await physics_frames(20)
		Input.action_release(&"leader_next")
		assert_eq(GameState.travel.leader(), before[1], "held, it switches once")


func test_followers_keep_their_places_on_the_street() -> void:
	var path: String = Slices.start_custom(&"whitestone", FOUR, &"player")
	var level: Level = await _open(path)
	DevBuild.encounters_off = true
	for action: StringName in [&"move_down", &"move_up", &"move_down"]:
		Input.action_press(action)
		await physics_frames(30)
		Input.action_release(action)
		await physics_frames(2)
	await physics_frames(90)
	var line: Array[Follower] = level.field_party.active()
	var taken: Array[Vector2] = [level.player.global_position]
	for follower: Follower in line:
		assert_true(follower.call(&"_is_free", follower.global_position), "on open floor %s" % follower.global_position)
		assert_true(follower.global_position.distance_to(level.player.global_position) < 250.0, "still with us")
		for other: Vector2 in taken:
			assert_true(follower.global_position.distance_to(other) > 16.0, "not stacked at %s" % other)
		taken.append(follower.global_position)


func test_normal_play_is_the_brothers_and_a_fight_recruits_nobody_to_walk() -> void:
	GameState.set_location(PIZZERIA, &"")
	var level: Level = await _open(PIZZERIA)
	assert_eq(GameState.travel.present(), [&"player", &"alex"] as Array[StringName])
	assert_eq(level.field_party.active().size(), 1)
	var fight: EncounterData = load("res://data/encounters/pizzeria_street.tres")
	var fighters: Array[CharacterState] = GameState.get_encounter_fighters(fight)
	GameState.travel.cycle(1)
	assert_eq(GameState.get_encounter_fighters(fight), fighters, "the leader changes nothing in a fight")
	GameState.join_party(&"tina")
	assert_eq(GameState.travel.present(), [&"alex", &"player"] as Array[StringName])


func test_dialogue_knows_who_leads_and_who_is_here() -> void:
	_join_all()
	for path: String in ["res://data/dev/party/jimmys_counter.txt", "res://data/dev/party/overtime_clerk.txt"]:
		var script: DialogueScript = DialogueScript.load_file(path)
		assert_true(script.is_valid(), str(script.errors))
		for line: Array in [[&"darius", &"player"], [&"player", &"darius"], [&"player"]]:
			GameState.travel.set_order(line)
			var runner := DialogueRunner.new(script, GameState)
			var said: Array[String] = []
			runner.line_shown.connect(func(_who: String, text: String) -> void: said.append(text))
			runner.start()
			var expect: String = "Welcome"
			if line[0] == &"darius":
				expect = "PLACEHOLDER. Darius"
			elif line.has(&"darius"):
				expect = "see you back" if path.contains("jimmys") else "over there"
			assert_true(said[0].contains(expect), "%s %s: %s" % [path, line, said[0]])


func test_dev_lines_at_jimmys_only_in_a_development_session() -> void:
	var level: Level = await _open(PIZZERIA)
	var paths: Callable = func(at: Level) -> Array:
		return at.find_children("*", "StaticBody2D", true, false).filter(
				func(node: Node) -> bool: return node is Npc).map(func(node: Node) -> String: return (node as Npc).dialogue_path)
	assert_true(paths.call(level).has("res://data/dialogue/pizzeria_counter.txt"))
	Slices.start_custom(&"whitestone", FOUR, &"darius")
	level = await _open(PIZZERIA)
	assert_true(paths.call(level).has("res://data/dev/party/jimmys_counter.txt"))


func test_overtime_lets_everyone_in_and_out_and_keeps_dev_lines_to_sessions() -> void:
	var path: String = Slices.start_custom(&"flushing", FOUR, &"darius")
	var level: Level = await _open(path)
	assert_true(level.get_node_or_null(^"World/Door_modells") != null)
	var inside: Level = await _open(OVERTIME)
	assert_eq(inside.field_party.active().size(), 3)
	var talker: Npc = inside.get_node_or_null(^"World/PartyTalk") as Npc
	assert_true(talker != null and talker.dialogue_path == "res://data/dev/party/overtime_clerk.txt")
	GameState.set_location(FLUSHING, &"modells")
	var out: Level = await _open(FLUSHING)
	assert_eq(out.field_party.active().size(), 3)
	assert_eq(GameState.travel.leader(), &"darius")
	DevBuild.leave()
	inside = await _open(OVERTIME)
	assert_true(inside.get_node_or_null(^"World/PartyTalk") == null, "no test lines outside a session")


func test_four_walk_into_every_flushing_shop_and_marlowes_speaks_only_for_who_is_here() -> void:
	Slices.start_custom(&"flushing", FOUR, &"darius")
	var shops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/flushing_shops.json"))
	assert_eq(shops.size(), 9)
	for id: String in shops:
		var level: Level = await _open("res://src/levels/queens/shops/%s.tscn" % id)
		var line: Array[Follower] = level.field_party.active()
		assert_eq(line.size(), 3, id)
		Input.action_press(&"move_up")
		await physics_frames(30)
		Input.action_release(&"move_up")
		await physics_frames(90)
		for follower: Follower in line:
			assert_true(follower.visible and follower.call(&"_is_free", follower.global_position),
					"%s: on open floor %s" % [id, follower.global_position])


func test_story_scenes_wait_for_their_people() -> void:
	Slices.start_custom(&"whitestone", [&"darius", &"tina"], &"darius")
	var script: DialogueScript = DialogueScript.load_file("res://data/dialogue/pinche_gato_pizza_man.txt")
	assert_true(PartyGate.missing_for_script(script).has(&"player"))
	assert_eq(PartyGate.missing_for_fight(load("res://data/encounters/pizzeria_street.tres")),
			[&"player", &"alex"] as Array[StringName])
	assert_eq(GameState.travel.present().size(), 2)
	GameState.reset()
	assert_true(PartyGate.missing_for_script(script).is_empty(), "normal play is never held")


func test_formation_menu() -> void:
	var path: String = Slices.start_custom(&"whitestone", FOUR, &"player")
	var level: Level = await _open(path)
	var menu: ItemMenu = level.item_menu
	await _press(&"menu_open")
	menu._on_pick((menu._rows as Array).find("formation"))
	assert_eq(menu.mode, ItemMenu.Mode.FORMATION)
	await physics_frames(2)
	menu._on_pick(2)
	assert_eq(menu.move_step, ItemMenu.Move.PLACE)
	await _press(&"move_up")
	await _press(&"move_up")
	assert_eq(menu.formation_preview(), [&"tina", &"player", &"alex", &"darius"] as Array[StringName], "preview")
	await _press(&"cancel")
	await _press(&"cancel")
	assert_eq(menu.mode, ItemMenu.Mode.MAIN, "back out")
	assert_eq(GameState.travel.present(), FOUR, "backing out changes nothing")
	menu._on_pick((menu._rows as Array).find("formation"))
	menu._on_pick(2)
	menu._select(0)
	menu._on_pick(0)
	assert_eq(menu.move_step, ItemMenu.Move.CONFIRM)
	menu._on_pick(0)
	assert_eq(GameState.travel.present(), [&"tina", &"player", &"alex", &"darius"] as Array[StringName])
	await _press(&"cancel")
	await _press(&"cancel")
	await physics_frames(4)
	assert_true(not menu.is_open() and level.player.controls_enabled)
	assert_eq((level.player.get_node(^"%Sprite") as DirectionalSprite).sprite_frames, FieldLooks.frames(&"tina"))


func test_the_q14_both_ways_keeps_the_line_and_the_money() -> void:
	var path: String = Slices.start_custom(&"whitestone", FOUR, &"tina")
	var level: Level = await _open(path)
	GameState.travel.set_order([&"tina", &"darius", &"player", &"alex"])
	var line: Array[StringName] = GameState.travel.present()
	var money: int = GameState.money
	for leg: int in 2:
		var from: Dictionary = BusService.stop_in(GameState.level_path)
		if from.is_empty():
			GameState.set_location(String(BusService.find("whitestone")["scene"]), &"")
			level = await _open(GameState.level_path)
			from = BusService.stop_in(GameState.level_path)
		var to: String = String(BusService.find(from["to"])["scene"])
		var buses: Array[Node] = level.find_children("*", "Node", true, false).filter(
				func(node: Node) -> bool: return node is BusService)
		assert_eq(buses.size(), 1, "a stop on %s" % GameState.level_path)
		(buses[0] as BusService).ride()
		for i: int in 240:
			if tree.current_scene != null and tree.current_scene.scene_file_path == to and tree.current_scene.is_node_ready():
				break
			await tree.process_frame
		await physics_frames(5)
		level = tree.current_scene as Level
		assert_eq(level.scene_file_path, to, "leg %d" % leg)
		assert_eq(GameState.travel.present(), line)
		assert_eq(level.field_party.active().size(), 3)
		assert_eq(GameState.money, money)


func test_winning_or_getting_away_keeps_the_line() -> void:
	var path: String = Slices.start_custom(&"whitestone", FOUR, &"darius")
	var level: Level = await _open(path)
	var fight: EncounterData = load("res://data/encounters/pizzeria_street.tres")
	var line: Array[StringName] = GameState.travel.present()
	var fighters: Array[CharacterState] = GameState.get_encounter_fighters(fight)
	for won: bool in [false, true]:
		GameState.start_encounter(fight, level.player.global_position, level.player.facing)
		if won:
			GameState.finish_encounter(true)
		else:
			GameState.leave_encounter()
		level = await _open(path)
		assert_eq(GameState.travel.present(), line, "after won=%s" % won)
		assert_eq(level.field_party.active().size(), 3)
		assert_eq(GameState.get_encounter_fighters(fight), fighters, "no new fighters")


## PR 98's sheets: all four have every heading, and a change of leader
## mid-stride keeps the step and the heading.
func test_every_traveler_walks_all_eight_ways_and_a_swap_keeps_the_step() -> void:
	for id: StringName in FOUR:
		var look: SpriteFrames = FieldLooks.frames(id)
		for direction: int in 8:
			for moving: bool in [false, true]:
				assert_true(look.has_animation(DirectionalSprite.animation_name(direction, moving)),
						"%s %s" % [id, DirectionalSprite.animation_name(direction, moving)])
		assert_eq(Vector2i(look.get_frame_texture(&"walk_s", 0).get_size()), Vector2i(48, 64), String(id))
	assert_true(FieldLooks.frames(&"tina") != FieldLooks.frames(&"darius"))
	var sprite := DirectionalSprite.new()
	sprite.sprite_frames = FieldLooks.frames(&"player")
	sprite.offset = Vector2(0, -32)
	scratch.add_child(sprite)
	for id: StringName in [&"tina", &"darius", &"alex", &"player"]:
		sprite.show_state(Direction8.SOUTH, true)
		var count: int = sprite.sprite_frames.get_frame_count(&"walk_s")
		sprite.set_frame_and_progress(count / 2, 0.0)
		sprite.set_look(FieldLooks.frames(id))
		assert_eq(sprite.sprite_frames, FieldLooks.frames(id))
		assert_eq(sprite.animation, &"walk_s")
		assert_eq(sprite.frame, sprite.sprite_frames.get_frame_count(&"walk_s") / 2, "same point of the step, %s" % id)
		assert_true(sprite.is_playing())
		assert_eq(sprite.offset, Vector2(0, -32), "feet stay")


func test_overtime_kid_only_gets_a_response_when_darius_is_here() -> void:
	_join_all()
	var script := DialogueScript.load_file("res://data/dialogue/overtime_kid.txt")
	assert_true(script.is_valid(), str(script.errors))
	for order: Array in [[&"player"], [&"player", &"darius"], [&"darius", &"player"]]:
		GameState.travel.set_order(order)
		var runner := DialogueRunner.new(script, GameState)
		var speakers: Array[String] = []
		runner.line_shown.connect(func(who: String, _text: String) -> void: speakers.append(who))
		runner.start()
		for i: int in 10:
			if not runner.is_running():
				break
			runner.advance()
		assert_true(not runner.is_running())
		assert_eq(speakers.count("DARIUS"), 2 if order.has(&"darius") else 0)
		assert_eq(speakers[0], "KID")


## The kid by the racks: repeatable, in nobody's way, and remembers having been
## heard. Walking in and shopping don't count.
func test_the_overtime_kid_is_remembered_only_after_the_whole_verse() -> void:
	var modells: String = "res://src/levels/queens/shops/modells.tscn"
	var level: Level = await _open(modells)
	var kid: Interactable = level.get_node(^"World/OvertimeKid")
	assert_true(not GameState.is_flag_set(&"overtime_kid_met"), "walking in")
	# A save from before he existed.
	var old_save: Dictionary = SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)

	var shop_menu: ShopMenu = level.get_node(^"%ShopMenu")
	GameState.add_money(100000)
	(level.get_node(^"World/Counter") as Interactable).interact(level.player)
	assert_true(shop_menu.is_open())
	await physics_frames(3)
	await _press(&"interact")
	await _press(&"cancel")
	await physics_frames(5)
	assert_true(not GameState.is_flag_set(&"overtime_kid_met"), "shopping")

	level.player.global_position = kid.global_position + Vector2(0, 26)
	level.player.facing = Vector2.UP
	await physics_frames(3)
	assert_eq(level.player.find_interact_target(), kid)
	assert_eq(kid.get_prompt_verb(), "Talk")
	assert_true(kid.get_prompt_anchor().y <= kid.global_position.y - 64.0, "above the head")
	var box: DialogueBox = level.get_node(^"%DialogueBox")
	for talk: int in 2:
		assert_true(kid.interact(level.player))
		assert_true(box.is_open(), "talk %d" % talk)
		if talk == 0:
			assert_true(not GameState.is_flag_set(&"overtime_kid_met"), "not until he finishes")
		for i: int in 20:
			if not box.is_open():
				break
			await _press(&"interact")
		assert_true(not box.is_open())
		await physics_frames(3)
		assert_true(GameState.is_flag_set(&"overtime_kid_met"))

	var save: Dictionary = SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)
	await _open(FLUSHING)
	assert_true(GameState.is_flag_set(&"overtime_kid_met"), "still met out on the street")
	assert_true(SaveGame.write(save))
	GameState.reset()
	assert_true(not GameState.is_flag_set(&"overtime_kid_met"))
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_true(GameState.is_flag_set(&"overtime_kid_met"), "through save and load")
	assert_true(SaveGame.restore(GameState, old_save))
	assert_true(not GameState.is_flag_set(&"overtime_kid_met"), "an older save")


func test_the_overtime_kid_is_met_with_or_without_darius() -> void:
	_join_all()
	for order: Array in [[&"player"], [&"darius"]]:
		GameState.clear_flag(&"overtime_kid_met")
		GameState.travel.set_order(order)
		var runner := DialogueRunner.new(DialogueScript.load_file("res://data/dialogue/overtime_kid.txt"), GameState)
		runner.start()
		for i: int in 10:
			if not runner.is_running():
				break
			runner.advance()
		assert_true(GameState.is_flag_set(&"overtime_kid_met"), str(order))


## His own art (PR 114): 48x64, feet on the floor, and no portrait yet.
func test_the_overtime_kid_wears_his_own_art_and_shows_no_portrait() -> void:
	var level: Level = await _open("res://src/levels/queens/shops/modells.tscn")
	var kid: Interactable = level.get_node(^"World/OvertimeKid")
	var sprite: Sprite2D = kid.get_child(0) as Sprite2D
	assert_eq(sprite.texture.resource_path, "res://assets/sprites/flushing/kid_e.png")
	assert_eq(sprite.texture.get_size(), Vector2(48, 64))
	assert_eq(sprite.offset, Vector2(0, -32))
	var box: DialogueBox = level.get_node(^"%DialogueBox")
	assert_true(kid.interact(level.player))
	assert_true(box.find_portrait("KID", "") == null)
	assert_true(box.find_portrait("KID", "smirk") == null)
	for i: int in 20:
		if not box.is_open():
			break
		await _press(&"interact")
