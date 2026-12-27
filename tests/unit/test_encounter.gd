extends TestCase
## Task 17: street encounter round trip, rewards, game over and the title.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ENCOUNTER: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const COLA: ItemData = preload("res://data/items/spark_cola.tres")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _await_scene(path: String, frames: int = 60) -> Node:
	for i: int in frames:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _trigger(level: Node) -> EncounterTrigger:
	return level.find_child("PizzeriaStreetFight", true, false) as EncounterTrigger


func _to_street_outside_pizzeria() -> Level:
	GameState.set_location(STREET, &"pizzeria_front")
	tree.change_scene_to_file(STREET)
	return await _await_scene(STREET) as Level


func _poll(check: Callable, frames: int = 240) -> bool:
	for i: int in frames:
		if check.call():
			return true
		await tree.process_frame
	return check.call()


func test_trigger_waits_for_counter_guy_then_goes_after_win() -> void:
	var level: Level = await _to_street_outside_pizzeria()
	var trigger: EncounterTrigger = _trigger(level)
	assert_true(trigger != null, "placed on the street")
	assert_true(not trigger.is_active() and not trigger.visible, "hidden before talking to the counter guy")
	GameState.set_flag(ENCOUNTER.requires_flag)
	assert_true(trigger.is_active() and trigger.visible, "waiting outside afterwards")
	GameState.set_flag(ENCOUNTER.get_won_flag())
	assert_true(not trigger.visible, "gone once won")


func test_rewards_granted_once() -> void:
	GameState.set_location(STREET, &"")
	GameState.start_encounter(ENCOUNTER, Vector2(10, 20), Vector2.LEFT)
	var money: int = GameState.money
	assert_eq(GameState.finish_encounter(true), STREET, "back to the street")
	assert_eq(GameState.money, money + ENCOUNTER.reward_money)
	assert_eq(GameState.inventory.get_count(COLA), 1)
	assert_true(GameState.is_flag_set(ENCOUNTER.get_won_flag()))
	GameState.start_encounter(ENCOUNTER, Vector2(10, 20), Vector2.LEFT)
	GameState.finish_encounter(true)
	assert_eq(GameState.money, money + ENCOUNTER.reward_money, "not paid twice")
	assert_eq(GameState.inventory.get_count(COLA), 1, "not given twice")


func test_defeat_goes_to_game_over() -> void:
	GameState.start_encounter(ENCOUNTER, Vector2.ZERO, Vector2.DOWN)
	assert_eq(GameState.finish_encounter(false), GameState.GAME_OVER_SCENE)
	assert_true(not GameState.has_return_point)
	assert_true(not GameState.is_flag_set(ENCOUNTER.get_won_flag()))


func test_win_round_trip_keeps_position_flags_and_items() -> void:
	GameState.set_flag(ENCOUNTER.requires_flag)
	GameState.set_flag(&"some_story_flag", 3)
	GameState.inventory.add(SLICE, 2)
	var level: Level = await _to_street_outside_pizzeria()
	var trigger: EncounterTrigger = _trigger(level)
	var player: Player = level.player
	player.global_position = trigger.global_position + Vector2(0, -40)
	player.facing = Vector2.DOWN
	var started_at: Vector2 = player.global_position
	trigger.start(player)
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	assert_true(combat != null, "fight started")
	combat.turn_delay = 0.0
	# Sergio can miss (about 1 time in 125 here), and this test needs his punch
	# to land: fixed rolls.
	combat.battle._rng.seed = 1
	combat.battle.enemies[0].state.take_damage(combat.battle.enemies[0].state.health - 1)
	assert_true(await _poll(func() -> bool: combat.fast_forward(); return combat.mode == CombatScene.Mode.COMMAND), "player's turn")
	var money: int = GameState.money
	combat.choose(0)
	assert_true(await _poll(func() -> bool: combat.fast_forward(); return combat.mode == CombatScene.Mode.ENDED), "won")
	combat.confirm()
	level = await _await_scene(STREET) as Level
	assert_eq(level.player.global_position, started_at, "back where the fight started")
	assert_eq(level.player.facing, Vector2.DOWN)
	assert_eq(GameState.inventory.get_count(SLICE), 2, "items kept")
	assert_eq(GameState.get_flag(&"some_story_flag"), 3, "flags kept")
	assert_eq(GameState.money, money + ENCOUNTER.reward_money, "rewarded")
	assert_true(not _trigger(level).visible, "the enemy is gone")
	assert_true(level.player.controls_enabled, "player can walk")


func test_loss_shows_game_over_then_title() -> void:
	GameState.set_flag(ENCOUNTER.requires_flag)
	var level: Level = await _to_street_outside_pizzeria()
	# Both brothers fight since playtest 03: it's only lost when both are down.
	for member: CharacterState in GameState.party.members:
		member.take_damage(member.health - 1)
	_trigger(level).start(level.player)
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	combat.turn_delay = 0.0
	assert_eq(combat.battle.party.size(), 2, "Sergio and Alex")
	var fighting: Array[CombatScene.Mode] = [CombatScene.Mode.COMMAND, CombatScene.Mode.ENDED]
	for turn: int in 40:
		assert_true(await _poll(func() -> bool: combat.fast_forward(); return fighting.has(combat.mode)), "someone's turn")
		if combat.mode == CombatScene.Mode.ENDED:
			break
		combat.choose(2)
	assert_eq(combat.mode, CombatScene.Mode.ENDED, "lost")
	assert_eq(combat.battle.outcome, Battle.Outcome.DEFEAT)
	combat.confirm()
	var game_over: GameOverScreen = await _await_scene(GameState.GAME_OVER_SCENE) as GameOverScreen
	assert_true(game_over != null, "game over screen")
	game_over.to_title()
	assert_true(await _await_scene(GameState.TITLE_SCENE) != null, "title screen")


func test_title_new_game_starts_fresh_in_the_prologue() -> void:
	GameState.add_money(999)
	GameState.set_flag(&"old_flag")
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	var title: TitleScreen = await _await_scene(GameState.TITLE_SCENE) as TitleScreen
	title.choose(0)
	assert_true(await _await_scene(GameState.NEW_GAME_LEVEL) != null, "in the 1990 prologue")
	assert_eq(GameState.money, GameState.STARTING_MONEY, "reset")
	assert_true(not GameState.is_flag_set(&"old_flag"))


func test_title_is_the_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), GameState.TITLE_SCENE)


func test_walking_up_the_sidewalk_past_freddys_does_not_go_inside() -> void:
	var level: Level = await _to_street_outside_pizzeria()
	Input.action_press(&"move_up")
	for i: int in 40:
		await tree.physics_frame
	Input.action_release(&"move_up")
	assert_eq(tree.current_scene, level, "still on the street")
	assert_true(level.player.global_position.y < 55 * 32, "walked past the door")
