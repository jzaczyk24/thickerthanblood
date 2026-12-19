extends TestCase
## Whether an encounter turns into a shootout (James, 2026-12-19): a
## prompted enemy rolls fear, aggression and morale with some RNG, once per
## fear band, never drawing automatically. Volkov goes through the same roll.

const SERGIO: String = "res://data/characters/player.tres"
const PUNK: String = "res://data/enemies/dev/armed_punk.tres"

var rng: RandomNumberGenerator


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 2002
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _foe(trigger: StringName = &"losing", aggression: int = 30, morale: int = 60, hp: int = 100) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, 1, 0, 5, 40, 0)
	data.carries_handgun = true
	data.draw_trigger = trigger
	data.aggression = aggression
	data.morale = morale
	return CharacterState.new(data)


func _battle(foes: Array[CharacterState], seed: int = 2002) -> Battle:
	rng.seed = seed
	var sergio := CharacterState.new(load(SERGIO) as CharacterData)
	var battle := Battle.new(sergio, foes, Inventory.new(), rng, [] as Array[CharacterState])
	battle.start()
	return battle


func _hurt(c: Combatant, percent_left: int) -> void:
	c.state.health = c.state.get_max_health() * percent_left / 100


func test_a_prompt_is_not_a_draw() -> void:
	var battle := _battle([_foe()] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	assert_true(not battle.firearms.wants_to_draw(foe), "not prompted at full health")
	assert_true(battle.firearms.draw_reports.is_empty(), "no roll without a prompt")
	_hurt(foe, 30)
	assert_true(battle.firearms.is_prompted(foe), "losing now")
	battle.firearms.forced_draw = 0
	assert_true(not battle.firearms.wants_to_draw(foe), "prompted, rolled, kept it holstered")
	assert_eq(battle.firearms.draw_reports[foe]["drew"], false)


func test_one_roll_per_fear_band_not_every_turn() -> void:
	var battle := _battle([_foe()] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	battle.firearms.forced_draw = 0
	_hurt(foe, 45)
	battle.firearms.wants_to_draw(foe)
	var first: int = battle.firearms.fear_of(foe) / battle.firearms.rules.fear_band
	battle.firearms.forced_draw = 1
	for i: int in 5:
		assert_true(not battle.firearms.wants_to_draw(foe), "same band: no second roll")
	_hurt(foe, 1)
	battle.party[0].in_hand = &"handgun"
	assert_true(battle.firearms.fear_of(foe) / battle.firearms.rules.fear_band > first, "a higher band")
	assert_true(battle.firearms.wants_to_draw(foe), "a new roll in the higher band")


func test_odds_weigh_aggression_fear_and_morale() -> void:
	var battle := _battle([_foe(&"losing", 20, 60), _foe(&"losing", 80, 60), _foe(&"losing", 20, 10)] as Array[CharacterState])
	var calm: Combatant = battle.enemies[0]
	var mean: Combatant = battle.enemies[1]
	var shaky: Combatant = battle.enemies[2]
	var f: Firearms = battle.firearms
	assert_true(int(f.draw_odds(mean)["chance"]) > int(f.draw_odds(calm)["chance"]), "aggression raises it")
	assert_true(int(f.draw_odds(shaky)["chance"]) > int(f.draw_odds(calm)["chance"]), "low morale raises it")
	var before: int = int(f.draw_odds(calm)["chance"])
	_hurt(calm, 10)
	assert_true(f.fear_of(calm) > 0)
	assert_true(int(f.draw_odds(calm)["chance"]) > before, "fear raises it")
	assert_true(int(f.draw_odds(calm)["chance"]) <= f.rules.draw_cap, "never past the cap")
	assert_eq((f.draw_odds(calm)["reasons"] as PackedStringArray).size(), 3, "reasons for the inspector")


func test_allies_down_raise_fear_and_cut_morale() -> void:
	var battle := _battle([_foe(), _foe()] as Array[CharacterState])
	var a: Combatant = battle.enemies[0]
	var fear: int = battle.firearms.fear_of(a)
	var steady: int = battle.firearms.morale_of(a)
	battle.enemies[1].state.health = 0
	assert_true(battle.firearms.fear_of(a) > fear)
	assert_true(battle.firearms.morale_of(a) < steady)


func test_panic_and_resolve_move_morale_but_not_for_volkov() -> void:
	var battle := _battle([_foe()] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	var f: Firearms = battle.firearms
	var steady: int = f.morale_of(foe)
	foe.add_status(f.rules.enemy_panic, foe)
	assert_true(f.morale_of(foe) < steady, "Panic knocks morale down")
	f.morale = Firearms.Morale.RESOLVE
	f.party_drew_first = true
	assert_eq(f.morale_of(foe), f.rules.morale_resolve, "Resolve fills it")
	foe.state.data.ignores_morale = true
	assert_eq(f.morale_of(foe), foe.state.data.morale, "fixed when morale effects don't apply")


func test_the_encounter_can_lean_either_way() -> void:
	var battle := _battle([_foe(&"losing", 80)] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	var plain: int = int(battle.firearms.draw_odds(foe)["chance"])
	battle.firearms.escalation_bias = 20
	assert_eq(int(battle.firearms.draw_odds(foe)["chance"]), mini(plain + 20, battle.firearms.rules.draw_cap))
	battle.firearms.escalation_bias = -100
	assert_eq(int(battle.firearms.draw_odds(foe)["chance"]), 0)


func test_not_every_losing_fight_becomes_a_shootout() -> void:
	var drew: int = 0
	var runs: int = 100
	for seed: int in runs:
		var battle := _battle([CharacterState.new(load(PUNK) as CharacterData)] as Array[CharacterState], 5000 + seed)
		var punk: Combatant = battle.enemies[0]
		var drawn: bool = false
		# The punk loses ground a tenth of its health at a time; asked every step.
		for left: int in [90, 80, 70, 60, 50, 40, 30, 20, 10, 5]:
			_hurt(punk, left)
			if battle.firearms.wants_to_draw(punk):
				drawn = true
				break
		drew += 1 if drawn else 0
	assert_true(drew > 0, "some do (%d/%d)" % [drew, runs])
	assert_true(drew < runs * 3 / 4, "most don't (%d/%d)" % [drew, runs])


func test_scripted_triggers_skip_the_roll() -> void:
	var battle := _battle([_foe(&"always"), _foe(&"never")] as Array[CharacterState])
	battle.firearms.forced_draw = 0
	assert_true(battle.firearms.wants_to_draw(battle.enemies[0]))
	assert_true(not battle.firearms.wants_to_draw(battle.enemies[1]))


func test_volkov_never_draws_automatically_and_fear_grows_by_movement() -> void:
	var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(&"tina_alone_iii"))
	var fight: Battle = setup.make_battle(1000)
	fight.start()
	var volkov: Combatant = fight.enemies[0]
	assert_true(fight.firearms.is_prompted(volkov), "one foe left: a decisive advantage prompts him")
	fight.firearms.forced_draw = 0
	assert_true(not fight.firearms.wants_to_draw(volkov), "but the roll can leave it holstered")
	var phases: Array = (volkov.kit as BossKit).boss().phases
	var i: CharacterData = (phases[0] as BossPhaseData).character
	var iii: CharacterData = (phases[2] as BossPhaseData).character
	assert_true(iii.base_fear > i.base_fear and iii.aggression > i.aggression, "calm in I, afraid in III")
	assert_true(i.draw_trigger != &"always" and iii.draw_trigger != &"always")


## Plays until [param who]'s turn, the party guarding.
func _turn_of(battle: Battle, who: Combatant, limit: int = 80) -> bool:
	for i: int in limit:
		if battle.is_over():
			return false
		if battle.get_current_actor() == who:
			return true
		if battle.is_player_turn():
			battle.guard()
		else:
			battle.run_enemy_turn()
	return false


func test_the_draw_is_made_inside_the_characters_own_turn() -> void:
	var battle := _battle([_foe()] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	battle.firearms.forced_draw = 1
	assert_true(_turn_of(battle, foe))
	assert_true(battle.run_enemy_turn().firearm != &"draw", "not prompted: it just fights")
	_hurt(foe, 30)
	assert_true(_turn_of(battle, foe))
	var action: BattleAction = battle.run_enemy_turn()
	assert_eq(action.actor, foe)
	assert_eq(action.firearm, &"draw", "its own choice on its own turn")
	assert_true(" ".join(action.notes).contains("decides"), str(action.notes))


func test_a_thinking_enemy_reports_the_draw_as_its_choice() -> void:
	var state := _foe()
	state.data.intelligence_tier = 3
	var battle := _battle([state] as Array[CharacterState])
	var foe: Combatant = battle.enemies[0]
	battle.firearms.forced_draw = 1
	_hurt(foe, 30)
	assert_true(_turn_of(battle, foe))
	assert_eq(battle.run_enemy_turn().firearm, &"draw")
	assert_eq(battle.mind.reports[foe]["chosen"], "Draw handgun")
	assert_true(" ".join(battle.mind.explain(foe)).contains("Gun: rolled"), "the inspector shows the roll")


func test_volkov_decides_between_moves_never_mid_telegraph() -> void:
	var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(&"tina_alone_iii"))
	var fight: Battle = setup.make_battle(1000)
	fight.start()
	var volkov: Combatant = fight.enemies[0]
	var kit: VolkovKit = volkov.kit as VolkovKit
	fight.firearms.forced_draw = 1
	assert_true(_turn_of(fight, volkov))
	kit.telegraph(volkov.get_skills()[0], fight.party[0], PackedStringArray(), [], 50)
	assert_true(_turn_of(fight, volkov))
	assert_eq(fight.run_enemy_turn().kind, BattleAction.Kind.WINDUP, "he holds what he started")
	assert_true(volkov.has_holstered_handgun(), "no draw mid-telegraph")
	volkov.commitment = {}
	assert_true(_turn_of(fight, volkov))
	assert_eq(fight.run_enemy_turn().firearm, &"draw", "between moves it's his call")
