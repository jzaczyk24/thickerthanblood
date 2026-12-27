extends TestCase
## The results screen (Playtest 05 section 3): it shows the one record of
## what a fight paid, one confirm reveals it, a fresh one leaves, and
## nothing is ever paid twice.

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const DRIVEWAY: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")
const LEVEL: String = GameStateNode.FIRST_LEVEL

var _old_path: String


func before_each() -> void:
	GameState.reset()
	GameState.set_location(LEVEL, &"")
	_old_path = SaveGame.path
	SaveGame.path = "user://test_results_screen.json"
	SaveGame.delete()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	SaveGame.delete()
	SaveGame.path = _old_path
	MusicManager.stop(0.0)
	GameState.reset()


func _fight(fight: EncounterData) -> CombatScene:
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	tree.change_scene_to_file(GameState.COMBAT_SCENE)
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is CombatScene and tree.current_scene.is_node_ready():
			break
	var combat: CombatScene = tree.current_scene as CombatScene
	combat.turn_delay = 0.0
	return combat


func _end(combat: CombatScene, won: bool = true) -> void:
	for i: int in 240:
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.COMMAND:
			break
		await tree.process_frame
	if won:
		for foe: Combatant in combat.battle.enemies:
			foe.state.take_damage(foe.state.health)
	else:
		for member: Combatant in combat.battle.party:
			member.state.take_damage(member.state.health)
	combat.battle._check_end()
	for i: int in 240:
		if combat.mode == CombatScene.Mode.ENDED:
			return
		await tree.process_frame
	fail("never ended")


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _left_the_fight() -> bool:
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is Level:
			return true
	return false


func test_it_shows_both_brothers_and_what_was_really_paid() -> void:
	var combat: CombatScene = await _fight(STREET)
	await _end(combat)
	var screen: ResultsScreen = combat.results_screen
	assert_true(screen != null and screen.is_revealed(), "up, and complete with no delay")
	var text: String = screen.get_text()
	for wanted: String in ["VICTORY    +40 XP EACH", "Sergio", "Alex", "LV 1", "$5.00", "Spark Cola ×1",
			"Before", "After"]:
		assert_true(text.contains(wanted), "%s in:\n%s" % [wanted, text])
	assert_true(not text.contains("LEVEL UP") and not text.contains("Unlocked\nNone"))
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY + 500)


func test_the_first_confirm_reveals_and_a_fresh_one_leaves() -> void:
	var combat: CombatScene = await _fight(STREET)
	GameState.player.gain_xp(0)
	await _end(combat)
	var screen: ResultsScreen = combat.results_screen
	screen.reveal_seconds = 100.0
	screen.show_results(screen.results)
	assert_true(not screen.is_revealed())
	# Held down: one press, however long, never both reveals and leaves.
	Input.action_press(&"interact")
	await physics_frames(10)
	assert_true(screen.is_revealed(), "revealed")
	assert_true(tree.current_scene == combat, "still here")
	Input.action_release(&"interact")
	await physics_frames(2)
	await _tap(&"interact")
	assert_true(await _left_the_fight(), "a fresh press leaves")
	assert_eq(GameState.player.xp, 40, "paid once")
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY + 500)


func test_the_xp_runs_up_through_every_level() -> void:
	GameState.player.gain_xp(0)
	var combat: CombatScene = await _fight(STREET)
	await _end(combat)
	var screen: ResultsScreen = combat.results_screen
	var record: BattleResults = screen.results
	var sergio: BattleResults.Member = record.get_member(&"player")
	sergio.xp_after = sergio.curve.get_xp_for(4) + 3
	sergio.level_after = 4
	screen.reveal_seconds = 1.0
	screen.show_results(record)
	var seen: Dictionary = {}
	for i: int in 40:
		screen._process(0.03)
		for level: int in [2, 3, 4]:
			if screen.get_text().contains("LV 1 → %d" % level):
				seen[level] = true
	assert_true(screen.is_revealed())
	assert_eq(seen.keys(), [2, 3, 4])
	assert_true(screen.get_text().contains("LEVEL UP"))


func test_leaving_mid_reveal_to_the_title_and_continuing_pays_nothing_twice() -> void:
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	var combat: CombatScene = await _fight(DRIVEWAY)
	await _end(combat)
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	await physics_frames(10)
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_eq(GameState.player.xp, 0, "the unsaved fight never happened")
	assert_true(GameState.last_results == null and GameState.encounter == null)


func test_the_driveway_talk_follows_the_screen_exactly_once() -> void:
	var combat: CombatScene = await _fight(DRIVEWAY)
	await _end(combat)
	assert_eq(GameState.after_fight_dialogue, DRIVEWAY.after_dialogue, "waiting for the level")
	combat.confirm()
	assert_true(await _left_the_fight())
	var level: Level = tree.current_scene as Level
	await physics_frames(6)
	assert_true(level.dialogue_box.is_open(), "the lines play")
	assert_eq(GameState.after_fight_dialogue, "", "once")


func test_a_rematch_shows_no_rewards() -> void:
	var first: CombatScene = await _fight(STREET)
	await _end(first)
	first.confirm()
	await _left_the_fight()
	var again: CombatScene = await _fight(STREET)
	await _end(again)
	var text: String = again.results_screen.get_text() if again.results_screen != null else ""
	assert_true(text.contains("+0 XP EACH") and text.contains("No cash or items"), text)
	assert_true(not text.contains("→"), "no level arrow without a level: " + text)
	assert_true(not text.contains("Spark Cola") and not text.contains("$5.00"), text)


func test_defeat_keeps_its_own_outcome() -> void:
	var combat: CombatScene = await _fight(STREET)
	await _end(combat, false)
	assert_true(combat.results_screen == null)
	assert_eq(combat.get_message(), "Defeated...")
	combat.confirm()
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is GameOverScreen:
			break
	assert_true(tree.current_scene is GameOverScreen)


func test_four_fighters_fit_and_long_lists_go_to_a_details_page() -> void:
	var fighters: Array[CharacterState] = []
	for id: String in ["player", "alex", "tina", "darius"]:
		fighters.append(CharacterState.new(load("res://data/characters/%s.tres" % id)))
	var record := BattleResults.new(STREET, BattleResults.Outcome.VICTORY, fighters)
	for state: CharacterState in fighters:
		state.gain_xp(state.curve.get_xp_for(3))
	for i: int in 8:
		record.unlocks.append("Placeholder unlock line number %d with a long tail" % i)
	record.close()
	var screen := ResultsScreen.new()
	screen.reveal_seconds = 0.0
	scratch.add_child(screen)
	screen.show_results(record, PackedStringArray(), PackedStringArray([record.unlocks[0]]))
	for name_: String in ["Sergio", "Alex", "Tina", "Darius"]:
		assert_true(screen.get_text().contains(name_), name_)
	assert_true(screen.has_details() and screen.get_text().contains("See details"))
	Input.action_press(&"menu_next")
	screen.page_from_input()
	assert_eq(screen.get_page(), 1)
	var text: String = screen.get_text()
	assert_true(text.contains("number 7"), text)
	assert_true(not text.contains("number 0"), "a line shown elsewhere is left out")
