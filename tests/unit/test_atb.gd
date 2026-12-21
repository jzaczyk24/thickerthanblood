extends TestCase
## ATB scheduler (ADR 0025): the clock, gauges, ready party members, charges,
## interruptions, recovery and time-based statuses, through [Battle].

const SLOWED: StatusData = preload("res://data/statuses/kits/slowed.tres")
const STUNNED: StatusData = preload("res://data/statuses/kits/stunned.tres")
const SCENE_SAFE: StatusData = preload("res://data/statuses/kits/scene_safe.tres")
const PUMPED: StatusData = preload("res://data/statuses/dev/pumped.tres")
const BLEEDING: StatusData = preload("res://data/statuses/dev/bleeding.tres")

var inventory: Inventory


func before_each() -> void:
	inventory = Inventory.new()


func _character(name_: String, speed: int, health: int = 200, attack: int = 10, boss: bool = false) -> CharacterState:
	var stats := StatBlock.new()
	stats.max_health = health
	stats.max_stamina = 100
	stats.attack = attack
	stats.defense = 5
	stats.speed = speed
	var data := CharacterData.new()
	data.id = StringName(name_.to_lower())
	data.display_name = name_
	data.base_stats = stats
	if boss:
		data.is_boss = true
	return CharacterState.new(data)


## Two party members (SPD 10 and 14) against one SPD 8 enemy.
func _battle(seed: int = 7, realtime: bool = false, enemy_speed: int = 8, boss: bool = false) -> Battle:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var allies: Array[CharacterState] = [_character("Darius", 14)]
	var fight := Battle.new(_character("Sergio", 10), [_character("Goon", enemy_speed, 400, 10, boss)] as Array[CharacterState],
			inventory, rng, allies)
	fight.realtime = realtime
	fight.start()
	return fight


func _charged(work: int, interruptible: bool = true) -> AbilityData:
	var ability := AbilityData.new()
	ability.id = &"test_charged"
	ability.display_name = "Big Call"
	ability.power_percent = 300
	ability.charge_work = work
	ability.interruptible = interruptible
	return ability


## A whole fight's log: who did what, in order, with damage.
func _log_of(fight: Battle) -> PackedStringArray:
	var log := PackedStringArray()
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		log.append("%s:%d:%d" % [a.actor.get_display_name(), a.kind, a.amount]))
	return log


## Runs the clock for [param time], letting due enemies act.
func _run(fight: Battle, time: float) -> void:
	var left: float = time
	var guard: int = 0
	while left > 0.0000001 and not fight.is_over() and guard < 1000:
		guard += 1
		left -= fight.advance(left)
		if fight.is_enemy_turn():
			fight.run_enemy_turn()


## Plays a fight with a fixed policy: each ready party member, in ready
## order, attacks; [param step] > 0 runs the clock in pieces of that size.
func _play(fight: Battle, step: float, log: PackedStringArray, limit: int = 200000) -> void:
	var guard: int = 0
	while not fight.is_over() and guard < limit:
		guard += 1
		if fight.is_enemy_turn():
			fight.run_enemy_turn()
		elif fight.is_player_turn():
			fight.attack(fight.get_living_enemies()[0])
		elif step > 0.0:
			fight.advance(step)


# ---- gauges and the clock ----------------------------------------------------

func test_the_faster_gauge_fills_first_and_gauges_rise_with_time() -> void:
	var fight := _battle(7, true)
	var sergio: Combatant = fight.party[0]
	var darius: Combatant = fight.party[1]
	assert_eq(fight.get_current_actor(), null, "real time: nobody acts before the clock runs")
	assert_eq(fight.get_gauge(sergio), 0.0)
	fight.advance(3.0)
	assert_almost_eq(fight.get_gauge(sergio), 0.30, 0.001, "SPD 10 fills 30 of 100 work in 3 time")
	assert_almost_eq(fight.get_gauge(darius), 0.42, 0.001, "SPD 14 fills 42")
	fight.advance(100.0)
	assert_eq(fight.get_current_actor(), darius, "the clock stopped at the first full gauge")
	assert_eq(fight.ready_party, [darius] as Array[Combatant])
	assert_almost_eq(fight.timeline.get_clock(), 100.0 / 14.0, 0.0001)


func test_a_ready_member_holds_without_stopping_the_clock_or_banking_turns() -> void:
	var fight := _battle(7, true)
	var sergio: Combatant = fight.party[0]
	var darius: Combatant = fight.party[1]
	fight.advance(100.0)
	assert_eq(fight.ready_party, [darius] as Array[Combatant])
	fight.advance(100.0)
	assert_eq(fight.ready_party, [darius, sergio] as Array[Combatant], "both ready at once")
	var enemy_turns: int = fight.enemies[0].turns_taken
	_run(fight, 200.0)
	assert_eq(fight.ready_party.size(), 2, "holding never queues a second turn")
	assert_eq(sergio.turns_taken + darius.turns_taken, 0, "nobody in the party acted")
	assert_true(fight.enemies[0].turns_taken - enemy_turns >= 10, "the enemy kept acting meanwhile")
	assert_eq(fight.get_gauge(darius), 1.0)


func test_the_player_switches_freely_between_ready_members() -> void:
	var fight := _battle(7, true)
	var sergio: Combatant = fight.party[0]
	var darius: Combatant = fight.party[1]
	fight.advance(100.0)
	fight.advance(100.0)
	assert_eq(fight.get_current_actor(), darius, "first ready is picked first")
	assert_true(fight.select(sergio))
	assert_eq(fight.get_current_actor(), sergio)
	var action: BattleAction = fight.guard()
	assert_eq(action.actor, sergio, "the command is for the picked member")
	assert_eq(fight.get_current_actor(), darius, "back to the one still waiting")
	assert_true(not fight.select(fight.enemies[0]), "only ready party members can be picked")


func test_an_enemy_acts_between_while_a_member_waits_and_the_pick_comes_back() -> void:
	var fight := _battle(7, true, 30)
	var sergio: Combatant = fight.party[0]
	# The enemy (SPD 30) is ready first.
	fight.advance(100.0)
	assert_true(fight.is_enemy_turn())
	assert_eq(fight.advance(5.0), 0.0, "the clock waits for an enemy that is due")
	fight.run_enemy_turn()
	while fight.ready_party.is_empty():
		fight.advance(100.0)
		if fight.is_enemy_turn():
			fight.run_enemy_turn()
	assert_eq(fight.get_current_actor(), sergio if fight.ready_party[0] == sergio else fight.ready_party[0])
	var picked: Combatant = fight.ready_party[0]
	fight.select(picked)
	while not fight.is_enemy_turn():
		fight.advance(1.0)
	assert_true(not fight.is_player_turn(), "no party command while the enemy is due")
	fight.run_enemy_turn()
	assert_eq(fight.get_current_actor(), picked, "the pick comes back")


# ---- determinism ---------------------------------------------------------------

func test_real_time_in_any_step_size_matches_wait_mode_with_instant_decisions() -> void:
	var reference := PackedStringArray()
	for step: float in [0.0, 0.25, 1.0 / 60.0, 3.7]:
		var fight := _battle(42, step > 0.0, 9)
		var log: PackedStringArray = _log_of(fight)
		_play(fight, step, log)
		assert_true(fight.is_over(), "the fight finishes (step %s)" % step)
		if reference.is_empty():
			reference = log
		else:
			assert_eq(log, reference, "step %s plays out exactly like the jump" % step)


func test_same_seed_same_fight() -> void:
	var a := _battle(5)
	var b := _battle(5)
	var log_a: PackedStringArray = _log_of(a)
	var log_b: PackedStringArray = _log_of(b)
	_play(a, 0.0, log_a)
	_play(b, 0.0, log_b)
	assert_eq(log_a, log_b)


func test_simultaneous_readiness_resolves_in_a_fixed_order() -> void:
	var rng := RandomNumberGenerator.new()
	var allies: Array[CharacterState] = [_character("B", 10), _character("C", 10)]
	var fight := Battle.new(_character("A", 10), [_character("Goon", 10)] as Array[CharacterState],
			inventory, rng, allies)
	fight.realtime = true
	fight.start()
	var order: PackedStringArray = []
	fight.turn_started.connect(func(c: Combatant) -> void: order.append(c.get_display_name()))
	for i: int in 6:
		fight.advance(100.0)
	# All four reach zero together: encounter order, one event at a time.
	assert_eq(order, PackedStringArray(["A", "B", "C", "Goon"]))
	assert_almost_eq(fight.timeline.get_clock(), 10.0, 0.000001)
	assert_true(fight.is_enemy_turn(), "the enemy waits to act; the clock with it")


# ---- charges, interruption, recovery ------------------------------------------

func test_a_charged_action_ends_the_turn_and_goes_off_by_itself() -> void:
	var fight := _battle(7, true)
	var darius: Combatant = fight.party[1]
	var goon: Combatant = fight.enemies[0]
	fight.advance(100.0)
	var big: AbilityData = _charged(50)
	var started: BattleAction = fight.use_skill(big, goon)
	assert_eq(started.kind, BattleAction.Kind.CHARGE)
	assert_true(fight.is_charging(darius))
	assert_true(not fight.ready_party.has(darius), "charging isn't waiting")
	var health: int = goon.state.health
	var landed: Array[BattleAction] = []
	fight.action_resolved.connect(func(a: BattleAction) -> void: landed.append(a))
	var spent: float = 0.0
	while fight.is_charging(darius) and spent < 20.0:
		spent += fight.advance(0.5)
		if fight.is_enemy_turn():
			fight.run_enemy_turn()
		if fight.is_player_turn():
			fight.guard()
	assert_true(goon.state.health < health, "it landed")
	assert_true(landed.any(func(a: BattleAction) -> bool: return a.actor == darius and a.ability == big))
	assert_almost_eq(spent, 50.0 / 14.0, 0.51, "after its charge work at his speed")


func test_a_charge_with_nothing_left_to_hit_gives_the_turn_back() -> void:
	var rng := RandomNumberGenerator.new()
	var allies: Array[CharacterState] = [_character("Darius", 14)]
	var fight := Battle.new(_character("Sergio", 10),
			[_character("Goon", 1, 10), _character("Other", 1, 400)] as Array[CharacterState], inventory, rng, allies)
	fight.realtime = true
	fight.start()
	var darius: Combatant = fight.party[1]
	var goon: Combatant = fight.enemies[0]
	fight.advance(100.0)
	fight.use_skill(_charged(60), goon)
	goon.state.take_damage(999)
	while fight.is_charging(darius):
		fight.advance(1.0)
		if fight.is_player_turn() and fight.get_current_actor() != darius:
			fight.guard()
	assert_true(fight.enemies[1].state.health < 400, "it retargets to who is left")


func test_interruptions_delay_with_diminishing_returns_and_bosses_resist() -> void:
	var fight := _battle(7, true)
	var darius: Combatant = fight.party[1]
	var goon: Combatant = fight.enemies[0]
	fight.advance(100.0)
	fight.use_skill(_charged(80), goon)
	var first: float = fight.interrupt(darius, 40.0)
	var second: float = fight.interrupt(darius, 40.0)
	var third: float = fight.interrupt(darius, 40.0)
	assert_almost_eq(first, 40.0, 0.001)
	assert_almost_eq(second, 20.0, 0.001, "half the second time")
	assert_almost_eq(third, 40.0 / 3.0, 0.001, "a third the third time")
	assert_eq(fight.interrupt(fight.party[0], 40.0), 0.0, "nothing to interrupt when not charging")
	var other := _battle(7, true)
	var d2: Combatant = other.party[1]
	other.advance(100.0)
	other.use_skill(_charged(80, false), other.enemies[0])
	var hit := BattleAction.Hit.new(d2)
	assert_eq(other.interrupt(d2, 40.0, hit), 0.0, "an uninterruptible charge shrugs it off")
	assert_true(hit.resisted)
	var boss_fight := _battle(7, true, 8, true)
	var boss: Combatant = boss_fight.enemies[0]
	boss.commitment = {"ability": _charged(0), "target": boss_fight.party[0], "at": 0}
	assert_almost_eq(boss_fight.interrupt(boss, 40.0), 20.0, 0.001, "a boss takes half, a telegraph counts as charging")


func test_recovery_work_leaves_the_user_vulnerable_before_the_gauge_fills() -> void:
	var fight := _battle(7, true)
	var darius: Combatant = fight.party[1]
	fight.advance(100.0)
	var heavy: AbilityData = _charged(0)
	heavy.recovery_work = 28
	fight.use_skill(heavy, fight.enemies[0])
	assert_true(fight.timeline.is_recovering(darius))
	assert_true(fight.is_vulnerable(darius), "recovering is an opening")
	assert_eq(fight.get_gauge(darius), 0.0)
	fight.advance(1.0)
	assert_true(fight.timeline.is_recovering(darius), "still recovering after 14 of 28 work")
	fight.advance(1.01)
	assert_true(not fight.timeline.is_recovering(darius), "then the gauge starts filling")
	assert_true(fight.get_gauge(darius) > 0.0)


# ---- incapacitation, revival, the end ----------------------------------------

func test_a_stun_on_a_waiting_member_costs_the_held_turn() -> void:
	var fight := _battle(7, true, 30)
	var sergio: Combatant = fight.party[0]
	while not fight.ready_party.has(sergio):
		fight.advance(100.0)
		if fight.is_enemy_turn():
			fight.run_enemy_turn()
	var lost: Array[BattleAction] = []
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.kind == BattleAction.Kind.STUNNED:
			lost.append(a))
	sergio.add_status(STUNNED, fight.enemies[0])
	while not fight.is_enemy_turn():
		fight.advance(1.0)
	fight.run_enemy_turn()
	assert_true(not fight.ready_party.has(sergio), "the held turn is gone")
	assert_eq(lost.size(), 1)
	assert_true(sergio.stun_immune)


func test_a_knocked_out_member_leaves_the_ready_list_and_comes_back_on_revival() -> void:
	var fight := _battle(7, true)
	var sergio: Combatant = fight.party[0]
	fight.advance(100.0)
	fight.advance(100.0)
	sergio.state.take_damage(999)
	fight.guard()  # Darius acts; knockouts are collected.
	assert_true(not fight.ready_party.has(sergio))
	assert_true(not fight.timeline.has(sergio))
	fight.revive(sergio, 50)
	assert_true(fight.timeline.has(sergio))
	assert_eq(fight.get_gauge(sergio), 0.0, "revived with an empty gauge")


func test_victory_and_defeat_clear_the_ready_list() -> void:
	var fight := _battle(7, true)
	fight.advance(100.0)
	fight.advance(100.0)
	fight.enemies[0].state.take_damage(400)
	fight.guard()
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)
	assert_true(fight.ready_party.is_empty())
	assert_eq(fight.advance(10.0), 0.0, "the clock stops at the end")


# ---- statuses on the clock -----------------------------------------------------

func test_protective_buffs_run_on_beats_offense_and_damage_over_time_on_actions() -> void:
	assert_true(SCENE_SAFE.runs_on_time(), "defense up runs on time")
	assert_true(not PUMPED.runs_on_time(), "strength up counts actions")
	assert_true(not BLEEDING.runs_on_time(), "bleeding counts the bleeder's actions")
	assert_true(not SLOWED.runs_on_time())
	var fight := _battle(7, true)
	var sergio: Combatant = fight.party[0]
	sergio.add_status(SCENE_SAFE, sergio)
	var beats: int = sergio.get_status(&"scene_safe").turns_left
	_run(fight, TurnTimeline.BEAT * 0.99)
	assert_eq(sergio.get_status(&"scene_safe").turns_left, beats)
	_run(fight, TurnTimeline.BEAT * 0.02)
	assert_eq(sergio.get_status(&"scene_safe").turns_left, beats - 1, "one beat passed")
	_run(fight, TurnTimeline.BEAT * beats)
	assert_true(not sergio.has_status(&"scene_safe"), "it wore off on the clock, without him acting")
