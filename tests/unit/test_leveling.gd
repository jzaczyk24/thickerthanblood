extends TestCase
## XP, levels and growth (ADR 0038): the curve, who earns what and when,
## condition through a level up, and saves old and new.

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const DRIVEWAY: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")
const LEVEL: String = GameStateNode.FIRST_LEVEL
const WATCH: String = "res://data/equipment/heirlooms/ettores_watch.tres"
const CREW: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_leveling_save.json"
	SaveGame.delete()
	GameState.reset()
	GameState.set_location(LEVEL, &"")


func after_each() -> void:
	SaveGame.delete()
	SaveGame.path = _old_path
	GameState.reset()


func _curve(steps: Array[int]) -> LevelCurve:
	var curve := LevelCurve.new()
	curve.thresholds = steps
	return curve


func _fighter(id: StringName, level: int = 1) -> CharacterState:
	var state := CharacterState.new(load("res://data/characters/%s.tres" % id) as CharacterData)
	state.gain_xp(state.curve.get_xp_for(level))
	return state


func _win(fight: EncounterData) -> void:
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)


func _values(block: StatBlock) -> Array[int]:
	var out: Array[int] = []
	for pair: Array in StatBlock.LABELS:
		out.append(int(block.get(pair[1])))
	return out


# ---- curve -----------------------------------------------------------------------------

func test_the_authored_curve_is_ordered_and_starts_at_100() -> void:
	var curve: LevelCurve = LevelCurve.get_default()
	assert_eq(curve.thresholds[0], 100)
	assert_eq(curve.get_max_level(), curve.thresholds.size() + 1, "every authored threshold is usable")
	assert_eq(curve.get_level(0), 1)
	assert_eq(curve.get_level(99), 1)
	assert_eq(curve.get_level(100), 2)
	for level: int in range(2, curve.get_max_level() + 1):
		assert_eq(curve.get_level(curve.get_xp_for(level)), level)
		assert_eq(curve.get_level(curve.get_xp_for(level) - 1), level - 1)


func test_xp_to_next_and_progress() -> void:
	var curve: LevelCurve = _curve([100, 300])
	assert_eq(curve.get_xp_to_next(0), 100)
	assert_eq(curve.get_xp_to_next(150), 150)
	assert_almost_eq(curve.get_progress(200), 0.5)
	assert_almost_eq(curve.get_progress(100), 0.0)
	assert_eq(curve.get_level(5000), 3, "stops at the last level")
	assert_eq(curve.get_xp_to_next(5000), 0)
	assert_almost_eq(curve.get_progress(5000), 1.0)


func test_a_broken_curve_stops_at_the_first_bad_threshold() -> void:
	assert_eq(_curve([100, 300, 200, 900]).get_max_level(), 3)
	assert_eq(_curve([0, 100]).get_max_level(), 1)
	var empty: LevelCurve = _curve([])
	assert_eq(empty.get_level(1000), 1)
	assert_eq(empty.get_xp_to_next(0), 0)
	assert_almost_eq(empty.get_progress(0), 1.0)


# ---- a character ---------------------------------------------------------------------

func test_level_one_is_the_authored_base_stats() -> void:
	for id: StringName in CREW:
		var member: CharacterState = _fighter(id)
		assert_eq(member.get_level(), 1)
		assert_eq(_values(member.get_stats()), _values(member.data.base_stats), String(id))
	assert_eq(_values(_fighter(&"player").data.base_stats), [100, 30, 12, 8, 10, 10, 10] as Array[int])


func test_several_levels_in_one_award_equal_one_at_a_time() -> void:
	var once: CharacterState = _fighter(&"player")
	var slowly: CharacterState = _fighter(&"player")
	assert_eq(once.gain_xp(500), 3)
	for i: int in 50:
		slowly.gain_xp(10)
	assert_eq(once.get_level(), 4)
	assert_eq(_values(once.get_stats()), _values(slowly.get_stats()))
	assert_eq(once.health, slowly.health)


func test_zero_negative_and_enormous_awards() -> void:
	var member: CharacterState = _fighter(&"player")
	member.take_damage(10)
	assert_eq(member.gain_xp(0), 0)
	assert_eq(member.gain_xp(-50), 0)
	assert_eq(member.xp, 0)
	assert_eq(member.health, 90)
	member.gain_xp(9223372036854775807)
	assert_eq(member.xp, CharacterState.MAX_XP)
	assert_eq(member.get_level(), member.curve.get_max_level())
	assert_eq(member.get_xp_to_next(), 0)
	assert_eq(member.gain_xp(9223372036854775807), 0, "still the last level")


func test_growth_keeps_missing_health_and_stamina_missing() -> void:
	var member: CharacterState = _fighter(&"player")
	member.take_damage(40)
	member.spend_stamina(12)
	member.gain_xp(1000)
	assert_true(member.get_max_health() > 100)
	assert_eq(member.get_max_health() - member.health, 40, "no free heal")
	assert_eq(member.get_max_stamina() - member.stamina, 12)


func test_growth_never_wakes_the_knocked_out() -> void:
	var member: CharacterState = _fighter(&"player")
	member.take_damage(100)
	member.spend_stamina(10)
	member.gain_xp(1000)
	assert_true(member.is_defeated())
	assert_eq(member.stamina, 20)


func test_growth_comes_before_the_watch_and_swapping_gear_refills_nothing() -> void:
	var member: CharacterState = _fighter(&"player", 10)
	var bare: StatBlock = member.get_base_stats()
	var watch: EquipmentData = load(WATCH)
	member.equip(watch)
	assert_eq(member.get_stats().max_health, bare.max_health + bare.max_health * watch.base_stat_percent / 100
			+ watch.modifiers.max_health, "the percentage counts growth")
	assert_eq(_values(member.get_base_stats()), _values(bare), "permanent stats ignore gear")
	member.take_damage(50)
	var left: int = member.health
	for i: int in 5:
		member.unequip(member.find_slot(watch) as EquipmentData.Slot)
		member.equip(watch)
	assert_true(member.health <= left, "no refill")
	assert_eq(_values(member.get_base_stats()), _values(bare), "nothing stacked")


func test_resources_stay_read_only() -> void:
	var member: CharacterState = _fighter(&"player", 10)
	member.get_base_stats().attack = 999
	assert_eq(member.data.base_stats.attack, 12)
	_fighter(&"player").get_base_stats().attack = 999
	assert_eq(member.data.base_stats.attack, 12, "at level 1 too")


func test_disabled_gear_leaves_the_growth() -> void:
	var member: CharacterState = _fighter(&"player", 10)
	var fighter := Combatant.new(member, Combatant.Side.PLAYER)
	assert_eq(fighter.base_stat(&"attack"), member.get_base_stats().attack)
	member.equip(load(WATCH) as EquipmentData)
	var disable := StatusData.new()
	disable.disable_equipment = true
	fighter.statuses.append(StatusEffect.new(disable, fighter))
	assert_true(fighter.is_equipment_disabled())
	assert_eq(fighter.base_stat(&"attack"), member.get_base_stats().attack, "grown, no watch")


func test_identities_hold_at_every_level() -> void:
	for level: int in range(1, LevelCurve.get_default().get_max_level() + 1):
		var s: StatBlock = _fighter(&"player", level).get_stats()
		var a: StatBlock = _fighter(&"alex", level).get_stats()
		var t: StatBlock = _fighter(&"tina", level).get_stats()
		var d: StatBlock = _fighter(&"darius", level).get_stats()
		var at: String = "level %d" % level
		assert_true(s.defense >= maxi(a.defense, maxi(t.defense, d.defense)), at + ": Sergio toughest")
		assert_true(s.attack >= d.attack and s.attack > a.attack and s.attack > t.attack, at + ": Sergio hits hardest")
		assert_true(t.max_stamina > a.max_stamina and a.max_stamina > s.max_stamina, at + ": SP order")
		assert_true(t.technique > maxi(a.technique, maxi(s.technique, d.technique)), at + ": Tina's technique")
		assert_true(a.speed < s.speed and d.speed > s.speed, at + ": Alex slowest, Darius fastest")
		assert_true(d.max_health < t.max_health and d.defense < t.defense, at + ": Darius stays fragile")
		assert_true(d.luck > s.luck, at + ": Darius's luck")
		# SPD is the ATB fill rate (ADR 0037): his edge in turns never runs away.
		assert_true(float(d.speed) / s.speed <= 1.5, at + ": Darius's turns per Sergio's %.2f" % (float(d.speed) / s.speed))


# ---- who earns what --------------------------------------------------------------------

func test_the_two_story_fights_reach_level_two_in_either_order() -> void:
	for order: Array in [[STREET, DRIVEWAY], [DRIVEWAY, STREET]]:
		GameState.reset()
		GameState.set_location(LEVEL, &"")
		var first: EncounterData = order[0]
		_win(first)
		var alex: CharacterState = GameState.party.get_member(&"alex")
		for member: CharacterState in [GameState.player, alex] as Array[CharacterState]:
			assert_eq(member.xp, first.xp_reward)
			assert_eq(member.get_level(), 1)
		_win(order[1] as EncounterData)
		for member: CharacterState in [GameState.player, alex] as Array[CharacterState]:
			assert_eq(member.xp, 100)
			assert_eq(member.get_level(), 2)


func test_two_real_fights_end_at_level_two() -> void:
	for fight: EncounterData in [STREET, DRIVEWAY] as Array[EncounterData]:
		GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
		var foes: Array[CharacterState] = []
		for foe: CharacterData in fight.enemies:
			foes.append(CharacterState.new(foe))
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var battle := Battle.new(GameState.player, foes, GameState.inventory, rng, GameState.get_encounter_allies(fight))
		battle.start()
		battle.firearms.escalation_bias = fight.escalation
		for turn: int in 400:
			if battle.is_over():
				break
			if battle.is_player_turn():
				battle.attack(battle.get_living_enemies()[0])
			else:
				battle.run_enemy_turn()
		assert_eq(battle.outcome, Battle.Outcome.VICTORY, String(fight.id))
		GameState.finish_encounter(true)
	assert_eq(GameState.player.get_level(), 2)
	assert_eq(GameState.party.get_member(&"alex").get_level(), 2)


func test_replays_losses_and_escapes_give_nothing() -> void:
	_win(STREET)
	_win(STREET)
	assert_eq(GameState.player.xp, 40, "once")
	GameState.start_encounter(DRIVEWAY, Vector2.ZERO, Vector2.DOWN)
	GameState.leave_encounter()
	assert_eq(GameState.player.xp, 40, "got away")
	GameState.start_encounter(DRIVEWAY, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(false)
	assert_eq(GameState.player.xp, 40, "lost")
	GameState.finish_encounter(true)
	assert_eq(GameState.player.xp, 40, "no fight in progress")


func test_the_fallen_earn_in_full_and_walk_away_with_one_hp() -> void:
	_win(STREET)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	alex.take_damage(alex.health)
	_win(DRIVEWAY)
	assert_eq(alex.xp, 100)
	assert_eq(alex.get_level(), 2)
	assert_eq(alex.health, 1, "the usual 1 HP, not 1 plus the growth")


func test_absent_members_get_no_share() -> void:
	var tina: CharacterState = GameState.join_party(&"tina")
	_win(STREET)
	assert_eq(tina.xp, 0)
	assert_eq(GameState.player.xp, 40, "and take nothing from the others")


func test_recruits_join_at_their_floor_and_members_are_never_reset() -> void:
	var state: CharacterState = _fighter(&"tina")
	var data: CharacterData = state.data
	var authored: int = data.growth.join_level
	data.growth.join_level = 4
	var tina: CharacterState = GameState.join_party(&"tina")
	data.growth.join_level = authored
	assert_eq(tina.get_level(), 4)
	assert_true(tina.is_full_health() and tina.is_full_stamina())
	tina.gain_xp(1000)
	tina.take_damage(5)
	var xp: int = tina.xp
	assert_eq(GameState.join_party(&"tina"), tina)
	assert_eq(tina.xp, xp)
	assert_eq(tina.get_max_health() - tina.health, 5)


func test_challenges_pay_xp_once_from_their_own_number() -> void:
	var paid: int = 0
	for challenge: ChallengeData in Challenges.get_all():
		assert_eq(challenge.encounter.xp_reward, 0, "%s: not through the encounter" % challenge.id)
		paid += challenge.reward_xp
	assert_eq(paid, 0, "no challenge XP until James sets it")
	var bout: ChallengeData = Challenges.find(&"wrestling_bout_1")
	bout.reward_xp = 30
	_win(bout.encounter)
	assert_eq(GameState.player.xp, 30, "first counted win")
	_win(bout.encounter)
	assert_eq(GameState.player.xp, 30, "a rematch")
	bout.reward_xp = 0


func test_levels_open_no_training_or_mastery() -> void:
	var before: Dictionary = GameState.get_flags()
	GameState.player.gain_xp(CharacterState.MAX_XP)
	assert_eq(GameState.get_flags(), before)
	assert_true(GameState.player.masteries.is_empty() and not GameState.player.fathers_hands)


func test_lunch_still_fills_what_growth_left_empty() -> void:
	GameState.player.take_damage(60)
	GameState.player.gain_xp(100)
	assert_eq(GameState.player.health, 47)
	GameState.player.heal(GameState.player.get_max_health())
	assert_eq(GameState.player.health, 107)


# ---- saves -------------------------------------------------------------------------------

func _snapshot() -> Dictionary:
	# Through text, as the file does.
	return JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2(3, 4), Vector2.LEFT)))


## What a version 1 game would have written for the live state.
func _old_snapshot() -> Dictionary:
	var data: Dictionary = _snapshot()
	data["version"] = 1
	data.erase("playtime")
	for saved: Dictionary in data["members"]:
		saved.erase("xp")
	return data


func test_xp_and_playtime_round_trip() -> void:
	_win(STREET)
	_win(DRIVEWAY)
	GameState.player.take_damage(20)
	GameState.playtime_seconds = 3723.5
	var data: Dictionary = _snapshot()
	assert_true(SaveGame.write(data))
	var health: int = GameState.player.health
	for i: int in 3:
		assert_true(SaveGame.restore(GameState, SaveGame.read()))
		assert_eq(GameState.player.xp, 100)
		assert_eq(GameState.player.health, health, "above the level 1 maximum too")
		assert_eq(GameState.party.get_member(&"alex").get_level(), 2)
		assert_almost_eq(GameState.playtime_seconds, 3723.5)
		assert_eq(_snapshot(), data, "Continue %d" % i)
	_win(STREET)
	assert_eq(GameState.player.xp, 100, "a reload doesn't reopen the reward")


func test_a_version_one_save_is_credited_without_replaying_rewards() -> void:
	# As version 1 left things: both fights won and paid, no XP.
	GameState.join_party(&"alex")
	GameState.join_party(&"tina")
	GameState.set_flag(STREET.get_won_flag())
	GameState.set_flag(DRIVEWAY.get_won_flag())
	GameState.set_flag(&"visits", 3)
	GameState.money = 777
	GameState.party.acquire(load(WATCH) as ItemData)
	GameState.party.equip(GameState.player, load(WATCH) as EquipmentData)
	GameState.player.health = 70
	GameState.party.get_member(&"alex").health = 100
	var old: Dictionary = _old_snapshot()
	var untouched: Dictionary = old.duplicate(true)
	var flags: Dictionary = GameState.get_flags()
	assert_true(SaveGame.write(old))
	assert_true(SaveGame.exists(), "Continue is offered")
	var first: Dictionary = {}
	for i: int in 3:
		assert_true(SaveGame.restore(GameState, SaveGame.read()))
		if i == 0:
			first = _snapshot()
		assert_eq(_snapshot(), first, "Continue %d is the same" % i)
	assert_true(SaveGame.restore(GameState, old))
	assert_eq(old, untouched, "the loaded data isn't edited")
	assert_eq(GameState.player.xp, 100)
	assert_eq(GameState.player.get_level(), 2)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	assert_eq(alex.xp, 100)
	assert_true(alex.is_full_health(), "full stays full")
	assert_eq(GameState.party.get_member(&"tina").xp, 0, "wasn't in either")
	assert_eq(GameState.money, 777, "no money again")
	assert_eq(GameState.inventory.get_items().size(), 0, "no drops again")
	assert_eq(GameState.get_flags(), flags)
	assert_true(GameState.player.find_slot(load(WATCH) as EquipmentData) >= 0, "still wearing it")
	assert_eq(GameState.player.get_max_health() - GameState.player.health, 40, "missing what it was missing")
	assert_almost_eq(GameState.playtime_seconds, 0.0)
	assert_vec_almost_eq(GameState.return_position, Vector2(3, 4))
	# Saved again, it's an ordinary version 2 file.
	var again: Dictionary = _snapshot()
	assert_eq(int(again["version"]), 2)
	assert_true(SaveGame.restore(GameState, again))
	assert_eq(GameState.player.xp, 100, "credited once")


func test_a_version_one_save_with_one_or_no_wins() -> void:
	assert_true(SaveGame.restore(GameState, _old_snapshot()))
	assert_eq(GameState.player.xp, 0)
	GameState.set_flag(DRIVEWAY.get_won_flag())
	assert_true(SaveGame.restore(GameState, _old_snapshot()))
	assert_eq(GameState.player.xp, 60)
	_win(STREET)
	assert_eq(GameState.player.get_level(), 2, "the other fight still counts")


func test_bad_xp_and_playtime_in_a_save_are_harmless() -> void:
	for bad: Variant in [-5, "lots", null, [1], {}, 1.0e300, NAN]:
		var data: Dictionary = _snapshot()
		data["playtime"] = bad
		(data["members"] as Array)[0]["xp"] = bad
		assert_true(SaveGame.restore(GameState, data), str(bad))
		assert_true(GameState.player.xp >= 0 and GameState.player.xp <= CharacterState.MAX_XP, "xp %s" % bad)
		assert_true(GameState.playtime_seconds >= 0.0 and is_finite(GameState.playtime_seconds), "playtime %s" % bad)


# ---- playtime ------------------------------------------------------------------------------

func test_playtime_runs_in_the_game_and_not_on_the_title() -> void:
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	for i: int in 5:
		await tree.process_frame
	GameState.playtime_seconds = 0.0
	for i: int in 10:
		await tree.process_frame
	assert_almost_eq(GameState.playtime_seconds, 0.0, 0.0001, "title")
	tree.change_scene_to_file(GameState.GAME_OVER_SCENE)
	for i: int in 10:
		await tree.process_frame
	assert_true(GameState.playtime_seconds > 0.0, "running")
	GameState.reset()
	assert_almost_eq(GameState.playtime_seconds, 0.0, 0.0001, "new game")
	tree.current_scene.free()
	tree.current_scene = null
