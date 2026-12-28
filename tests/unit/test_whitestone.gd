extends TestCase
## Whitestone beyond 150th Street (docs/levels/WHITESTONE.md): 14th Avenue
## west and east, the shops, the Morales apartment, the tracked side
## stories (communion money, lawn chair summit, the barber's story), the
## ambient regulars (the Q14, Wrong Whitestone, overheard talk), the 2002
## street hockey callback and the hall closet.

const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST: String = "res://src/levels/whitestone/14th_ave_east.tscn"
const DELI: String = "res://src/levels/whitestone/deli.tscn"
const BARBER: String = "res://src/levels/whitestone/barber_shop.tscn"
const ELECTRONICS: String = "res://src/levels/whitestone/electronics_shop.tscn"
const APARTMENT: String = "res://src/levels/whitestone/morales_apartment.tscn"
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const LEVELS: Array[String] = [WEST, EAST, DELI, BARBER, ELECTRONICS, APARTMENT, STREET]
const D: String = "res://data/dialogue/"
const COFFEE: ItemData = preload("res://data/items/blue_paper_coffee.tres")
const PACKAGE: ItemData = preload("res://data/items/quest/missing_delivery.tres")
const TOWELS: ItemData = preload("res://data/keepsakes/the_good_towels.tres")
const PALM: ItemData = preload("res://data/keepsakes/last_years_palm.tres")
const COUCH_COVER: EquipmentData = preload("res://data/equipment/neighborhood/plastic_couch_cover.tres")
const GYM_SHIRT: EquipmentData = preload("res://data/equipment/neighborhood/jhs_194_gym_shirt.tres")
const JACKET: EquipmentData = preload("res://data/equipment/neighborhood/whitestone_athletic_club_jacket.tres")
const SUNDAY_BEST: EquipmentData = preload("res://data/equipment/weapons/grails/sunday_best.tres")
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


func _await_scene(path: String) -> Level:
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


## Plays a dialogue file to the end the way an NPC does: events go to
## WorldEvents, [param choices] pick menu options in order. Returns
## "SPEAKER: text" lines and fills [param notes].
func _talk(file: String, section: StringName = &"start", choices: Array[int] = [], notes: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var dialogue: DialogueScript = DialogueScript.load_file(D + file)
	assert_true(dialogue.is_valid(), "\n".join(dialogue.errors))
	var runner := DialogueRunner.new(dialogue, GameState)
	var lines := PackedStringArray()
	var pending: Array[int] = choices.duplicate()
	runner.line_shown.connect(func(speaker: String, text: String) -> void:
		lines.append("%s: %s" % [speaker, text] if speaker != "" else text))
	runner.event_raised.connect(func(event_name: StringName) -> void:
		if event_name != &"open_shop":
			notes.append_array(WorldEvents.handle(event_name)))
	runner.start(section)
	for i: int in 50:
		if not runner.is_running():
			break
		if runner.is_waiting_for_choice():
			runner.choose(pending.pop_front() if not pending.is_empty() else 0)
		else:
			runner.advance()
	return lines


# ---- the map ----------------------------------------------------------------------

func test_every_door_lands_on_a_spawn_outside_it() -> void:
	for path: String in LEVELS:
		var level: Node = (load(path) as PackedScene).instantiate()
		for door: Door in _all(level, Door):
			assert_true(ResourceLoader.exists(door.target_level), "%s: %s goes nowhere" % [path, door.name])
			var target: Node = (load(door.target_level) as PackedScene).instantiate()
			var spawn: SpawnPoint = null
			for s: SpawnPoint in _all(target, SpawnPoint):
				if s.id == door.target_spawn:
					spawn = s
			assert_true(spawn != null, "%s: %s -> %s has no spawn %s" % [path, door.name, door.target_level, door.target_spawn])
			if spawn != null:
				for back: Door in _all(target, Door):
					var shape: RectangleShape2D = (back.get_node(^"Shape") as CollisionShape2D).shape
					var rect := Rect2(back.position - shape.size / 2.0, shape.size).grow(18.0)
					assert_true(not rect.has_point(spawn.position), "%s spawn %s sits in %s" % [door.target_level, spawn.id, back.name])
			target.free()
		level.free()


func test_streets_play_whitestone_and_rooms_keep_it() -> void:
	for path: String in [WEST, EAST]:
		var level: Level = (load(path) as PackedScene).instantiate()
		assert_eq(level.music_cue, &"150th_street", path)
		level.free()
	for path: String in [DELI, BARBER, ELECTRONICS, APARTMENT]:
		var room: Level = (load(path) as PackedScene).instantiate()
		assert_eq(room.music_cue, &"", "%s keeps the street's music" % path)
		room.free()


func test_walk_off_150th_onto_14th_avenue_west_and_back() -> void:
	var street: Level = await _go(STREET, &"from_14th_west")
	assert_true(street.player.global_position.x < 80.0)
	await _hold(&"move_left", func() -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == WEST)
	var west: Level = await _await_scene(WEST)
	assert_eq(GameState.spawn, &"from_150th")
	assert_true(west.player.global_position.x > 2900.0, "arrives at the east end of the west map")
	await _hold(&"move_right", func() -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == STREET)
	var back: Level = await _await_scene(STREET)
	assert_true(back.player.global_position.x < 80.0)


func test_walk_off_150th_onto_14th_avenue_east() -> void:
	await _go(STREET, &"from_14th_east")
	await _hold(&"move_right", func() -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == EAST)
	var east: Level = await _await_scene(EAST)
	assert_true(east.player.global_position.x < 100.0)


func test_street_order_west_to_east() -> void:
	var west: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/14th_ave_west_blockout.json"))
	var east: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/14th_ave_east_blockout.json"))
	var names: PackedStringArray = []
	for data: Dictionary in [west, east]:
		var labels: Array = data["labels"]
		labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
		for label: Dictionary in labels:
			if label["name"] != "14th Ave":
				names.append(label["name"])
	assert_eq(names, PackedStringArray(["149th St", "150th Pl", "Clintonville St"]), "150th St (its own map) sits between")


func test_shops_sell_coffee_and_buy_electronics() -> void:
	var deli: Level = await _go(DELI)
	var counter: Npc = deli.get_node(^"World/Counter")
	assert_true(counter.shop.stock.has(COFFEE))
	assert_eq(counter.shop_menu, deli.shop_menu)
	var shop: Level = await _go(ELECTRONICS)
	var clerk: Npc = shop.get_node(^"World/Clerk")
	assert_true(clerk.shop.buys.has(&"electronics"))
	assert_true(COFFEE.restore_health > 0 and COFFEE.restore_stamina > 0, "a little HP and SP")


# ---- tracked side stories ---------------------------------------------------------

func test_lawn_chair_summit_from_start_to_finish() -> void:
	var points: int = GameState.progression.points(&"sergio_alex")
	_talk("whitestone_neighbor.txt")
	assert_eq(Quests.stage(&"lawn_chair_summit"), 1)
	_talk("whitestone_summit.txt")
	assert_eq(Quests.stage(&"lawn_chair_summit"), 2)
	_talk("whitestone_summit.txt")
	assert_eq(Quests.stage(&"lawn_chair_summit"), 2, "no coffee, no summit")
	GameState.inventory.add(COFFEE, 4)
	var notes := PackedStringArray()
	_talk("whitestone_summit.txt", &"start", [], notes)
	assert_eq(Quests.stage(&"lawn_chair_summit"), 3)
	assert_eq(GameState.inventory.get_count(COFFEE), 1, "one each for three guys")
	assert_true(GameState.inventory.has(PACKAGE))
	assert_true(PACKAGE.quest_item)
	_talk("whitestone_neighbor.txt", &"start", [], notes)
	assert_true(Quests.is_done(&"lawn_chair_summit"))
	assert_true(not GameState.inventory.has(PACKAGE))
	assert_true(GameState.is_flag_set(&"whitestone_package_delivered"), "the package shows up on the porch")
	assert_true(GameState.progression.points(&"sergio_alex") > points)
	assert_true(" ".join(notes).contains("The lawn chair summit"))
	_talk("whitestone_summit.txt")
	assert_true(not GameState.inventory.has(PACKAGE), "the package is handed over once")


func test_communion_money_keeps_its_money_apart() -> void:
	var money: int = GameState.money
	var lines: PackedStringArray = _talk("whitestone_communion_kid.txt")
	assert_true(Array(lines).any(func(l: String) -> bool: return l.begins_with("ALEX:")), "Alex refuses to get involved")
	assert_eq(Quests.stage(&"communion_money"), 1)
	_talk("whitestone_electronics_clerk.txt", &"start", [1])
	assert_eq(Quests.stage(&"communion_money"), 1, "no price check before the mother")
	_talk("whitestone_communion_mother.txt")
	assert_eq(Quests.stage(&"communion_money"), 2)
	_talk("whitestone_electronics_clerk.txt", &"start", [1])
	assert_eq(Quests.stage(&"communion_money"), 3)
	_talk("whitestone_communion_kid.txt")
	assert_true(Quests.is_done(&"communion_money"))
	assert_eq(GameState.money, money, "the kid's money never lands in the player's wallet")
	GameState.set_flag(Quests.fund_flag(&"communion_money"), 4000)
	assert_eq(Quests.fund(&"communion_money"), 4000)
	assert_true(Quests.spend_fund(&"communion_money", 1500))
	assert_true(not Quests.spend_fund(&"communion_money", 9000))
	assert_eq(GameState.money, money)
	assert_true(GameState.inventory.get_valuables().is_empty(), "nothing in resale inventory")


func test_barber_tells_one_part_a_visit_then_hands_over_sunday_best() -> void:
	for visit: int in 3:
		GameState.clear_flag(&"barber_heard_this_visit")
		_talk("whitestone_barber.txt")
		if visit < 2:
			var lines: PackedStringArray = _talk("whitestone_barber.txt")
			assert_true(lines[0].contains("another day"), "one part a visit")
	assert_true(Quests.is_done(&"barbers_story"))
	assert_true(GameState.party.owns(SUNDAY_BEST), "Sunday Best")
	assert_true(GameState.is_flag_set(&"barber_shop_open"))
	var gossip: PackedStringArray = _talk("whitestone_barber.txt")
	assert_true(gossip.size() >= 2, "gossip and side leads")
	assert_true(GameState.is_flag_set(&"whitestone_lead_summit"))


func test_barber_shop_clears_the_visit_flag_on_arrival() -> void:
	GameState.set_flag(&"barber_heard_this_visit")
	await _go(BARBER)
	assert_true(not GameState.is_flag_set(&"barber_heard_this_visit"))


func test_quest_log_tracks_quests_not_jokes() -> void:
	_talk("whitestone_q14_woman.txt")
	_talk("whitestone_wrong_whitestone.txt")
	assert_eq(Quests.journal().size(), 0, "ambient beats never enter the log")
	_talk("whitestone_neighbor.txt")
	assert_eq(Quests.journal().size(), 1)
	assert_true(Quests.objective(&"lawn_chair_summit") != "")
	var ids: Array[StringName] = []
	for quest: QuestData in Quests.get_all():
		if quest.neighborhood == "Whitestone" and quest.id != &"sergio_personal_story":
			ids.append(quest.id)
	assert_eq(ids, [&"barbers_story", &"communion_money", &"lawn_chair_summit", &"substory_01_pinche_gato"] as Array[StringName])
	for flag: StringName in GameState.get_flags():
		assert_true(not String(flag).begins_with("achievement"), "no achievement for %s" % flag)


func test_quest_markers_follow_the_stage() -> void:
	var east: Level = await _go(EAST)
	var neighbor_marker: QuestMarker = east.get_node(^"World/Neighbor/QuestMarker")
	var guy_marker: QuestMarker = east.get_node(^"World/SummitGuy1/QuestMarker")
	assert_true(neighbor_marker.visible, "the giver shows a marker before it starts")
	assert_true(not guy_marker.visible)
	GameState.set_flag(Quests.stage_flag(&"lawn_chair_summit"), 1)
	assert_true(guy_marker.visible and not neighbor_marker.visible)
	assert_true(not east.has_node(^"World/LostDriver/QuestMarker"), "ambient regulars get no marker")
	assert_true(not east.has_node(^"World/Mechanic/QuestMarker"))


func test_package_appears_on_the_porch() -> void:
	var east: Level = await _go(EAST)
	var package: CanvasItem = east.get_node(^"%PackageOnPorch")
	await tree.process_frame
	assert_true(not package.visible)
	GameState.set_flag(&"whitestone_package_delivered")
	assert_true(package.visible)


func test_mechanic_teaches_one_lesson_a_visit_then_the_mastery_bout() -> void:
	# Talking lessons stop one short: the last step is his mastery bout
	# (ADR 0020), and he lends something improvised for it.
	for visit: int in 3:
		GameState.clear_flag(WorldEvents.lesson_today_flag(&"whitestone"))
		_talk("whitestone_mechanic.txt", &"start", [0])
		_talk("whitestone_mechanic.txt", &"start", [0])
	assert_eq(GameState.progression.training_steps(&"whitestone"), 2)
	assert_true(not GameState.progression.is_trained(&"whitestone"))
	var notes := PackedStringArray()
	var lines: PackedStringArray = _talk("whitestone_mechanic.txt", &"start", [0], notes)
	assert_true(lines[0].contains("it's a fight"))
	assert_true(GameState.party.owns(load(WorldEvents.MECHANIC_BENCH_TOOL) as EquipmentData))
	assert_eq(Challenges.requested, &"", "no bout until the improvised weapon is in hand")
	assert_true(notes[notes.size() - 1].contains("Improvised"), "says why: %s" % notes)


func test_jacket_hangs_on_the_coat_hook_once() -> void:
	var east: Level = await _go(EAST)
	var hook: LootContainer = east.get_node(^"World/CoatHook")
	hook.interact()
	assert_true(GameState.party.owns(JACKET))
	assert_eq(hook.interact().size(), 0)


# ---- ambient ----------------------------------------------------------------------

func test_q14_verbatim_then_complaints_then_the_lift() -> void:
	var lines: PackedStringArray = _talk("whitestone_q14_woman.txt")
	assert_eq(lines[1], "SERGIO: Ten minutes.")
	assert_eq(lines[2], "WOMAN: So another twenty.")
	var seen: Array[String] = []
	for i: int in 4:
		seen.append(_talk("whitestone_q14_woman.txt")[0])
	assert_true(seen[0] != seen[1] and seen[1] != seen[2], "another complaint every visit")
	assert_eq(seen[3], seen[0])
	var stop := Q14Stop.new()
	for i: int in WorldEvents.Q14_VISITS_BEFORE_LIFT:
		stop.arrive()
	stop.free()
	assert_true(GameState.is_flag_set(&"amb_q14_lift_ready"))
	_talk("whitestone_q14_woman.txt", &"lift", [1])
	assert_true(not GameState.is_flag_set(&"amb_q14_lift_ready"))
	assert_true(GameState.is_flag_set(&"amb_q14_lift_done"))
	assert_eq(Quests.journal().size(), 0)


func test_q14_woman_waits_at_the_150th_street_stop() -> void:
	var street: Level = await _go(STREET, &"from_14th_west")
	var woman: Npc = street.get_node(^"World/WhitestoneLife/Q14Stop/Q14Woman")
	assert_true(woman.visible)
	assert_true(woman.dialogue_box == street.dialogue_box, "talks through the street's box")
	assert_true(not (street.get_node(^"World/WhitestoneLife/Q14Stop/Q14WomanInCar") as Npc).visible)


func test_wrong_whitestone_is_verbatim_and_he_moves_on() -> void:
	var lines: PackedStringArray = _talk("whitestone_wrong_whitestone.txt")
	assert_eq(lines.slice(1), PackedStringArray(["SERGIO: Flushing.", "GUY: But it’s called Whitestone Lanes.",
			"SERGIO: I know what it’s fucking called."]))
	var east: Level = await _go(EAST)
	await tree.process_frame
	assert_true(not (east.get_node(^"World/LostDriver") as Npc).visible, "gone on the next visit")


func test_overheard_talk_never_stops_the_player() -> void:
	var east: Level = await _go(EAST)
	var chat: AmbientChatter = east.get_node(^"World/SummitChatter")
	chat.seconds_per_line = 0.05
	chat.play()
	assert_true(east.player.controls_enabled)
	assert_true(not east.dialogue_box.is_open())
	await tree.create_timer(0.3).timeout
	assert_eq(chat.shown.size(), 3)


# ---- the car and the 2002 street hockey ------------------------------------------

func test_car_drives_east_and_game_on_comes_through_the_window() -> void:
	var west: WhitestoneStreet = await _go(WEST) as WhitestoneStreet
	assert_true((west.get_node(^"%DiStefanoCar") as CanvasItem).visible)
	west.car_stops.drive_to_stop(CarStops.EAST_STOP)
	var east: WhitestoneStreet = await _await_scene(EAST) as WhitestoneStreet
	var callback: CarCallback = east.get_node(^"%CarCallback")
	assert_true(callback.playing or callback.beats.has("done"))
	callback.speed_scale = 0.0
	if callback.playing:
		await callback.finished
	assert_eq(callback.beats, PackedStringArray(["framed", "car_coming", "goal_at_curb", "alex_waits",
			"stick_clear", "GAME ON!", "done"]), "Alex waits for the stick, then GAME ON!")
	assert_true(not east.dialogue_box.is_open(), "no prompt")
	assert_true(east.player.controls_enabled and east.player.visible)
	assert_true(GameState.is_flag_set(CarCallback.SEEN_FLAG))
	assert_true((east.get_node(^"%DiStefanoCar") as CanvasItem).visible, "parked on the east end now")
	for flag: StringName in GameState.get_flags():
		assert_true(not String(flag).begins_with("achievement"), "no achievement")
	east.car_stops.drive_to_stop(CarStops.WEST_STOP)
	var west_again: Level = await _await_scene(WEST)
	assert_true(west_again != null)
	west_again.free()
	tree.current_scene = null
	GameState.set_location(EAST, &"car_east")
	GameState.set_flag(WhitestoneStreet.DRIVE_PENDING)
	tree.change_scene_to_file(EAST)
	var east_again: Level = await _await_scene(EAST)
	assert_true(not (east_again.get_node(^"%CarCallback") as CarCallback).playing, "once only")


func test_callback_uses_the_1990_framing_on_the_bakery_curb() -> void:
	var east: Level = (load(EAST) as PackedScene).instantiate()
	var callback: CarCallback = east.get_node(^"World/CarCallback")
	var bakery: Node2D = east.get_node(^"World/Bakery")
	assert_vec_almost_eq(FRAMING.landmark(callback.anchor), bakery.position + Vector2(28, 0))
	var view: Rect2 = FRAMING.view_rect(callback.anchor)
	assert_true(view.position.x >= 0.0 and view.position.y >= 0.0, "the shot fits the map")
	assert_true(view.end.y <= 30 * 32)
	east.free()


# ---- the apartment ----------------------------------------------------------------

## Playtest 02: the 2002 net is drawn like 1990's, not a red bar.
func test_the_callback_goal_is_a_net() -> void:
	var east: Node = (load("res://src/levels/whitestone/14th_ave_east.tscn") as PackedScene).instantiate()
	scratch.add_child(east)
	var goal: Node = east.get_node(^"World/CarCallback/Goal")
	assert_true(goal.get_node_or_null(^"Net") is HockeyNet, "net")
	assert_true(not (goal.get_node(^"Visual") as CanvasItem).visible, "no flat rectangle")


func test_hall_closet_and_the_palm() -> void:
	var home: Level = await _go(APARTMENT)
	var closet: LootContainer = home.get_node(^"World/HallCloset")
	closet.present_override = [&"player"]
	closet.interact()
	assert_true(GameState.party.owns(GYM_SHIRT))
	assert_true(GameState.party.owns(COUCH_COVER))
	assert_true(GameState.inventory.has(TOWELS))
	assert_eq(closet.interact().size(), 0, "empty after")
	var crucifix: LootContainer = home.get_node(^"World/Crucifix")
	crucifix.present_override = [&"player"]
	crucifix.interact()
	assert_true(GameState.inventory.has(PALM))
	assert_true(PALM.keepsake)


func test_the_good_towels_are_for_company() -> void:
	GameState.inventory.add(TOWELS)
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	menu.open()
	menu.call(&"_on_pick", (menu.get(&"_rows") as Array).find("items"))
	var row: int = (menu.get(&"_rows") as Array).find(TOWELS)
	assert_true(row >= 0)
	menu.call(&"_on_pick", row)
	assert_eq(menu.get_message(), "Those are for company.")
	assert_true(GameState.inventory.has(TOWELS), "never used up")


func test_plastic_couch_cover_stops_bleeding_at_a_cost() -> void:
	assert_true(COUCH_COVER.modifiers.speed < -5, "a severe speed cost")
	var immune: bool = COUCH_COVER.passives.any(func(p: PassiveData) -> bool:
		return p.effect == &"immune" and p.tags.has(&"bleed"))
	assert_true(immune)
	var bleeding: StatusData = load("res://data/statuses/weapons/bleeding.tres")
	assert_true(bleeding.tags.has(&"bleed"))


func test_quest_log_row_in_the_item_menu() -> void:
	_talk("whitestone_neighbor.txt")
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	menu.open()
	var rows: Array = menu.get(&"_rows")
	assert_true(rows.has("quests"))
	menu.call(&"_on_pick", rows.find("quests"))
	assert_eq(menu.mode, ItemMenu.Mode.QUESTS)
	assert_true(menu.get(&"_rows")[0] is QuestData)


func test_father_spot_only_once_the_memory_is_unlocked() -> void:
	var home: MoralesApartment = await _go(APARTMENT) as MoralesApartment
	assert_true(not (home.get_node(^"%FatherSpot") as StoryZone).enabled)
	home.stand_where_he_stood()
	assert_true(not home.memory_started)
	DevUnlocks.ready_fathers_hands_memory()
	home.stand_where_he_stood()
	assert_true(home.memory_started)
	await _await_scene(FathersHandsMemory.SCENE)


# ---- helpers ----------------------------------------------------------------------

func _hold(action: StringName, done: Callable, max_frames: int = 400) -> void:
	Input.action_press(action)
	for i: int in max_frames:
		await tree.physics_frame
		if done.call():
			break
	Input.action_release(action)
	var where: String = ""
	if not done.call() and tree.current_scene is Level:
		where = str((tree.current_scene as Level).player.global_position)
	assert_true(done.call(), "holding %s got there %s" % [action, where])


func _all(node: Node, type: Variant) -> Array:
	var out: Array = []
	if is_instance_of(node, type):
		out.append(node)
	for child: Node in node.get_children():
		out.append_array(_all(child, type))
	return out
