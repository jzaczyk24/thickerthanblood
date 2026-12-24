extends TestCase
## The record of what a finished fight paid (ADR 0040): it matches what the
## party really received, is handed over once and is never written twice.

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const DRIVEWAY: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")
const COLA: ItemData = preload("res://data/items/spark_cola.tres")
const LEVEL: String = GameStateNode.FIRST_LEVEL
const WATCH: String = "res://data/equipment/heirlooms/ettores_watch.tres"


func before_each() -> void:
	GameState.reset()
	GameState.set_location(LEVEL, &"")


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _finish(fight: EncounterData, won: bool = true, stats: Dictionary = {}) -> BattleResults:
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	GameState.last_battle = stats
	GameState.finish_encounter(won)
	return GameState.take_results()


func test_a_first_win_records_exactly_what_was_paid() -> void:
	var money: int = GameState.money
	var results: BattleResults = _finish(STREET)
	assert_eq(results.encounter_id, STREET.id)
	assert_eq(results.outcome, BattleResults.Outcome.VICTORY)
	assert_true(results.is_win() and results.first_win)
	assert_eq(results.money, GameState.money - money)
	assert_eq(results.money, STREET.reward_money)
	var recorded: int = 0
	for entry: BattleResults.ItemCount in results.items:
		assert_eq(entry.count, GameState.inventory.get_count(entry.item), entry.item.display_name)
		recorded += 1
	assert_eq(recorded, GameState.inventory.get_items().size(), "every item in the bag")
	assert_true(GameState.inventory.has(COLA))
	assert_eq(results.members.size(), 2)
	for id: StringName in [&"player", &"alex"] as Array[StringName]:
		var share: BattleResults.Member = results.get_member(id)
		assert_eq([share.xp_before, share.xp_gained, share.xp_after], [0, 40, 40])
		assert_true(not share.leveled_up())
		assert_eq(share.stat_gains.max_health, 0)
	assert_eq(results.get_member(&"player").display_name, "Sergio")
	assert_true(results.get_member(&"tina") == null)


func test_a_level_up_records_levels_and_stat_gains() -> void:
	_finish(STREET)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	alex.take_damage(alex.health)
	GameState.party.acquire(load(WATCH) as ItemData)
	GameState.party.equip(GameState.player, load(WATCH) as EquipmentData)
	var results: BattleResults = _finish(DRIVEWAY)
	var sergio: BattleResults.Member = results.get_member(&"player")
	assert_true(sergio.leveled_up())
	assert_eq([sergio.level_before, sergio.level_after], [1, 2])
	assert_eq([sergio.stats_before.max_health, sergio.stats_after.max_health], [100, 107], "without the watch")
	assert_eq(sergio.stat_gains.max_health, 7)
	assert_eq(sergio.stat_gains.attack, 1)
	assert_eq(sergio.stat_gains.speed, 0)
	assert_true(not sergio.fell)
	var fallen: BattleResults.Member = results.get_member(&"alex")
	assert_true(fallen.fell)
	assert_eq([fallen.xp_gained, fallen.level_after], [60, 2])


func test_taken_once_and_never_written_twice() -> void:
	GameState.start_encounter(STREET, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	var record: BattleResults = GameState.last_results
	var money: int = GameState.money
	GameState.finish_encounter(true)
	assert_eq(GameState.last_results, record, "no fight in progress: same record")
	assert_eq(GameState.money, money)
	assert_eq(GameState.player.xp, 40)
	GameState.add_money(100)
	GameState.award_item(COLA)
	assert_eq(record.money, STREET.reward_money, "closed: later income isn't the fight's")
	assert_eq(GameState.take_results(), record)
	assert_true(GameState.take_results() == null and GameState.last_results == null)


func test_a_replay_records_an_empty_win() -> void:
	_finish(STREET)
	var again: BattleResults = _finish(STREET)
	assert_true(again.is_win() and not again.first_win)
	assert_eq(again.money, 0)
	assert_true(again.items.is_empty())
	assert_eq(again.get_member(&"player").xp_gained, 0)


func test_a_negotiated_win_pays_the_same() -> void:
	var results: BattleResults = _finish(STREET, true, {"peaceful": true})
	assert_eq(results.outcome, BattleResults.Outcome.NEGOTIATED)
	assert_true(results.is_win() and results.first_win)
	assert_eq(results.get_member(&"alex").xp_gained, STREET.xp_reward)
	assert_eq(results.money, STREET.reward_money)


func test_losing_and_leaving_record_nothing_gained() -> void:
	var lost: BattleResults = _finish(STREET, false)
	assert_eq(lost.outcome, BattleResults.Outcome.DEFEAT)
	GameState.start_encounter(STREET, Vector2.ZERO, Vector2.DOWN)
	GameState.leave_encounter()
	var left: BattleResults = GameState.take_results()
	assert_eq(left.outcome, BattleResults.Outcome.ESCAPED)
	for results: BattleResults in [lost, left] as Array[BattleResults]:
		assert_true(not results.is_win() and not results.first_win)
		assert_eq(results.money, 0)
		assert_true(results.items.is_empty() and results.unlocks.is_empty())
		assert_eq(results.get_member(&"player").xp_gained, 0)


func test_a_unique_piece_already_owned_is_not_listed() -> void:
	var fight := EncounterData.new()
	fight.id = &"test_unique"
	fight.solo = true
	fight.reward_items = [load(WATCH) as ItemData, COLA, COLA] as Array[ItemData]
	GameState.party.acquire(load(WATCH) as ItemData)
	var results: BattleResults = _finish(fight)
	assert_eq(results.items.size(), 1)
	assert_eq([results.items[0].item, results.items[0].count], [COLA, 2])


func test_challenges_record_their_own_rewards() -> void:
	var bout: ChallengeData = Challenges.find(&"whitestone_mastery")
	GameState.progression.set_training(&"whitestone", Progression.find_training(&"whitestone").steps - 1)
	var stats: Dictionary = {"counters": 99, "items_used": bout.min_items_used}
	var money: int = GameState.money
	var results: BattleResults = _finish(bout.encounter, true, stats)
	assert_true(Challenges.is_done(bout.id))
	assert_true(results.first_win)
	assert_eq(results.money, GameState.money - money)
	assert_true(results.unlocks.has("Challenge complete · %s" % bout.title), str(results.unlocks))
	assert_true(results.unlocks.size() > 1, "the finished lessons too")
	for item: ItemData in bout.reward_items:
		assert_true(results.items.any(func(e: BattleResults.ItemCount) -> bool: return e.item == item), item.display_name)
	money = GameState.money
	var rematch: BattleResults = _finish(bout.encounter, true, stats)
	assert_true(not rematch.first_win)
	assert_eq(rematch.money, GameState.money - money)
	assert_true(rematch.unlocks.is_empty())


func test_a_win_that_breaks_the_rules_leaves_the_first_win_open() -> void:
	var bout: ChallengeData = null
	for challenge: ChallengeData in Challenges.get_all():
		if challenge.min_counters > 0:
			bout = challenge
	assert_true(bout != null, "some bout counts counters")
	assert_true(not _finish(bout.encounter, true, {}).first_win)
	assert_true(_finish(bout.encounter, true, {"counters": 99, "items_used": bout.min_items_used}).first_win)


func test_bond_ranks_are_unlocks() -> void:
	var bond: BondData = Progression.find_bond(&"sergio_alex")
	GameState.progression.add_points(bond.id, bond.rank_points[0] - 1)
	var results: BattleResults = _finish(STREET)
	assert_true(results.unlocks.size() > 0 and results.unlocks[0].contains("rank 1"), str(results.unlocks))


func test_a_new_game_a_load_and_the_next_fight_clear_it() -> void:
	GameState.start_encounter(STREET, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	var saved: Dictionary = SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)
	assert_true(SaveGame.restore(GameState, saved))
	assert_true(GameState.last_results == null, "Continue doesn't show it again")
	assert_eq(GameState.player.xp, 40)
	GameState.start_encounter(DRIVEWAY, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	GameState.start_encounter(STREET, Vector2.ZERO, Vector2.DOWN)
	assert_true(GameState.last_results == null, "next fight")
	GameState.finish_encounter(true)
	GameState.reset()
	assert_true(GameState.last_results == null, "new game")


func test_the_battle_screen_pays_once_and_reports_terms() -> void:
	GameState.start_encounter(STREET, Vector2.ZERO, Vector2.DOWN)
	tree.change_scene_to_file(GameState.COMBAT_SCENE)
	var combat: CombatScene = null
	for i: int in 60:
		await tree.process_frame
		combat = tree.current_scene as CombatScene
		if combat != null and combat.mode == CombatScene.Mode.COMMAND:
			break
		if combat != null:
			combat.turn_delay = 0.0
			combat.fast_forward()
	assert_true(combat != null, "fighting")
	for foe: Combatant in combat.battle.enemies:
		foe.departed = true
	combat.battle._check_end()
	assert_eq(GameState.player.xp, 0, "not before the action is over")
	for i: int in 240:
		if combat.mode == CombatScene.Mode.ENDED:
			break
		combat.fast_forward()
		await tree.process_frame
	assert_eq(GameState.player.xp, 40, "settled when the fight ended, not on the way out")
	assert_true(GameState.last_results == null, "the screen took the record")
	var record: BattleResults = combat.results_screen.results
	combat.confirm()
	combat.confirm()
	combat.fast_forward()
	assert_eq(record.outcome, BattleResults.Outcome.NEGOTIATED)
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is Level:
			break
	assert_true(tree.current_scene is Level, "back on the street")
	assert_true(GameState.take_results() == null, "nothing left to show or pay again")
	assert_eq(GameState.player.xp, 40, "once")
	assert_eq(record.get_member(&"player").xp_gained, 40)
