extends TestCase
## Playtest 03, item 1: Alex fights beside Sergio, each one commanded by the
## player, in the street fight outside the pizzeria and the driveway fight in
## Substory #01. Both fights are played from the map with a simulated
## controller (joypad events through the input map; no physical device),
## then back on the map, saved and continued. Solo encounters stay solo.

const STREET: String = GameStateNode.FIRST_LEVEL
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const STREET_FIGHT: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const DRIVEWAY_FIGHT: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")
const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const QUEST: StringName = &"substory_01_pinche_gato"

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_brothers.json"
	SaveGame.delete()
	WorldEvents.requested_fight = null
	GameState.reset()


func after_each() -> void:
	SaveGame.delete()
	SaveGame.path = _old_path
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	WorldEvents.requested_fight = null
	MusicManager.stop(0.0)
	GameState.reset()


func _await_scene(path: String, frames: int = 300) -> Node:
	for i: int in frames:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path) as Level


## One press and release of [param button] on a simulated controller.
func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		# Input is flushed on process frames; headless can run several physics
		# ticks without one, and a release the game never saw holds the guard.
		await tree.process_frame
		await physics_frames(2)


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


## Moves the menu cursor to [param row] with the D-pad and presses A.
func _pad_pick(combat: CombatScene, row: int) -> void:
	for i: int in combat.get_options().size():
		if combat._selected == row:
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(combat._selected, row, "the D-pad reached the row")
	await _pad(JOY_BUTTON_A)


## Waits for someone's command menu (their id), or &"" once the fight is over.
func _next_turn(combat: CombatScene) -> StringName:
	for i: int in 600:
		# The ATB clock runs in real time (ADR 0037): skip to the next event.
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.ENDED:
			return &""
		if combat.mode == CombatScene.Mode.COMMAND:
			return combat.battle.get_current_actor().state.data.id
		await tree.process_frame
	fail("the fight stalled in mode %d" % combat.mode)
	return &""


func _bond_points() -> int:
	return GameState.progression.points(&"sergio_alex")


## Plays [param combat] with the controller. The first turn of each brother
## is checked closely: Sergio attacks the last enemy, Alex uses Watch Your
## Tone on them. Then both attack to the end.
func _play_with_pad(combat: CombatScene, foes: int) -> void:
	combat.turn_delay = 0.0
	combat.battle._rng.seed = 11
	assert_eq(combat.battle.party.size(), 2, "both brothers, nobody else")
	assert_eq(combat.battle.enemies.size(), foes, "enemies unchanged")
	assert_eq(combat.battle.party[0].state, GameState.player, "Sergio's own state")
	assert_eq(combat.battle.party[1].state, GameState.party.get_member(&"alex"), "Alex's own state")
	for member: Combatant in combat.battle.party:
		assert_true(combat._party_rows.has(member) and combat._sprites[member].visible,
				"%s has a row and a sprite" % member.get_display_name())
	var commanded: Dictionary[StringName, int] = {}
	var who: StringName = await _next_turn(combat)
	assert_true(combat.battle.party.all(func(c: Combatant) -> bool:
			return combat.battle.get_turn_order().has(c)), "both in the turn order")
	while who != &"" and commanded.values().reduce(func(a: int, b: int) -> int: return a + b, 0) < 80:
		var actor: Combatant = combat.battle.get_current_actor()
		assert_eq(combat._menu_title.text, actor.get_display_name(), "the menu says whose turn it is")
		var first: bool = not commanded.has(who)
		commanded[who] = commanded.get(who, 0) + 1
		if first and who == &"alex":
			await _alex_uses_a_skill(combat, actor)
		else:
			await _attack(combat, actor, first)
		who = await _next_turn(combat)
	assert_true(commanded.get(&"player", 0) > 0 and commanded.get(&"alex", 0) > 0,
			"a command issued as each brother: %s" % commanded)


func _attack(combat: CombatScene, actor: Combatant, closely: bool) -> void:
	var living: Array[Combatant] = combat.battle.get_living_enemies()
	var target: Combatant = living[living.size() - 1]
	var before: int = target.state.health
	var acted: Array[BattleAction] = []
	var note := func(action: BattleAction) -> void: acted.append(action)
	combat.battle.action_resolved.connect(note)
	await _pad_pick(combat, 0)
	if living.size() > 1:
		assert_eq(combat.mode, CombatScene.Mode.TARGET, "asks who to hit")
		assert_eq(combat.get_options().size(), living.size(), "one row per enemy standing")
		await _pad_pick(combat, living.size() - 1)
	combat.battle.action_resolved.disconnect(note)
	assert_true(not acted.is_empty() and acted[0].actor == actor, "it was %s's action" % actor.get_display_name())
	if closely and not acted.is_empty():
		var hit: BattleAction.Hit = acted[0].hits[0]
		assert_eq(hit.target, target, "the chosen enemy is the one attacked")
		assert_true(hit.missed or target.state.health < before, "and takes the damage")


func _alex_uses_a_skill(combat: CombatScene, alex: Combatant) -> void:
	var living: Array[Combatant] = combat.battle.get_living_enemies()
	var target: Combatant = living[living.size() - 1]
	var acted: Array[BattleAction] = []
	var note := func(action: BattleAction) -> void: acted.append(action)
	await _pad_pick(combat, 1)
	assert_eq(combat.mode, CombatScene.Mode.SKILL, "Alex's skills")
	var row: int = -1
	for i: int in combat._skills.size():
		if combat._skills[i].display_name == "Watch Your Tone":
			row = i
	assert_true(row >= 0, "Watch Your Tone is one of his")
	var cost: int = alex.cost_of(combat._skills[row])
	var alex_sp: int = alex.state.stamina
	var sergio_sp: int = GameState.player.stamina
	combat.battle.action_resolved.connect(note)
	await _pad_pick(combat, row)
	if living.size() > 1:
		assert_eq(combat.mode, CombatScene.Mode.TARGET, "asks who")
		await _pad_pick(combat, living.size() - 1)
	combat.battle.action_resolved.disconnect(note)
	assert_true(not acted.is_empty() and acted[0].actor == alex and acted[0].hits[0].target == target, "used on the chosen enemy")
	assert_true(cost > 0)
	assert_eq(alex.state.stamina, alex_sp - cost, "Alex pays for it")
	assert_eq(GameState.player.stamina, sergio_sp, "Sergio doesn't")


## After the win: both brothers' HP and SP on the map are what the fight left
## them, Alex stands beside Sergio, and Continue brings the same numbers back.
func _check_return_and_continue(level_path: String, left: Array[int], stood_at: Vector2) -> void:
	var level: Level = await _await_scene(level_path) as Level
	assert_vec_almost_eq(level.player.global_position, stood_at, 0.5, "Sergio is back where it started")
	assert_eq(_vitals(), left, "HP and SP carried back to the map")
	var alex: Follower = level.get_node(^"World/Alex") as Follower
	assert_true(alex.visible and alex.leader == level.player, "Alex is following")
	assert_true(alex.global_position.distance_to(level.player.global_position) <= alex.follow_distance + 1.0, "right behind him")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)))
	GameState.reset()
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	var title: TitleScreen = await _await_scene(GameState.TITLE_SCENE) as TitleScreen
	assert_eq(title._options[0], "CONTINUE")
	title.choose(0)
	await _await_scene(level_path)
	assert_eq(_vitals(), left, "and through Continue")


func _vitals() -> Array[int]:
	var out: Array[int] = []
	for id: StringName in [&"player", &"alex"] as Array[StringName]:
		var member: CharacterState = GameState.party.get_member(id)
		out.append_array([member.health, member.stamina] if member != null else [-1, -1])
	return out


# ---- the two fights, start to finish -----------------------------------------------------

func test_street_fight_with_a_controller() -> void:
	GameState.set_flag(STREET_FIGHT.requires_flag)
	var level: Level = await _go(STREET, &"pizzeria_front")
	assert_eq(_vitals(), [100, 30, 100, 36] as Array[int], "both at full from New Game")
	var trigger: EncounterTrigger = level.find_child("PizzeriaStreetFight", true, false) as EncounterTrigger
	level.player.global_position = trigger.global_position + Vector2(0, -90)
	await physics_frames(3)
	# Walk into him with the stick.
	_stick(JOY_AXIS_LEFT_Y, 1.0)
	for i: int in 240:
		if GameState.encounter != null:
			break
		await tree.physics_frame
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	assert_eq(GameState.encounter, STREET_FIGHT, "walking into him starts it")
	var stood_at: Vector2 = GameState.return_position
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	var money: int = GameState.money
	await _play_with_pad(combat, 1)
	assert_eq(combat.battle.outcome, Battle.Outcome.VICTORY)
	var left: Array[int] = _vitals()
	assert_true(left != ([100, 30, 100, 36] as Array[int]), "it cost them something")
	await _pad(JOY_BUTTON_A)
	level = await _await_scene(STREET) as Level
	assert_eq(GameState.money, money + STREET_FIGHT.reward_money, "paid")
	assert_true(not (level.find_child("PizzeriaStreetFight", true, false) as EncounterTrigger).is_active(), "resolved once")
	await _check_return_and_continue(STREET, left, stood_at)
	level = tree.current_scene as Level
	assert_true(not (level.find_child("PizzeriaStreetFight", true, false) as EncounterTrigger).is_active(), "and still gone after Continue")


func test_driveway_fight_with_a_controller() -> void:
	GameState.set_flag(Quests.stage_flag(QUEST), 2)
	var level: Level = await _go(ROAD, &"from_150th_north")
	var guy: Npc = level.find_child("ToughGuy1", true, false) as Npc
	var stood_at: Vector2 = guy.global_position + Vector2(0, 40)
	level.player.global_position = stood_at
	level.player.facing = Vector2.UP
	await physics_frames(3)
	# Talk to him and read through to the fight.
	for i: int in 80:
		if GameState.encounter != null:
			break
		await _pad(JOY_BUTTON_A)
	assert_eq(GameState.encounter, DRIVEWAY_FIGHT, "the conversation starts it")
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	await _play_with_pad(combat, 2)
	assert_eq(combat.battle.outcome, Battle.Outcome.VICTORY)
	var left: Array[int] = _vitals()
	await _pad(JOY_BUTTON_A)
	level = await _await_scene(ROAD) as Level
	# James's lines after the win still play, once, and move the quest on.
	for i: int in 60:
		if not level.dialogue_box.is_open() and GameState.is_flag_set(&"pg_after_fight_seen"):
			break
		await _pad(JOY_BUTTON_A)
	assert_eq(Quests.stage(QUEST), 3, "on to Pippo")
	WorldEvents.handle(&"pinche_gato_fight")
	assert_true(WorldEvents.requested_fight == null, "resolved once")
	await _check_return_and_continue(ROAD, left, stood_at)


# ---- who fights --------------------------------------------------------------------------

func test_only_these_two_encounters_bring_alex() -> void:
	assert_eq(STREET_FIGHT.allies, [&"alex"] as Array[StringName])
	assert_eq(DRIVEWAY_FIGHT.allies, [&"alex"] as Array[StringName])
	assert_true(not STREET_FIGHT.solo and not DRIVEWAY_FIGHT.solo)
	GameState.join_party(&"alex")
	var checked: int = 0
	for file: String in ResourceLoader.list_directory("res://data/encounters/challenges"):
		var bout: EncounterData = load("res://data/encounters/challenges/" + file) as EncounterData
		assert_true(bout.solo and GameState.get_encounter_allies(bout).is_empty(), "%s stays solo" % file)
		checked += 1
	assert_eq(checked, 11)


func test_a_solo_fight_leaves_alex_out_of_the_battle_and_the_bond() -> void:
	GameState.join_party(&"alex")
	var bout: EncounterData = load("res://data/encounters/challenges/whitestone_mastery.tres")
	var points: int = _bond_points()
	GameState.set_location(STREET, &"")
	GameState.start_encounter(bout, Vector2.ZERO, Vector2.DOWN)
	tree.change_scene_to_file(GameState.COMBAT_SCENE)
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	assert_eq(combat.battle.party.size(), 1, "Sergio alone")
	GameState.finish_encounter(true)
	assert_eq(_bond_points(), points, "no shared fight")
	GameState.start_encounter(STREET_FIGHT, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	assert_true(_bond_points() > points, "fighting together is one")


func test_solo_wins_over_allies() -> void:
	var fight := EncounterData.new()
	fight.allies = [&"alex", &"nobody_by_that_name", &"player"] as Array[StringName]
	assert_eq(GameState.get_encounter_allies(fight), [GameState.party.get_member(&"alex")] as Array[CharacterState])
	fight.solo = true
	assert_true(GameState.get_encounter_allies(fight).is_empty())


func test_alex_joins_in_whitestone_not_in_1990() -> void:
	await _go("res://src/levels/prologue/bakery.tscn")
	assert_true(GameState.party.get_member(&"alex") == null, "1990")
	await _go(STREET)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	assert_true(alex != null, "2002")
	alex.take_damage(20)
	await _go(ROAD, &"from_150th_north")
	assert_eq(GameState.party.members.size(), 2, "once")
	assert_eq(GameState.party.get_member(&"alex").health, 80, "the same Alex on the next street")


# ---- victory, defeat, getting up -----------------------------------------------------------

func _battle(seed_: int) -> Battle:
	var foes: Array[CharacterState] = []
	for data: CharacterData in DRIVEWAY_FIGHT.enemies:
		foes.append(CharacterState.new(data))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return Battle.new(GameState.player, foes, GameState.inventory, rng, GameState.get_encounter_allies(DRIVEWAY_FIGHT))


func test_one_brother_down_is_not_a_defeat() -> void:
	var battle: Battle = _battle(2)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	GameState.player.take_damage(GameState.player.health)
	battle.start()
	assert_true(not battle.is_over(), "Alex carries on")
	alex.take_damage(alex.health)
	battle._check_end()
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT, "both down is")


func test_whoever_went_down_gets_up_after_the_win() -> void:
	for id: StringName in [&"player", &"alex"] as Array[StringName]:
		GameState.reset()
		GameState.set_location(ROAD, &"")
		GameState.start_encounter(DRIVEWAY_FIGHT, Vector2.ZERO, Vector2.DOWN)
		GameState.get_encounter_allies(DRIVEWAY_FIGHT)
		var member: CharacterState = GameState.party.get_member(id)
		member.take_damage(member.health)
		assert_eq(GameState.finish_encounter(true), ROAD)
		assert_eq(member.health, 1, "%s is back up" % id)


# ---- recovery and saves --------------------------------------------------------------------

func test_the_item_menu_feeds_alex() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	alex.take_damage(50)
	GameState.player.take_damage(50)
	GameState.inventory.add(SLICE)
	var menu := ItemMenu.new()
	tree.root.add_child(menu)
	menu.open()
	menu._on_pick((menu._rows as Array).find("items"))
	menu._on_pick(0)
	assert_eq(menu.mode, ItemMenu.Mode.PICK, "asks which brother")
	assert_eq(menu.get_options(), PackedStringArray(["Sergio", "Alex"]))
	menu._on_pick(1)
	assert_eq(alex.health, 80, "Alex ate it")
	assert_eq(GameState.player.health, 50, "Sergio didn't")
	assert_true(menu.get_message().contains("Alex"), menu.get_message())
	menu.free()


func test_mrs_russos_lunch_restores_both() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	for member: CharacterState in GameState.party.members:
		member.take_damage(40)
		member.spend_stamina(20)
	WorldEvents.handle(&"pinche_gato_lunch")
	assert_eq(_vitals(), [100, 30, 100, 36] as Array[int])
	assert_true(alex.is_full_health())


func test_a_save_from_before_alex_fought_loads_with_him_at_full() -> void:
	GameState.set_location(STREET, &"")
	GameState.player.take_damage(35)
	var old: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2(912, 2560), Vector2.LEFT)))
	assert_eq((old["members"] as Array).size(), 1, "an old save only has Sergio")
	GameState.reset()
	assert_true(SaveGame.restore(GameState, old))
	tree.change_scene_to_file(STREET)
	await _await_scene(STREET)
	assert_eq(_vitals(), [65, 30, 100, 36] as Array[int], "Sergio as saved, Alex at full")
