extends TestCase
## The four identities on the ATB clock (ADR 0037): Darius's time mechanics
## and their limits, Alex's prepared calls, Tina's quick stabilizing versus
## prepared treatment, Sergio's build-driven action economy.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"
const DARIUS: String = "res://data/characters/darius.tres"
const TINA: String = "res://data/characters/tina.tres"

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002


func _member(path: String, edit: Callable = Callable()) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	data.kit = data.kit.duplicate() as KitData
	if edit.is_valid():
		edit.call(data.kit)
	return CharacterState.new(data)


func _foe(hp: int, spd: int = 5, boss: bool = false) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, 1, 0, spd, 40, 0)
	data.is_boss = boss
	return CharacterState.new(data)


func _battle(party: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(party.slice(1))
	var battle := Battle.new(party[0], foes, inventory, rng, allies)
	battle.start()
	return battle


func _turn_of(battle: Battle, who: Combatant, limit: int = 60) -> bool:
	for i: int in limit:
		if battle.is_over():
			return false
		var now: Combatant = battle.get_current_actor()
		if now == who:
			return true
		if now == null:
			battle.advance(1000.0)
		elif now.is_party():
			battle.guard()
		else:
			battle.run_enemy_turn()
	return battle.get_current_actor() == who


func _skill(owner: String, id: String) -> AbilityData:
	return load("res://data/abilities/%s/%s.tres" % [owner, id])


## Steps the fight until [param by]'s charged move lands; returns it.
func _landed(battle: Battle, by: Combatant, command: Callable) -> BattleAction:
	var out: Array[BattleAction] = []
	var grab := func(a: BattleAction) -> void:
		if a.actor == by and a.kind != BattleAction.Kind.CHARGE and out.is_empty():
			out.append(a)
	battle.action_resolved.connect(grab)
	var started: BattleAction = command.call()
	var guard: int = 0
	while started != null and out.is_empty() and not battle.is_over() and guard < 60:
		guard += 1
		if battle.is_enemy_turn():
			battle.run_enemy_turn()
		elif battle.is_player_turn():
			battle.guard()
	battle.action_resolved.disconnect(grab)
	return out[0] if not out.is_empty() else started


# ---- Darius: Running on Fumes ----------------------------------------------------

func test_running_on_fumes_speeds_his_gauge_only_when_hurt_and_capped() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var kit := darius.kit as DariusKit
	var max_hp: int = darius.state.get_max_health()
	assert_eq(kit.atb_rate_percent(), 0, "nothing at full HP")
	darius.state.take_damage(max_hp - max_hp * 51 / 100)
	assert_eq(kit.atb_rate_percent(), 0, "nothing above half")
	darius.state.heal(max_hp)
	darius.state.take_damage(max_hp - max_hp * 35 / 100)
	var mid: int = kit.atb_rate_percent()
	assert_true(mid > 0 and mid < kit.kit().fumes_max_percent, "partway at 35%% HP (%d)" % mid)
	darius.state.heal(max_hp)
	darius.state.take_damage(max_hp - 1)
	assert_eq(kit.atb_rate_percent(), kit.kit().fumes_max_percent, "capped at 1 HP")
	assert_almost_eq(darius.get_atb_rate(), darius.get_speed() * (100 + kit.kit().fumes_max_percent) / 100.0, 0.001)
	assert_eq(darius.state.health, 1, "it never heals him: the low HP is still low HP")


# ---- Darius: Easy Money -----------------------------------------------------------

func test_easy_money_pays_on_a_vulnerable_enemy_only() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var foe: Combatant = battle.enemies[0]
	var kit := darius.kit as DariusKit
	assert_eq(kit.strike_percent(foe, null, {}), 0, "a settled enemy")
	foe.staggered = true
	assert_eq(kit.strike_percent(foe, null, {}), kit.kit().easy_money_percent, "staggered")
	foe.staggered = false
	foe.commitment = {"ability": _skill("darius", "deadstock"), "target": darius, "at": 0}
	assert_eq(kit.strike_percent(foe, null, {}), 0, "holding a telegraph is a moment to answer, not to cash in")
	foe.commitment = {}
	foe.exposed = true
	assert_eq(kit.strike_percent(foe, null, {}), kit.kit().easy_money_percent, "left open")
	foe.exposed = false
	battle.timeline.finish_turn(foe, 100.0, 30.0)
	assert_eq(kit.strike_percent(foe, null, {}), kit.kit().easy_money_percent, "recovering from a commitment")


# ---- Darius: Always Be Closing ------------------------------------------------------

func test_always_be_closing_refunds_a_bounded_slice_after_a_knockout() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState],
			[_foe(1), _foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var weak: Combatant = battle.enemies[0]
	var landed: BattleAction = null
	for i: int in 10:
		assert_true(_turn_of(battle, darius))
		battle.realtime = true  # Look at his gauge right after, before time moves.
		var action: BattleAction = battle.attack(weak)
		battle.realtime = false
		if action.knocked_out.has(weak):
			landed = action
			break
	assert_true(landed != null, "he finishes the weak one")
	assert_true(landed.notes.has("Always Be Closing: Darius is right back."), " ".join(landed.notes))
	var refill: float = battle.attack_recovery(darius)
	assert_almost_eq(battle.timeline.get_work(darius), refill - darius.kit.kit().closing_refund_work, 0.001,
			"a slice off his next turn")
	assert_true(battle.timeline.get_work(darius) > 0.0, "never ready again at once: the chain ends")


func test_always_be_closing_needs_his_own_knockout() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	var action: BattleAction = battle.guard()
	assert_true(not " ".join(action.notes).contains("Always Be Closing"))


# ---- Darius: Cut the Line -------------------------------------------------------------

func test_ankle_breaker_cuts_the_line_on_a_telegraph_with_diminishing_returns() -> void:
	var cut: AbilityData = _skill("darius", "ankle_breaker")
	assert_true(cut.interrupt_work > 0, "Ankle Breaker is Darius's Cut the Line")
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(5000)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var foe: Combatant = battle.enemies[0]
	var delays: Array[float] = []
	for i: int in 20:
		if delays.size() == 2:
			break
		assert_true(_turn_of(battle, darius))
		foe.commitment = {"ability": _skill("darius", "deadstock"), "target": darius, "at": 99999}
		darius.state.restore_stamina(100)
		var action: BattleAction = battle.use_skill(cut, foe)
		if not action.hits[0].missed:
			assert_true(action.hits[0].interrupted, "it landed on the telegraph")
			delays.append(action.hits[0].work_shift)
	assert_eq(delays.size(), 2)
	assert_almost_eq(delays[0], float(cut.interrupt_work), 0.001)
	assert_almost_eq(delays[1], cut.interrupt_work / 2.0, 0.001, "less the second time")


func test_cut_the_line_does_nothing_without_a_charge_and_little_to_a_boss() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(5000, 5, true)] as Array[CharacterState])
	var boss: Combatant = battle.enemies[0]
	assert_eq(battle.interrupt(boss, 40.0), 0.0, "nothing to cut")
	boss.commitment = {"ability": _skill("darius", "deadstock"), "target": battle.party[0], "at": 0}
	assert_almost_eq(battle.interrupt(boss, 40.0), 20.0, 0.001, "bosses take half")
	assert_almost_eq(battle.interrupt(boss, 40.0), 10.0, 0.001, "then half of that again")


func test_double_or_nothing_bonus_never_chains() -> void:
	var dbl: AbilityData = _skill("darius", "double_or_nothing")
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).double_chance = 100)]
			as Array[CharacterState], [_foe(5000)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	var first: BattleAction = battle.use_skill(dbl, battle.enemies[0])
	assert_eq(battle.get_current_actor(), darius, "the bonus action comes at once")
	darius.state.restore_stamina(100)
	var second: BattleAction = battle.use_skill(dbl, battle.enemies[0])
	assert_true(first != null and second != null)
	assert_true(second.notes.has("Double, but a bonus action can't grant another."))
	assert_true(not darius.bonus_pending and not darius.next_is_bonus, "the chain ended")


# ---- Alex: prepared calls ------------------------------------------------------------

func test_alexs_big_calls_take_preparation_and_can_be_pushed_back() -> void:
	var still: AbilityData = load("res://data/kits/contacts/still_got_it_call.tres")
	var parking: AbilityData = load("res://data/kits/contacts/alternate_side_parking_call.tres")
	var sunday: AbilityData = load("res://data/kits/contacts/sunday_ride_call.tres")
	assert_true(still.charge_work > 0 and parking.charge_work > 0, "the heavy hitters need a moment")
	assert_eq(sunday.charge_work, 0, "a quick call stays quick")
	var battle := _battle([_member(ALEX, func(k: KitData) -> void: (k as AlexKitData).start_influence = 6)]
			as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	battle.realtime = true
	assert_true(_turn_of(battle, alex))
	var started: BattleAction = battle.use_signature(1, battle.enemies[0])
	assert_eq(started.kind, BattleAction.Kind.CHARGE)
	assert_true(battle.is_charging(alex))
	var before: float = battle.timeline.get_work(alex)
	assert_almost_eq(before, float(parking.charge_work), 0.001)
	battle.shift_turn(alex, 35.0)
	assert_true(battle.timeline.get_work(alex) > before, "a hit that staggers him pushes the call back")
	assert_true(battle.is_charging(alex), "but doesn't cancel it")


# ---- Tina: stabilize now, treat later ---------------------------------------------

func test_first_aid_is_immediate_treatment_is_prepared() -> void:
	var aid: AbilityData = _skill("tina", "first_aid")
	assert_eq(aid.charge_work, 0, "First Aid lands at once")
	assert_true(_skill("tina", "mass_casualty").charge_work > 0, "Mass Casualty takes setting up")
	assert_true(_skill("tina", "stay_with_me").charge_work > 0, "so does bringing someone back")
	var sergio: CharacterState = _member(SERGIO)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	sergio.take_damage(40)
	assert_true(_turn_of(battle, tina))
	var fixed: BattleAction = battle.use_skill(aid, battle.party[1])
	assert_eq(fixed.kind, BattleAction.Kind.SPECIAL)
	assert_true(fixed.amount > 0, "healed now")


func test_stay_with_me_revives_when_it_goes_off_or_hands_the_turn_back() -> void:
	var revive: AbilityData = _skill("tina", "stay_with_me")
	var sergio: CharacterState = _member(SERGIO)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	sergio.take_damage(sergio.health)
	battle._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, tina, tina))
	assert_true(_turn_of(battle, tina))
	var done: BattleAction = _landed(battle, tina, func() -> BattleAction: return battle.use_skill(revive, battle.party[1]))
	assert_eq(done.ability, revive)
	assert_true(not battle.party[1].is_out(), "back on his feet")


# ---- Sergio: the build sets the economy -------------------------------------------

func test_sergios_style_and_efficiency_statuses_change_what_his_actions_cost() -> void:
	var battle := _battle([_member(SERGIO)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	var kit := sergio.kit as SergioKit
	assert_true(_turn_of(battle, sergio))
	assert_eq(kit.current_style().id, &"brawler")
	battle.realtime = true
	battle.guard()
	assert_almost_eq(battle.timeline.get_work(sergio), 100.0 + kit.recovery_extra(), 0.001,
			"Brawler's longer recovery")
	var sharp := StatusData.new()
	sharp.id = &"test_efficient"
	sharp.harmful = false
	sharp.duration = 5
	sharp.recovery_percent = -20
	sergio.add_status(sharp, sergio)
	battle.realtime = false
	assert_true(_turn_of(battle, sergio))
	battle.realtime = true
	battle.guard()
	assert_almost_eq(battle.timeline.get_work(sergio), (100.0 + kit.recovery_extra()) * 0.8, 0.001,
			"a more efficient economy, not a stat")


# ---- Movement III: Sergio steadies, Volkov overcommits ------------------------

func test_his_fathers_son_makes_sergios_turns_come_back_sooner() -> void:
	var composure: StatusData = load("res://data/statuses/gantry/his_fathers_son.tres")
	assert_true(composure.recovery_percent < 0, "a more efficient economy, not raw stats")
	assert_true(composure.permanent)


func test_in_iii_his_heavy_blows_leave_him_recovering() -> void:
	var fight: Battle = GantrySetup.build(GantrySetup.load_preset(&"phase_iii"), -1, -1).make_battle(1000)
	fight.start()
	var kit := fight.enemies[0].kit as VolkovKit
	assert_eq(kit.phase, 2)
	var heavy := BattleAction.new(BattleAction.Kind.SPECIAL, fight.enemies[0], fight.party[0])
	heavy.ability = kit.move(&"volkov_neutralize")
	assert_almost_eq(kit.recovering_extra(heavy), kit.vk().iii_recovery_work, 0.001)
	heavy.ability = kit.move(&"volkov_pressure")
	assert_eq(kit.recovering_extra(heavy), 0.0, "quick moves recover cleanly")
	var held := BattleAction.new(BattleAction.Kind.WINDUP, fight.enemies[0], fight.party[0])
	held.ability = kit.move(&"volkov_neutralize")
	assert_eq(kit.recovering_extra(held), 0.0, "announcing it costs nothing")
	kit.phase = 1
	heavy.ability = kit.move(&"volkov_neutralize")
	assert_eq(kit.recovering_extra(heavy), 0.0, "in control before III")
