extends TestCase
## Optional challenges and the personal weapon stories (ADR 0020,
## docs/CHALLENGES.md): the retired boxer's exhibition, the underground
## wrestling ladder, the six mastery bouts, rematches, completion tracking,
## and The Walking Stick, Paid in Full, Night Shift and His Father's Hands
## reached through play alone.

const D: String = "res://data/dialogue/"
const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST: String = "res://src/levels/whitestone/14th_ave_east.tscn"
const STOREFRONT: String = "res://src/levels/queens/jamaica_storefront.tscn"
const GLOVES: EquipmentData = preload("res://data/equipment/weapons/grails/the_golden_gloves.tres")
const CHAIR: EquipmentData = preload("res://data/equipment/weapons/grails/fold_the_world.tres")
const GRAVY: EquipmentData = preload("res://data/equipment/weapons/grails/the_sunday_gravy.tres")
const STICK: EquipmentData = preload("res://data/equipment/weapons/personal/the_walking_stick.tres")
const PAID: EquipmentData = preload("res://data/equipment/weapons/personal/paid_in_full.tres")
const LIGHT: EquipmentData = preload("res://data/equipment/weapons/personal/night_shift.tres")
const STOCK: ItemData = preload("res://data/items/quest/darius_stock.tres")
const BAT: EquipmentData = preload("res://data/equipment/weapons/ordinary/wooden_baseball_bat.tres")
const LOCK: EquipmentData = preload("res://data/equipment/weapons/ordinary/steering_wheel_lock.tres")
const TREES: Array[StringName] = [&"whitestone", &"flushing", &"jamaica", &"jackson_heights", &"astoria", &"lic"]


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _talk(file: String, choices: Array[int] = [], notes: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var dialogue: DialogueScript = DialogueScript.load_file(D + file)
	assert_true(dialogue.is_valid(), "\n".join(dialogue.errors))
	var runner := DialogueRunner.new(dialogue, GameState)
	var lines := PackedStringArray()
	var pending: Array[int] = choices.duplicate()
	runner.line_shown.connect(func(speaker: String, text: String) -> void:
		lines.append("%s: %s" % [speaker, text] if speaker != "" else text))
	runner.event_raised.connect(func(event_name: StringName) -> void:
		notes.append_array(WorldEvents.handle(event_name)))
	runner.start(&"start")
	for i: int in 60:
		if not runner.is_running():
			break
		if runner.is_waiting_for_choice():
			runner.choose(pending.pop_front() if not pending.is_empty() else 0)
		else:
			runner.advance()
	return lines


func _win(id: StringName, stats: Dictionary = {}) -> PackedStringArray:
	return Challenges.on_encounter_finished(Challenges.find(id).encounter, true, stats)


func _master(tree_id: StringName) -> void:
	GameState.progression.set_training(tree_id, Progression.find_training(tree_id).steps)


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


# ---- every challenge can be reached in play -------------------------------------------

func test_every_challenge_is_offered_by_someone_you_can_reach() -> void:
	var scenes: Dictionary[String, String] = {}
	for venue: StringName in WhitestoneStreet.VENUES:
		scenes[WhitestoneStreet.venue_path(venue)] = _read(WhitestoneStreet.venue_path(venue))
	scenes[WEST] = _read(WEST)
	scenes[EAST] = _read(EAST)
	assert_eq(Challenges.get_all().size(), 11)
	for challenge: ChallengeData in Challenges.get_all():
		assert_true(challenge.encounter != null and challenge.encounter.friendly, "%s is a bout" % challenge.id)
		var offered: bool = false
		for file: String in DirAccess.get_files_at(D):
			if not _read(D + file).contains("~ do challenge_%s\n" % challenge.id):
				continue
			for scene: String in scenes:
				if scenes[scene].contains(D + file):
					offered = true
		assert_true(offered, "%s is offered by an NPC in a venue" % challenge.id)
		for before: StringName in challenge.requires_challenges:
			assert_true(Challenges.find(before) != null, "%s needs %s" % [challenge.id, before])


func test_car_reaches_every_venue_and_their_doors_come_back_by_the_car() -> void:
	var west: String = _read(WEST)
	assert_true(west.contains("car_west"))
	for venue: StringName in WhitestoneStreet.VENUES:
		assert_true(WorldTravel.find(venue) != null, "%s is a destination" % venue)
		var path: String = WhitestoneStreet.venue_path(venue)
		assert_true(ResourceLoader.exists(path), path)
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		var door: Node = level.get_node(^"World/ExitDoor")
		# ADR 0038: a venue in a built neighborhood lets out onto its street.
		var hood: String = WhitestoneStreet.HOODS.get(venue, "")
		var out: String = WEST if hood == "" else WhitestoneStreet.HOOD_DIR + hood + ".tscn"
		assert_eq(door.get(&"target_level"), out)
		assert_eq(door.get(&"target_spawn"), &"car_west" if hood == "" else venue)
		level.free()
	var car := CarStops.new()
	car.level = Level.new()
	CarStops.park(CarStops.EAST_STOP)
	car.drive_to_queens(&"ems_station")
	assert_eq(GameState.level_path, WhitestoneStreet.venue_path(&"ems_station"))
	car.drive_to_queens(&"astoria_gym")
	assert_eq(GameState.level_path, WhitestoneStreet.HOOD_DIR + "astoria.tscn")
	assert_eq(CarStops.current(), CarStops.WEST_STOP, "the car comes back to the west end")
	car.level.free()
	car.free()


func test_every_reward_comes_from_a_challenge_or_a_story() -> void:
	var rewards: Array[ItemData] = []
	for challenge: ChallengeData in Challenges.get_all():
		rewards.append_array(challenge.reward_items)
	for id: StringName in [&"the_walking_stick", &"paid_in_full", &"tina_personal_story"]:
		rewards.append_array(Quests.find(id).reward_items)
	for item: ItemData in [GLOVES, CHAIR, GRAVY, STICK, PAID, LIGHT]:
		assert_true(rewards.has(item), "%s is earned in play" % item.display_name)


# ---- the retired boxer ------------------------------------------------------------------

func test_exhibition_waits_for_the_lessons_and_bare_hands() -> void:
	assert_true(Challenges.why_locked(&"astoria_exhibition").contains("Astoria"))
	_master(&"astoria")
	assert_eq(Challenges.why_locked(&"astoria_exhibition"), "")
	GameState.party.acquire(BAT)
	GameState.player.equip(BAT)
	assert_true(Challenges.why_not_ready(&"astoria_exhibition").contains("Bare hands"))
	assert_true(not Challenges.begin(&"astoria_exhibition", Vector2.ZERO, Vector2.DOWN))
	GameState.player.unequip(EquipmentData.Slot.WEAPON)
	assert_true(Challenges.begin(&"astoria_exhibition", Vector2(10, 20), Vector2.UP))
	var fight: EncounterData = GameState.encounter
	assert_true(fight.solo and fight.no_items and fight.friendly)


func test_boxer_wins_on_brains_and_counters_not_hp() -> void:
	var boxer: CharacterData = Challenges.find(&"astoria_exhibition").encounter.enemies[0]
	var champion: CharacterData = Challenges.find(&"wrestling_championship").encounter.enemies[0]
	var boss: CharacterData = load("res://data/enemies/dev/boss.tres")
	assert_eq(boxer.intelligence_tier, 6)
	assert_eq(boxer.archetype, &"boxer")
	assert_true(boxer.traits.has(&"reads_patterns"))
	assert_true(boxer.innate_points.get(&"counter", 0) >= 25)
	assert_true(boxer.innate_points.get(&"evasion", 0) >= 15)
	assert_true(boxer.base_stats.max_health < champion.base_stats.max_health)
	assert_true(boxer.base_stats.max_health < boss.base_stats.max_health)


func test_first_counted_win_pays_once_then_rematches_pay_cash() -> void:
	_master(&"astoria")
	var lines: PackedStringArray = _win(&"astoria_exhibition")
	assert_eq(lines[0], "He takes his time undoing the laces.")
	assert_eq(lines[1], "BOXER: Took you long enough, kid.")
	assert_true(GameState.party.owns(GLOVES))
	assert_true(Challenges.is_done(&"astoria_exhibition"))
	assert_eq(Challenges.take_pending(), lines)
	var money: int = GameState.money
	var again: PackedStringArray = _win(&"astoria_exhibition")
	assert_true(again[0].contains("rematch"))
	assert_eq(GameState.money, money + Challenges.find(&"astoria_exhibition").rematch_money)
	assert_eq(Challenges.wins(&"astoria_exhibition"), 2)
	assert_eq(Challenges.why_locked(&"astoria_exhibition"), "", "rematch stays open")


func test_an_item_voids_the_exhibition_win() -> void:
	_master(&"astoria")
	var lines: PackedStringArray = _win(&"astoria_exhibition", {"items_used": 1})
	assert_true(lines[0].contains("doesn't count"))
	assert_true(not Challenges.is_done(&"astoria_exhibition"))
	assert_true(not GameState.party.owns(GLOVES))


func test_losing_a_bout_is_not_game_over() -> void:
	_master(&"astoria")
	GameState.set_location(WEST, &"car_west")
	assert_true(Challenges.begin(&"astoria_exhibition", Vector2(100, 200), Vector2.UP))
	GameState.player.take_damage(9999)
	var next: String = GameState.finish_encounter(false)
	assert_eq(next, WEST)
	assert_eq(GameState.player.health, 1)
	assert_true(GameState.has_return_point)
	assert_eq(Challenges.losses(&"astoria_exhibition"), 1)
	assert_true(Challenges.take_pending()[0].contains("lost"))


func test_pattern_reader_counters_a_repeated_move() -> void:
	var data: CharacterData = (load("res://data/characters/player.tres") as CharacterData).duplicate() as CharacterData
	data.kit = null
	data.traits = [&"reads_patterns"]
	data.innate_points = {}
	data.base_stats = StatBlock.make(9999, 50, 10, 99, 10, 10, 10)
	var jab: AbilityData = load("res://data/abilities/dev/jab.tres")
	var flurry: AbilityData = load("res://data/abilities/dev/flurry.tres")
	var repeated: int = 0
	var varied: int = 0
	for seed: int in 40:
		for mode: int in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var punk: CharacterData = (load("res://data/enemies/dev/punk.tres") as CharacterData).duplicate() as CharacterData
			punk.base_stats = StatBlock.make(9999, 99, 8, 99, 10, 8, 5)
			var foe := CharacterState.new(punk)
			var battle := Battle.new(CharacterState.new(data), [foe] as Array[CharacterState], Inventory.new(), rng)
			battle.start()
			var enemy: Combatant = battle.enemies[0]
			var acted: int = 0
			while acted < 4 and not battle.is_over():
				if battle.is_player_turn():
					battle.attack(enemy)
					continue
				var move: AbilityData = jab if mode == 0 or acted % 2 == 0 else flurry
				battle.enemy_act(enemy, move, battle.player)
				acted += 1
			if mode == 0:
				repeated += battle.counters_landed
			else:
				varied += battle.counters_landed
	assert_true(repeated > varied + 20, "repeating the same move gets countered: %d vs %d" % [repeated, varied])


func test_no_items_turns_off_the_item_command() -> void:
	var battle := Battle.new(CharacterState.new(load("res://data/characters/player.tres")),
			[CharacterState.new(load("res://data/enemies/dev/punk.tres"))] as Array[CharacterState], GameState.inventory)
	battle.items_allowed = false
	battle.start()
	var food: ItemData = load("res://data/items/pizza_slice.tres")
	GameState.inventory.add(food)
	while not battle.is_player_turn() and not battle.is_over():
		battle.run_enemy_turn()
	assert_eq(battle.use_item(food), null)
	assert_eq(battle.items_used, 0)


# ---- the wrestling ladder ---------------------------------------------------------------

func test_wrestling_ladder_climbs_to_fold_the_world() -> void:
	assert_eq(Challenges.why_locked(&"wrestling_bout_1"), "")
	assert_true(Challenges.why_locked(&"wrestling_bout_2").contains("bout 1"))
	assert_true(Challenges.why_locked(&"wrestling_championship") != "")
	for id: StringName in [&"wrestling_bout_1", &"wrestling_bout_2", &"wrestling_bout_3"]:
		assert_eq(Challenges.why_locked(id), "", String(id))
		_win(id)
	assert_eq(Challenges.why_locked(&"wrestling_championship"), "")
	_win(&"wrestling_championship")
	assert_true(GameState.party.owns(CHAIR))
	assert_true(GameState.is_flag_set(CHAIR.get_acquired_flag()), "FTW · 5/14/98 tracks the acquisition")
	assert_eq(Challenges.why_locked(&"wrestling_championship"), "", "title rematches")
	var promoter: PackedStringArray = _talk("queens_promoter.txt", [0])
	assert_true(promoter[0].contains("rematch"))
	assert_eq(Challenges.requested, &"wrestling_championship")


# ---- mastery bouts ----------------------------------------------------------------------

func test_teachers_stop_one_lesson_short_of_mastery() -> void:
	for visit: int in 4:
		GameState.clear_flag(WorldEvents.lesson_today_flag(&"astoria"))
		_talk("queens_boxer.txt", [0])
	assert_eq(GameState.progression.training_steps(&"astoria"), 2)
	var lines: PackedStringArray = _talk("queens_boxer.txt", [0])
	assert_true(lines[0].contains("sparring partner"))
	assert_eq(Challenges.requested, &"astoria_mastery")


func test_one_lesson_a_visit() -> void:
	_talk("queens_bouncer.txt", [0])
	var lines: PackedStringArray = _talk("queens_bouncer.txt", [0])
	assert_eq(GameState.progression.training_steps(&"flushing"), 1)
	assert_true(lines[0].contains("enough for today"))


func test_astoria_mastery_counts_with_two_counters_and_finishes_the_tree() -> void:
	GameState.progression.set_training(&"astoria", 2)
	assert_true(_win(&"astoria_mastery", {"counters": 1})[0].contains("counters"))
	assert_true(not GameState.progression.is_trained(&"astoria"))
	_win(&"astoria_mastery", {"counters": 2})
	assert_true(GameState.progression.is_trained(&"astoria"))
	assert_eq(Challenges.why_locked(&"astoria_exhibition"), "", "the exhibition opens")


func test_jackson_heights_mastery_wants_food_and_gives_the_sunday_gravy() -> void:
	GameState.progression.set_training(&"jackson_heights", 2)
	_win(&"jackson_heights_mastery")
	assert_true(not GameState.party.owns(GRAVY))
	_win(&"jackson_heights_mastery", {"items_used": 1})
	assert_true(GameState.party.owns(GRAVY))
	assert_true(GameState.progression.is_trained(&"jackson_heights"))


func test_whitestone_mastery_wants_an_improvised_weapon() -> void:
	GameState.progression.set_training(&"whitestone", 2)
	assert_true(Challenges.why_not_ready(&"whitestone_mastery").contains("Improvised"))
	GameState.party.acquire(LOCK)
	GameState.player.equip(LOCK)
	assert_eq(Challenges.why_not_ready(&"whitestone_mastery"), "")


func test_flushing_mastery_is_a_crowd() -> void:
	assert_eq(Challenges.find(&"flushing_mastery").encounter.enemies.size(), 4)


func test_mastery_bouts_lead_to_his_fathers_hands() -> void:
	for tree_id: StringName in TREES:
		GameState.progression.set_training(tree_id, 2)
		_win(StringName(String(tree_id) + "_mastery"), {"items_used": 1, "counters": 2})
		assert_true(GameState.progression.is_trained(tree_id), String(tree_id))
	assert_true(FathersHandsMemory.why_locked() != "", "still needs Sergio's story")
	_talk("whitestone_sergio_story.txt", [0])
	assert_true(GameState.is_flag_set(&"completed_sergio_personal_story"))
	assert_eq(FathersHandsMemory.why_locked(), "")


# ---- personal weapon stories ------------------------------------------------------------

func test_the_walking_stick() -> void:
	_talk("queens_lic_tenant.txt", [0])
	assert_eq(Quests.stage(&"the_walking_stick"), 2)
	for n: int in range(1, 4):
		_talk("queens_lic_tenant_move_%d.txt" % n)
	assert_eq(Quests.stage(&"the_walking_stick"), 3)
	var lines: PackedStringArray = _talk("queens_lic_tenant.txt")
	assert_true(lines.has("ALEX: I got everybody on here squared away."))
	assert_true(lines.has("TENANT: I know. You called me six times."))
	assert_true(lines.has("ALEX: You want this back?"))
	assert_true(lines.has("TENANT: Keep it. You’re gonna find more names."))
	assert_true(Quests.is_done(&"the_walking_stick"))
	assert_true(GameState.party.owns(STICK))


func test_tenant_moves_only_count_during_the_moves() -> void:
	_talk("queens_lic_tenant_move_1.txt")
	assert_true(not GameState.is_flag_set(QuestEvents.tenant_move_flag(1)))


func test_paid_in_full_takes_a_night_and_a_truck() -> void:
	_talk("queens_darius_storefront.txt", [0])
	assert_eq(Quests.stage(&"paid_in_full"), 2)
	_talk("queens_darius_storefront.txt")
	assert_eq(Quests.stage(&"paid_in_full"), 2, "no stock yet")
	GameState.award_loot(&"darius_stock_pickup", [STOCK])
	_talk("queens_darius_storefront.txt")
	assert_eq(Quests.stage(&"paid_in_full"), 3)
	assert_true(not GameState.inventory.has(STOCK))
	# The next morning: the next visit to the storefront.
	GameState.set_location(STOREFRONT, &"entrance")
	tree.change_scene_to_file(STOREFRONT)
	for i: int in 120:
		if tree.current_scene != null and tree.current_scene.scene_file_path == STOREFRONT and tree.current_scene.is_node_ready():
			break
		await tree.process_frame
	await physics_frames(2)
	assert_eq(Quests.stage(&"paid_in_full"), 4)
	var haul: BoxHaul = tree.current_scene.get_node(^"World/BoxHaul")
	assert_true(haul.visible)
	assert_eq(haul.boxes().size(), 4)
	var gloves: Sprite2D = tree.current_scene.get_node("World/ShelfGloves")
	assert_true(not gloves.visible, "empty shelf before the invoice")
	assert_true(haul.get_node("Truck").art != null)
	for carton: StoryProp in haul.boxes():
		assert_true(carton.art != null)
	assert_true(not haul.load_box(), "nothing in hand")
	for box: StoryProp in haul.boxes():
		assert_true(haul.pick_up(BoxHaul.box_number(box)))
		assert_true(not haul.pick_up(BoxHaul.box_number(box)), "one box at a time")
		assert_true(haul.load_box())
	assert_eq(Quests.stage(&"paid_in_full"), 5)
	var lines: PackedStringArray = _talk("queens_darius_storefront.txt")
	assert_eq(lines[lines.size() - 2], "SERGIO: You gonna sell those?")
	assert_eq(lines[lines.size() - 1], "DARIUS: You see a price on ’em?")
	assert_true(GameState.party.owns(PAID))
	assert_true(GameState.is_flag_set(&"darius_storefront_open"))
	assert_true(gloves.visible, "the gloves are the first thing on the shelf")


func test_night_shift() -> void:
	_talk("queens_ems_partner.txt", [0])
	assert_true(Quests.is_done(&"tina_personal_story"))
	assert_true(GameState.party.owns(LIGHT))
	assert_true(GameState.is_flag_set(&"completed_tina_personal_story"))


# ---- completion tracking ----------------------------------------------------------------

func test_challenge_log_tracks_every_challenge() -> void:
	var log: PackedStringArray = Challenges.journal()
	assert_eq(log.size(), Challenges.get_all().size())
	assert_eq(Challenges.done_count(), 0)
	_win(&"wrestling_bout_1")
	assert_eq(Challenges.done_count(), 1)
	var row: String = Challenges.journal()[Challenges.get_all().find(Challenges.find(&"wrestling_bout_1"))]
	assert_true(row.contains("1-0") and row.contains("Won"), row)
	var menu := ItemMenu.new()
	tree.root.add_child(menu)
	menu.open()
	var main: PackedStringArray = menu.get_options()
	var at: int = Array(main).find("Challenges (1/%d)..." % Challenges.get_all().size())
	assert_true(at >= 0, "the item menu has the challenge log: %s" % main)
	menu._on_pick(at)
	assert_eq(menu.mode, ItemMenu.Mode.CHALLENGES)
	assert_eq(menu.get_options().size(), Challenges.get_all().size() + 1)
	menu.free()
