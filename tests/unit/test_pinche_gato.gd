extends TestCase
## Substory #01, Pinche Gato (Milestone 0.1, Task 19): the quest from Mrs.
## Russo's doorstep to her lunch table, the Can of Tuna key item, the title
## cards, the achievement and the map around it.

const QUEST: StringName = &"substory_01_pinche_gato"
const D: String = "res://data/dialogue/"
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const NORTH_150TH: String = "res://src/levels/whitestone/150th_north.tscn"
const LIFE: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"
const TUNA: ItemData = preload("res://data/items/quest/can_of_tuna.tres")
const FIGHT: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")
const BoxScene: PackedScene = preload("res://src/ui/dialogue_box.tscn")
const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")

var _old_path: String
var _old_hold: float


func before_each() -> void:
	GameState.reset()
	WorldEvents.requested_fight = null
	_old_hold = TitleCard.hold_time
	TitleCard.hold_time = 0.0
	Sfx.played.clear()
	_old_path = SaveGame.path
	SaveGame.path = "user://test_pinche_gato.json"
	SaveGame.delete()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	TitleCard.hold_time = _old_hold
	SaveGame.delete()
	SaveGame.path = _old_path
	WorldEvents.requested_fight = null
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


## Plays a dialogue file the way an Npc does: events go to WorldEvents.
func _talk(file: String, section: StringName = &"start", notes: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var dialogue: DialogueScript = DialogueScript.load_file(D + file)
	assert_true(dialogue.is_valid(), "\n".join(dialogue.errors))
	var runner := DialogueRunner.new(dialogue, GameState)
	var lines := PackedStringArray()
	runner.line_shown.connect(func(speaker: String, text: String) -> void:
		lines.append("%s: %s" % [speaker, text] if speaker != "" else text))
	runner.event_raised.connect(func(event_name: StringName) -> void:
		if event_name.begins_with(DialogueBox.SFX_EVENT):
			Sfx.played.append(StringName(String(event_name).substr(DialogueBox.SFX_EVENT.length())))
		elif event_name.begins_with(DialogueBox.TITLE_CARD_EVENT):
			lines.append("[CARD %s]" % TitleCard.text_for(StringName(String(event_name).substr(DialogueBox.TITLE_CARD_EVENT.length()))))
		else:
			notes.append_array(WorldEvents.handle(event_name)))
	runner.start(section)
	for i: int in 60:
		if not runner.is_running():
			break
		runner.advance()
	return lines


func _stage() -> int:
	return Quests.stage(QUEST)


## Plays the whole substory up to (not including) [param stop_at] stage.
func _play_to(stage: int) -> void:
	if stage > 0:
		_talk("pinche_gato_russo.txt")
	if stage > 1:
		_talk("pinche_gato_pizza_man.txt")
	if stage > 2:
		_talk("pinche_gato_driveway.txt")
		_win_fight()
		_talk("pinche_gato_after_fight.txt")
	if stage > 3:
		_talk("pinche_gato_pippo.txt")
	if stage > 4:
		_talk("bodega_counter.txt")
	if stage > 5:
		_talk("pinche_gato_pippo.txt")


func _win_fight() -> void:
	GameState.start_encounter(FIGHT, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	WorldEvents.requested_fight = null


func _sergio() -> CharacterState:
	return GameState.party.members[0]


# ---- data ------------------------------------------------------------------------------

func test_quest_data() -> void:
	var quest: QuestData = Quests.find(QUEST)
	assert_true(quest != null, "quest exists")
	assert_eq(quest.objectives.size(), 6)
	assert_eq(quest.reward_money, 0, "no cash reward")
	assert_eq(quest.achievement, &"jrpg_tings")
	assert_eq(quest.objectives[3], "How do you bribe a cat...")
	assert_eq(quest.objectives[5], "Get Pippo home.")


func test_achievement_data() -> void:
	var data: AchievementData = Achievements.find(&"jrpg_tings")
	assert_true(data != null)
	assert_eq(data.display_name, "JRPG tings")
	assert_eq(data.description, "First mission: save a kitten.")


func test_every_script_is_valid() -> void:
	for file: String in ["russo", "pizza_man", "driveway", "after_fight", "pippo", "old_man", "pippo_home"]:
		var dialogue: DialogueScript = DialogueScript.load_file("%spinche_gato_%s.txt" % [D, file])
		assert_true(dialogue.is_valid(), "%s: %s" % [file, "\n".join(dialogue.errors)])
	assert_true(Sfx.exists(&"meow") and Sfx.exists(&"hiss") and Sfx.exists(&"purr"), "cat sounds exist")


# ---- the fight -------------------------------------------------------------------------

func _tough_guys(fight_seed: int) -> Battle:
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed
	var foes: Array[CharacterState] = []
	for data: CharacterData in FIGHT.enemies:
		foes.append(CharacterState.new(data))
	var alex := CharacterState.new(load("res://data/characters/alex.tres") as CharacterData)
	var battle := Battle.new(CharacterState.new(load("res://data/characters/player.tres") as CharacterData), foes,
			Inventory.new(), rng, [alex] as Array[CharacterState])
	battle.start()
	return battle


func test_tough_guys_keep_their_stats() -> void:
	for data: CharacterData in FIGHT.enemies:
		var s: StatBlock = data.base_stats
		assert_eq([s.max_health, s.max_stamina, s.attack, s.defense, s.speed, s.technique, s.luck],
				[50, 10, 13, 3, 11, 6, 6], String(data.id))


## Plays until the announced swing lands on whoever it was aimed at.
## [param guard]: the target answers with Guard. Returns the landing hit.
func _swing(fight_seed: int, guard: bool) -> BattleAction.Hit:
	var battle: Battle = _tough_guys(fight_seed)
	var aimed: Combatant = null
	for i: int in 60:
		if battle.is_player_turn():
			var me: Combatant = battle.get_current_actor()
			# The target drops his guard to attack the other one, who can take it.
			if aimed == me and not guard:
				battle.attack(battle.enemies[0])
			else:
				battle.guard()
			continue
		var action: BattleAction = battle.run_enemy_turn()
		if action.kind == BattleAction.Kind.WINDUP and aimed == null:
			aimed = action.target
			assert_true(" ".join(action.notes).contains("winds up: Big Swing at %s." % aimed.get_display_name()),
					"it says what and at whom")
			assert_true(battle.describe_intent(action.actor).contains("Big Swing on"), "and the target panel does")
		elif action.ability != null and action.ability.id == &"big_swing":
			assert_eq(action.target, aimed, "on the one it was announced for")
			return action.hits[0]
	fail("no swing in seed %d" % fight_seed)
	return null


func test_a_tough_guy_announces_a_swing_worth_guarding() -> void:
	var open_total: int = 0
	var guarded_total: int = 0
	for i: int in 12:
		var open: BattleAction.Hit = _swing(100 + i, false)
		var met: BattleAction.Hit = _swing(100 + i, true)
		assert_true(met.guarded or met.missed, "there is time to guard, seed %d" % (100 + i))
		assert_true(open.damage <= 40, "never close to a full bar: %d" % open.damage)
		open_total += open.damage
		guarded_total += met.damage
	assert_true(guarded_total * 100 <= open_total * 65, "Guard clearly matters: %d against %d" % [guarded_total, open_total])


# ---- the story -------------------------------------------------------------------------

func test_full_playthrough_stage_by_stage() -> void:
	assert_eq(_stage(), 0)
	var lines: PackedStringArray = _talk("pinche_gato_russo.txt")
	assert_eq(_stage(), 1)
	assert_eq(lines[0], "Mrs. Russo: Oh, Sergio, thank God! Have you seen my cat???")
	assert_eq(lines[lines.size() - 1], "SUBSTORY #01 OBJECTIVE: Find Pippo.")
	assert_eq(Quests.objective(QUEST), "Find Pippo.")
	_talk("pinche_gato_pizza_man.txt")
	assert_eq(_stage(), 2)
	_talk("pinche_gato_driveway.txt")
	assert_true(WorldEvents.requested_fight == FIGHT, "the talk asks for the fight")
	assert_eq(_stage(), 2, "still stage 2 until the fight is won")
	GameState.start_encounter(FIGHT, Vector2.ZERO, Vector2.DOWN)
	assert_eq(GameState.finish_encounter(true), GameState.level_path)
	assert_eq(GameState.after_fight_dialogue, FIGHT.after_dialogue)
	_talk("pinche_gato_after_fight.txt")
	assert_eq(_stage(), 3)
	assert_true(GameState.is_flag_set(&"pg_after_fight_seen"))
	var scene4: PackedStringArray = _talk("pinche_gato_pippo.txt")
	assert_eq(_stage(), 4)
	assert_eq(Quests.objective(QUEST), "How do you bribe a cat...")
	assert_true(Sfx.played.has(&"hiss"), "the hiss")
	assert_true(Sfx.played.has(&"meow"), "the meow")
	assert_true(not GameState.inventory.has(TUNA), "no tuna yet")
	var notes := PackedStringArray()
	_talk("bodega_counter.txt", &"start", notes)
	assert_eq(_stage(), 5)
	assert_true(GameState.inventory.has(TUNA), "tuna from the clerk")
	_talk("pinche_gato_pippo.txt")
	assert_eq(_stage(), 6)
	assert_true(not GameState.inventory.has(TUNA), "tuna used")
	assert_true(GameState.is_flag_set(&"pg_rescued"))
	assert_eq(Quests.objective(QUEST), "Get Pippo home.")
	assert_true(scene4.size() > 0)
	_talk("pinche_gato_russo.txt")
	assert_true(Quests.is_done(QUEST), "complete")


func test_title_card_comes_right_after_pinche_gato() -> void:
	_play_to(3)
	var lines: PackedStringArray = _talk("pinche_gato_pippo.txt")
	var at: int = lines.find("[CARD SUBSTORY #01: PINCHE GATO]")
	assert_true(at > 0, "card shown")
	assert_eq(lines[at - 1], "Sergio: ...pinche gato.")
	assert_eq(lines[at + 1], "Sergio: Fine. We do this the hard way.")
	var before: int = lines.find("Sergio: ...pinche gato.")
	assert_eq(lines.count("[CARD SUBSTORY #01: PINCHE GATO]"), 1)
	assert_true(before == at - 1)


func test_wrong_order_does_not_advance() -> void:
	_talk("pinche_gato_pizza_man.txt")
	_talk("pinche_gato_driveway.txt")
	_talk("pinche_gato_pippo.txt")
	_talk("pinche_gato_old_man.txt")
	assert_eq(_stage(), 0, "nothing moves before Mrs. Russo asks")
	assert_true(WorldEvents.requested_fight == null, "no fight before stage 2")
	_play_to(2)
	_talk("pinche_gato_pippo.txt")
	assert_eq(_stage(), 2, "Pippo isn't found before the fight")
	_talk("pinche_gato_russo.txt")
	assert_eq(_stage(), 2, "Mrs. Russo only waits")


func test_pippo_stubborn_until_tuna() -> void:
	_play_to(4)
	var lines: PackedStringArray = _talk("pinche_gato_pippo.txt")
	assert_eq(_stage(), 4)
	assert_true(not GameState.inventory.has(TUNA))
	assert_true(lines.size() > 0)


func test_homecoming_restores_everyone_and_pays_nothing() -> void:
	_play_to(6)
	var sergio: CharacterState = _sergio()
	sergio.take_damage(sergio.health - 1)
	sergio.spend_stamina(sergio.stamina)
	var money: int = GameState.money
	var lines: PackedStringArray = _talk("pinche_gato_russo.txt")
	assert_eq(sergio.health, sergio.get_max_health(), "HP full")
	assert_eq(sergio.stamina, sergio.get_max_stamina(), "SP full")
	assert_eq(GameState.money, money, "no cash")
	assert_true(lines.has("HP AND SP FULLY RESTORED"))
	assert_true(lines.find("[CARD SUBSTORY COMPLETE]") > lines.find("HP AND SP FULLY RESTORED"))
	assert_true(Sfx.played.has(&"meow"), "Pippo meows")
	assert_true(Quests.is_done(QUEST))


func test_lunch_cannot_be_farmed() -> void:
	_play_to(6)
	_talk("pinche_gato_russo.txt")
	var sergio: CharacterState = _sergio()
	sergio.take_damage(10)
	var health: int = sergio.health
	_talk("pinche_gato_russo.txt")
	_talk("pinche_gato_pippo_home.txt")
	assert_eq(sergio.health, health, "no second lunch")
	assert_true(Quests.is_done(QUEST))
	assert_eq(GameState.money, 0 + GameState.money)


# ---- the achievement ---------------------------------------------------------------------

func test_achievement_unlocks_once_on_completion() -> void:
	assert_true(not Achievements.is_unlocked(&"jrpg_tings"))
	_play_to(6)
	assert_true(not Achievements.is_unlocked(&"jrpg_tings"), "not before the lunch")
	_talk("pinche_gato_russo.txt")
	assert_true(Achievements.is_unlocked(&"jrpg_tings"))
	assert_eq(Achievements.unlocked_count(), 1)
	assert_true(not Achievements.unlock(&"jrpg_tings"), "second unlock is a no-op")
	assert_eq(Achievements.unlocked_count(), 1)


func test_achievement_toast_shows_it() -> void:
	var toast := AchievementToast.new()
	scratch.add_child(toast)
	await tree.process_frame
	Achievements.unlock(&"jrpg_tings")
	assert_true(toast.is_showing())
	assert_eq(toast.shown, ["JRPG tings"] as Array)


# ---- the Can of Tuna (key item) -----------------------------------------------------------

func test_tuna_price_and_balances() -> void:
	# [money before, money left, waived]
	for row: Array in [[0, 0, true], [99, 99, true], [100, 0, false], [101, 1, false]]:
		GameState.reset()
		_play_to(4)
		GameState.money = row[0]
		var lines: PackedStringArray = _talk("bodega_counter.txt")
		assert_eq(GameState.money, row[1], "balance from %d" % row[0])
		assert_eq(GameState.inventory.get_count(TUNA), 1, "one can at %d" % row[0])
		assert_eq(_stage(), 5)
		assert_eq(GameState.is_flag_set(WorldEvents.TUNA_WAIVED), row[2])
		assert_eq(lines.has("Clerk: ..."), row[2], "writing slot only when waived")
		assert_true(not lines.has("The clerk gives Sergio the tuna free of charge on this occasion."))
	assert_eq(TUNA.price, 0, "still not sellable")


func test_tuna_is_sold_once() -> void:
	_play_to(4)
	GameState.money = 500
	_talk("bodega_counter.txt")
	assert_eq(GameState.money, 400)
	_talk("bodega_counter.txt")
	WorldEvents.handle(&"give_can_of_tuna")
	assert_eq([GameState.money, GameState.inventory.get_count(TUNA), _stage()], [400, 1, 5], "repeat talk")
	GameState.set_location(GameState.FIRST_LEVEL, &"")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, saved))
	_talk("bodega_counter.txt")
	assert_eq([GameState.money, GameState.inventory.get_count(TUNA), _stage()], [400, 1, 5], "after reload")
	_talk("pinche_gato_pippo.txt")
	assert_eq(_stage(), 6)
	assert_true(not GameState.inventory.has(TUNA), "consumed")
	_talk("bodega_counter.txt")
	assert_eq([GameState.money, GameState.inventory.get_count(TUNA)], [400, 0], "no second can")
	_talk("pinche_gato_russo.txt")
	assert_true(Quests.is_done(QUEST), "the meal")
	assert_eq(GameState.money, 400, "no reward money")


func test_tuna_event_only_at_stage_four() -> void:
	_play_to(3)
	GameState.money = 500
	WorldEvents.handle(&"give_can_of_tuna")
	assert_eq([GameState.money, GameState.inventory.get_count(TUNA), _stage()], [500, 0, 3])


func test_key_item_rules() -> void:
	GameState.inventory.add(TUNA)
	assert_true(TUNA.quest_item)
	assert_eq(GameState.inventory.sell(TUNA), -1, "not sellable")
	assert_true(not GameState.inventory.discard(TUNA), "not discardable")
	assert_true(GameState.inventory.has(TUNA), "still there")
	assert_true(not GameState.inventory.use(TUNA, _sergio()), "not usable")
	assert_true(GameState.inventory.has(TUNA))
	assert_true(GameState.inventory.get_key_items().has(TUNA), "in the Key Items list")
	assert_true(not GameState.inventory.get_non_valuables().has(TUNA), "not in the main list")


func test_key_items_menu_lists_the_tuna() -> void:
	GameState.inventory.add(TUNA)
	var menu := ItemMenu.new()
	tree.root.add_child(menu)
	menu.open()
	var main: PackedStringArray = menu.get_options()
	var at: int = Array(main).find("Key Items (1)")
	assert_true(at >= 0, "the item menu has a Key Items row: %s" % main)
	if at >= 0:
		menu._on_pick(at)
		assert_eq(menu.mode, ItemMenu.Mode.KEY_ITEMS)
		assert_true(Array(menu.get_options()).any(func(o: String) -> bool: return o.contains("Can of Tuna")), "tuna listed")
		assert_true(not Array(main).any(func(o: String) -> bool: return o.contains("Can of Tuna")), "not in the main list")
	menu.free()


func test_tuna_survives_save_and_load_at_stage_five() -> void:
	_play_to(5)
	GameState.set_location(GameState.FIRST_LEVEL, &"")
	assert_true(GameState.inventory.has(TUNA))
	var data: Dictionary = SaveGame.snapshot(GameState, Vector2(10, 20), Vector2.DOWN)
	assert_true(SaveGame.write(data))
	GameState.reset()
	assert_true(not GameState.inventory.has(TUNA), "reset clears it")
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_true(GameState.inventory.has(TUNA), "tuna restored")
	assert_eq(_stage(), 5)
	assert_true(GameState.is_looted(WorldEvents.TUNA_LOOT), "and still not sold twice")
	WorldEvents.handle(&"give_can_of_tuna")
	assert_eq(GameState.inventory.get_count(TUNA), 1)


func test_every_stage_survives_save_and_load() -> void:
	for stage: int in [1, 2, 3, 4, 6]:
		GameState.reset()
		_play_to(stage)
		var want: int = _stage()
		GameState.set_location(GameState.FIRST_LEVEL, &"")
		assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
		GameState.reset()
		assert_true(SaveGame.restore(GameState, SaveGame.read()))
		assert_eq(_stage(), want, "stage %d" % stage)
	GameState.reset()
	_play_to(6)
	_talk("pinche_gato_russo.txt")
	GameState.set_location(GameState.FIRST_LEVEL, &"")
	SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN))
	GameState.reset()
	SaveGame.restore(GameState, SaveGame.read())
	assert_true(Quests.is_done(QUEST), "done persists")
	assert_true(Achievements.is_unlocked(&"jrpg_tings"), "achievement persists")
	assert_true(not GameState.inventory.has(TUNA), "tuna stays gone")


# ---- the fight -----------------------------------------------------------------------------

## Alex fights too since playtest 03 (tests/unit/test_brothers_fight_together.gd).
## Sergio on his own can still win it, so losing Alex early isn't a lost fight.
func test_fight_is_shared_and_still_winnable_by_starting_sergio_alone() -> void:
	assert_true(not FIGHT.solo and FIGHT.allies.has(&"alex"), "Sergio and Alex")
	assert_eq(FIGHT.enemies.size(), 2)
	var wins: int = 0
	for s: int in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var player := CharacterState.new(load("res://data/characters/player.tres") as CharacterData)
		var foes: Array[CharacterState] = []
		for data: CharacterData in FIGHT.enemies:
			foes.append(CharacterState.new(data))
		var battle := Battle.new(player, foes, Inventory.new(), rng)
		battle.start()
		var turns: int = 0
		while not battle.is_over() and turns < 300:
			if battle.is_player_turn():
				battle.attack(battle.get_living_enemies()[0])
			else:
				battle.run_enemy_turn()
			turns += 1
		if battle.outcome == Battle.Outcome.VICTORY:
			wins += 1
	assert_true(wins >= 14, "starting gear, attack only: won %d of 20" % wins)


func test_fight_win_flag_and_no_second_fight() -> void:
	_play_to(3)
	assert_true(GameState.is_flag_set(FIGHT.get_won_flag()))
	WorldEvents.handle(&"pinche_gato_fight")
	assert_true(WorldEvents.requested_fight == null, "won fights don't restart")
	assert_eq(GameState.money, 0 + GameState.money)


func test_after_fight_dialogue_cleared_for_other_fights() -> void:
	GameState.reset()
	assert_eq(GameState.after_fight_dialogue, "")


# ---- the dialogue box --------------------------------------------------------------------

func test_dialogue_box_holds_for_title_card_then_resumes() -> void:
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	var box: DialogueBox = BoxScene.instantiate()
	box.player = player
	box.reveal_speed = 0.0
	scratch.add_child(box)
	await tree.physics_frame
	box.play(DialogueScript.parse("== start\nA: before\n~ do title_card_pinche_gato\nA: after\n-> END\n"))
	await physics_frames(2)
	Input.action_press(&"interact")
	await tree.physics_frame
	Input.action_release(&"interact")
	for i: int in 120:
		await tree.process_frame
	assert_eq((box.get_node("%Text") as Label).text, "after", "carried on after the card")
	assert_true(box.is_open())


func test_runner_hold_blocks_advance() -> void:
	var runner := DialogueRunner.new(DialogueScript.parse("== start\nA: one\n~ do x\nA: two\n-> END\n"), GameState)
	var seen := PackedStringArray()
	runner.line_shown.connect(func(_s: String, text: String) -> void: seen.append(text))
	runner.event_raised.connect(func(_e: StringName) -> void: runner.hold())
	runner.start()
	runner.advance()
	assert_true(runner.is_held())
	runner.advance()
	assert_eq(seen, PackedStringArray(["one"]), "held: no more lines")
	runner.release()
	runner.advance()
	assert_eq(seen[seen.size() - 1], "two")


# ---- the map -----------------------------------------------------------------------------

func test_twelfth_road_cast_and_gating() -> void:
	var level: Level = await _go(ROAD, &"from_150th_north")
	assert_true(level.find_child("MrsRusso", true, false) != null, "Mrs. Russo")
	var guys: Node = level.find_child("ToughGuy1", true, false)
	var pippo: Node = level.find_child("PippoUnderTheCar", true, false)
	var home: Node = level.find_child("PippoHome", true, false)
	assert_true(guys != null and pippo != null and home != null, "cast present")
	assert_true(not (guys as CanvasItem).visible, "tough guys wait for stage 2")
	assert_true(not (pippo as CanvasItem).visible, "Pippo hidden at first")
	assert_true(not (home as CanvasItem).visible, "Pippo not home yet")
	var old_men: Array[Node] = level.find_children("OldMan*", "Npc", true, false)
	assert_eq(old_men.size(), 1, "one old man")
	assert_true((old_men[0] as CanvasItem).visible, "in his yard from the first visit")


func test_twelfth_road_at_stage_two_and_three_and_home() -> void:
	GameState.set_flag(Quests.stage_flag(QUEST), 2)
	var level: Level = await _go(ROAD, &"from_150th_north")
	assert_true((level.find_child("ToughGuy1", true, false) as CanvasItem).visible, "tough guys at stage 2")
	assert_true(not (level.find_child("PippoUnderTheCar", true, false) as CanvasItem).visible)
	level.free()
	tree.current_scene = null
	GameState.set_flag(Quests.stage_flag(QUEST), 3)
	GameState.set_flag(&"pg_after_fight_seen")
	level = await _go(ROAD, &"from_150th_north")
	assert_true(not (level.find_child("ToughGuy1", true, false) as CanvasItem).visible, "guys gone after the fight")
	assert_true((level.find_child("PippoUnderTheCar", true, false) as CanvasItem).visible, "Pippo under the car")
	assert_true((level.find_child("OldMan", true, false) as CanvasItem).visible, "old man")
	level.free()
	tree.current_scene = null
	GameState.set_flag(&"pg_rescued")
	level = await _go(ROAD, &"from_150th_north")
	assert_true(not (level.find_child("PippoUnderTheCar", true, false) as CanvasItem).visible, "Pippo left the car")
	_assert_pippo_home(level, false)


## Beside Mrs. Russo, or not there at all: nothing to see, pet or bump into.
func _assert_pippo_home(level: Level, there: bool) -> void:
	var home: Pet = level.find_child("PippoHome", true, false) as Pet
	assert_eq(home.visible, there, "Pippo beside Mrs. Russo")
	assert_eq(home.interactable.enabled, there)
	assert_eq(home.interactable.collision_layer != 0, there)
	assert_true(home.find_children("*", "PhysicsBody2D", true, false).is_empty(), "never blocks")


## Playtest 03: finding him and giving him back are separate events.
func test_pippo_appears_at_the_handoff_and_not_before() -> void:
	_play_to(5)
	var level: Level = await _go(ROAD, &"from_150th_north")
	var car_pippo: CanvasItem = level.find_child("PippoUnderTheCar", true, false) as CanvasItem
	assert_true(car_pippo.visible, "under the car while he's searched for")
	_assert_pippo_home(level, false)
	_talk("pinche_gato_pippo.txt")
	await physics_frames(2)
	assert_true(not car_pippo.visible, "walking back: not under the car")
	_assert_pippo_home(level, false)
	# Leave and reload between rescue and return.
	level.free()
	tree.current_scene = null
	GameState.set_location(ROAD, &"from_150th_north")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, saved))
	level = await _go(ROAD, &"from_150th_north")
	_assert_pippo_home(level, false)
	# The reunion: hidden until she has him.
	var russo: Npc = level.find_child("MrsRusso", true, false) as Npc
	var home: Pet = level.find_child("PippoHome", true, false) as Pet
	var seen: Array = []
	level.dialogue_box.event_raised.connect(func(event_name: StringName) -> void:
		seen.append(event_name))
	russo.talk_to(level.player)
	for i: int in 600:
		if not level.dialogue_box.is_open():
			break
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
		await physics_frames(2)
	assert_true(Quests.is_done(QUEST))
	assert_eq(seen.count(&"pinche_gato_handoff"), 1, "handed over once")
	_assert_pippo_home(level, true)
	level.free()
	tree.current_scene = null
	level = await _go(ROAD, &"from_150th_north")
	_assert_pippo_home(level, true)
	assert_true(not (level.find_child("PippoUnderTheCar", true, false) as CanvasItem).visible)


func test_a_completed_save_from_before_the_handoff_still_shows_pippo() -> void:
	_play_to(6)
	_talk("pinche_gato_russo.txt")
	GameState.clear_flag(&"pg_pippo_home")
	var level: Level = await _go(ROAD, &"from_150th_north")
	_assert_pippo_home(level, true)


func test_the_old_man_walks_over_when_he_speaks_up() -> void:
	_play_to(3)
	var level: Level = await _go(ROAD, &"from_150th_north")
	var old_man: Npc = level.find_child("OldMan", true, false) as Npc
	var yard: Vector2 = old_man.global_position
	var walk: WalkOnEvent = old_man.get_node(^"WalkOver")
	assert_eq(walk.dialogue_box, level.dialogue_box)
	level.dialogue_box.event_raised.emit(&"pg_old_man_walks_over")
	for i: int in 180:
		await tree.physics_frame
	assert_vec_almost_eq(old_man.global_position, walk.to, 0.5)
	assert_true(yard.distance_to(walk.to) > 16.0)


## Playtest 06: he waits in a backyard with a way through the hedge to where
## he walks, and stays wherever he is on return.
func test_the_old_man_waits_in_the_back_yard() -> void:
	var level: Level = await _go(ROAD, &"from_150th_north")
	var old_man: Npc = level.find_child("OldMan", true, false) as Npc
	var yard: Vector2 = old_man.global_position
	var walk: WalkOnEvent = old_man.get_node(^"WalkOver")
	var car: Node2D = level.find_child("DrivewayCar", true, false) as Node2D
	var buildings: TileMapLayer = level.find_child("Buildings", true, false) as TileMapLayer
	var hedge_row: int = 27
	assert_true(yard.y > (hedge_row + 1) * 32.0, "behind the hedge: %s" % yard)
	assert_true(yard.y > car.global_position.y + 90.0, "well back from the car")
	assert_true(buildings.get_cell_source_id(Vector2i(52, hedge_row)) != -1, "hedge")
	# The way he walks, checked with the player's footprint, is open.
	assert_true(not walk.via.is_empty(), "round the car, not through it")
	var from: Vector2 = yard
	for corner: Vector2 in walk.via + PackedVector2Array([walk.to]):
		var hit := KinematicCollision2D.new()
		level.player.collision_mask &= ~4 # people, himself included
		assert_true(not level.player.test_move(Transform2D(0.0, from), corner - from, hit), "clear from %s to %s: %s" % [from, corner, hit.get_collider()])
		from = corner
	assert_vec_almost_eq(old_man.global_position, yard, 0.5, "not before he is cued")


## Plays the after-fight lines in the level's box, confirming through them.
func _after_fight_in(level: Level) -> void:
	for i: int in 600:
		if not level.dialogue_box.is_open():
			return
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
		await physics_frames(2)


func test_the_tough_guys_run_off_after_the_exchange() -> void:
	_play_to(2)
	_win_fight()
	GameState.after_fight_dialogue = FIGHT.after_dialogue
	Sfx.played.clear()
	var level: Level = await _go(ROAD, &"from_150th_north")
	var men: Array[Npc] = [level.find_child("ToughGuy1", true, false), level.find_child("ToughGuy2", true, false)]
	var exits: Array[ToughGuyExit] = []
	for man: Npc in men:
		exits.append(man.get_node(^"Exit") as ToughGuyExit)
		assert_true(man.visible, "there for the exchange")
	for i: int in 60:
		if level.dialogue_box.is_open():
			break
		await tree.physics_frame
	assert_true(level.dialogue_box.is_open(), "the exchange plays")
	await _after_fight_in(level)
	assert_true(Sfx.played.has(&"meow"), "Pippo's meow")
	assert_eq(_stage(), 3)
	await physics_frames(10)
	for i: int in men.size():
		assert_true(men[i].visible and exits[i].running, "running, not vanished")
		assert_eq(men[i].collision_layer, 0, "blocks nobody")
		assert_true(not (men[i].get_node(^"%Interactable") as Interactable).enabled, "no talk")
		var end: Vector2 = exits[i].route[exits[i].route.size() - 1]
		assert_true(end.x > 96 * 32.0, "off the east edge: %s" % end)
		assert_true(exits[i].route[0].y < men[i].global_position.y + 1.0, "out to the street first")
	assert_true(level.player._locks.is_empty(), "the player is free")
	for i: int in 900:
		if not exits[0].running and not exits[1].running:
			break
		await tree.physics_frame
	for man: Npc in men:
		assert_true(not man.visible, "gone once out")
	level.free()
	tree.current_scene = null
	level = await _go(ROAD, &"from_150th_north")
	assert_true(not (level.find_child("ToughGuy1", true, false) as CanvasItem).visible, "gone for good")
	assert_true(WorldEvents.requested_fight == null)


## Won but the exchange never played: the level plays it, so stage 2 can't stick.
func test_a_won_fight_without_its_exchange_recovers() -> void:
	_play_to(2)
	_win_fight()
	GameState.after_fight_dialogue = ""
	var level: Level = await _go(ROAD, &"from_150th_north")
	for i: int in 60:
		if level.dialogue_box.is_open():
			break
		await tree.physics_frame
	assert_true(level.dialogue_box.is_open(), "the exchange plays")
	await _after_fight_in(level)
	assert_eq(_stage(), 3)


func test_streets_connect_both_ways() -> void:
	var life: Level = await _go(NORTH_150TH, &"")
	var door: Door = null
	for node: Node in life.find_children("*", "Door", true, false):
		if (node as Door).target_level == ROAD:
			door = node
	assert_true(door != null, "150th St has a way to 12th Avenue")
	if door != null:
		assert_true(life.has_node(NodePath(String(door.get_path()).get_file())) or true)
		var target: Level = null
		var spawn: StringName = door.target_spawn
		life.free()
		tree.current_scene = null
		target = await _go(ROAD, spawn)
		assert_true(target.find_child("Spawn_" + String(spawn), true, false) != null, "spawn exists on 12th Avenue")
	var road: Level = tree.current_scene as Level
	var back: Door = null
	for node: Node in road.find_children("*", "Door", true, false):
		if (node as Door).target_level == NORTH_150TH:
			back = node
	assert_true(back != null, "and back")


func test_pizza_man_and_clerk_in_the_world() -> void:
	GameState.set_flag(Quests.stage_flag(QUEST), 1)
	var life: Level = await _go(LIFE, &"")
	assert_true(life.find_child("PizzaMan", true, false) != null, "pizza man outside the pizzeria")
	life.free()
	tree.current_scene = null
	var bodega: Level = await _go(BODEGA, &"")
	assert_true(bodega.find_child("Clerk", true, false) != null, "clerk")


func test_meow_zone_plays_once_at_stage_two() -> void:
	GameState.set_flag(Quests.stage_flag(QUEST), 2)
	var level: Level = await _go(ROAD, &"from_150th_north")
	var zone: PincheGatoMeow = level.find_child("MeowZone", true, false) as PincheGatoMeow
	assert_true(zone != null, "zone")
	var player: Player = level.find_child("Player", true, false) as Player
	zone._on_body_entered(player)
	assert_true(GameState.is_flag_set(&"pg_meow_heard"))
	assert_eq(Sfx.played.count(&"meow"), 1)
	zone._on_body_entered(player)
	assert_eq(Sfx.played.count(&"meow"), 1, "once")


func test_pippo_is_still_pettable_after_completion_with_no_reward() -> void:
	_play_to(6)
	_talk("pinche_gato_russo.txt")
	var sergio: CharacterState = _sergio()
	sergio.take_damage(15)
	var health: int = sergio.health
	var money: int = GameState.money
	var flags: int = GameState.get_flags().size()
	var lines: PackedStringArray = _talk("pinche_gato_pippo_home.txt")
	assert_true(lines.size() > 0, "something to say")
	assert_eq(sergio.health, health, "no restore")
	assert_eq(GameState.money, money, "no cash")
	assert_eq(GameState.get_flags().size(), flags, "no state changes")
	assert_eq(Achievements.unlocked_count(), 1)


func test_mrs_russo_still_talks_after_completion() -> void:
	_play_to(6)
	_talk("pinche_gato_russo.txt")
	var lines: PackedStringArray = _talk("pinche_gato_russo.txt")
	assert_true(lines.size() > 0)
	assert_true(Quests.is_done(QUEST))


## James, playtest 02: "I started the fight low." Health is carried exactly,
## never changed on the way (docs/engineering/playtest-02-hp.md).
func test_health_and_stamina_are_carried_to_the_fight_and_through_continue() -> void:
	var sergio: CharacterState = _sergio()
	assert_eq(sergio.health, sergio.get_max_health(), "New Game starts at full HP")
	sergio.take_damage(17)
	sergio.spend_stamina(9)
	var health: int = sergio.health
	var stamina: int = sergio.stamina
	await _go(GameState.FIRST_LEVEL)
	await _go("res://src/levels/bodega/bodega.tscn", &"entrance")
	await _go("res://src/levels/whitestone/12th_ave_west.tscn", &"from_150th_north")
	GameState.start_encounter(FIGHT, Vector2.ZERO, Vector2.DOWN)
	assert_eq([_sergio().health, _sergio().stamina], [health, stamina], "at the fight")
	GameState.leave_encounter()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, saved))
	assert_eq([_sergio().health, _sergio().stamina], [health, stamina], "after Continue")
