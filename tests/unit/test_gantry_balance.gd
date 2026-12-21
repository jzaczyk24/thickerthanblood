extends TestCase
## The Gantry balance pass (2026-12-20, docs/GANTRY_BALANCE.md): what the
## party earns by reading Volkov right (disruption, footing, overcommitting,
## Tina's anticipation, III's press), the BRACES belief, and the fairness
## rules those mechanics must keep (no hidden state, no crowd-control lock,
## the sim policies measuring decisions rather than luck).

const SLOWED: StatusData = preload("res://data/statuses/kits/slowed.tres")
const SCENE_SAFE: StatusData = preload("res://data/statuses/kits/scene_safe.tres")
const O = preload("res://src/combat/boss/volkov_mind/volkov_observation.gd")
const B = preload("res://src/combat/boss/volkov_mind/volkov_belief_model.gd")
const CHIPS: String = "res://data/items/chips.tres"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.cancel_transition()
	MusicManager.stop(0.0)
	GameState.reset()


# ---- helpers ------------------------------------------------------------------

func _setup(id_: StringName, phase: int = -1) -> GantrySetup:
	return GantrySetup.build(GantrySetup.load_preset(id_), phase, -1)


func _battle(id_: StringName, seed: int = 1000, phase: int = -1) -> Battle:
	var fight: Battle = _setup(id_, phase).make_battle(seed)
	fight.start()
	return fight


func _boss(fight: Battle) -> Combatant:
	return fight.enemies[0]


func _kit(fight: Battle) -> VolkovKit:
	return fight.enemies[0].kit as VolkovKit


func _member(fight: Battle, id_: StringName) -> Combatant:
	for c: Combatant in fight.party:
		if c.state.data.id == id_:
			return c
	return null


## Plays (bot) until it's [param who]'s turn.
func _until_turn(fight: Battle, who: Combatant, limit: int = 400) -> bool:
	var bot := GantryBot.new()
	for i: int in limit:
		if fight.is_over():
			return false
		if fight.get_current_actor() == who:
			return true
		if fight.is_player_turn():
			bot.act(fight)
		else:
			fight.run_enemy_turn()
	return false


## A party action on Volkov, as the engine would report it to the kit.
func _party_hit(fight: Battle, actor: Combatant, slowed: bool = false) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, actor, _boss(fight))
	var hit := BattleAction.Hit.new(_boss(fight))
	hit.damage = 10
	if slowed:
		hit.statuses_added.append(SLOWED)
	action.add_hit(hit)
	return action


## One of Volkov's blows on [param on]; [param shape] sets how it went.
func _his_blow(fight: Battle, skill_id: StringName, on: Combatant, shape: Dictionary = {}) -> BattleAction:
	var skill: AbilityData = _kit(fight).move(skill_id)
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, _boss(fight), on)
	action.ability = skill
	var hit := BattleAction.Hit.new(on)
	hit.damage = int(shape.get("damage", 30))
	hit.guarded = bool(shape.get("guarded", false))
	hit.missed = bool(shape.get("missed", false))
	if shape.has("for"):
		hit.intercepted_for = shape["for"]
	action.add_hit(hit)
	return action


func _played(fight: Battle, policy: String) -> Battle:
	GantryPolicy.named(policy).play(fight)
	return fight


# ---- I: disrupting the plan -----------------------------------------------------

func test_disruptions_weaken_contingency_plan_down_to_a_floor() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var data: VolkovKitData = kit.vk()
	assert_eq(kit.contingency_percent_now(), data.contingency_percent, "undisturbed: the full plan")
	kit.on_action(_party_hit(fight, _member(fight, &"alex"), true))
	assert_eq(kit.disruptions, 1, "a slow on him counts")
	assert_eq(kit.contingency_percent_now(), data.contingency_percent - data.disruption_percent)
	kit.disruptions = 50
	assert_eq(kit.contingency_percent_now(), data.contingency_floor_percent, "never below the floor")


func test_contingency_plan_heals_what_is_left_and_says_so() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	assert_true(_until_turn(fight, _boss(fight)), "his turn")
	var boss: Combatant = _boss(fight)
	boss.state.health = boss.state.get_max_health() / 4
	kit.disruptions = 2
	var expect: int = kit.contingency_percent_now()
	var before: int = boss.state.health
	var done: BattleAction = kit._contingency_plan()
	assert_eq(done.amount, mini(boss.state.get_max_health() * expect / 100, boss.state.get_max_health() - before))
	assert_true(" ".join(done.notes).contains("plan is off"), "the field shows it was disrupted")
	assert_eq(kit.disruptions, 0, "the count starts over")


func test_a_plain_hit_is_not_a_disruption() -> void:
	var fight: Battle = _battle(&"main_story")
	_kit(fight).on_action(_party_hit(fight, _member(fight, &"player")))
	assert_eq(_kit(fight).disruptions, 0)


# ---- footing: a fresh slow costs him ground once ------------------------------------

func test_a_fresh_slow_costs_him_ground_once_between_his_turns() -> void:
	var fight: Battle = _battle(&"main_story")
	var boss: Combatant = _boss(fight)
	assert_true(_until_turn(fight, _member(fight, &"player")), "Sergio's turn")
	var kit: VolkovKit = _kit(fight)
	var before: float = fight.timeline.get_work(boss)
	var first: BattleAction = _party_hit(fight, _member(fight, &"darius"), true)
	kit.on_action(first)
	assert_true(" ".join(first.notes).contains("loses his footing"))
	var later: float = fight.timeline.get_work(boss)
	assert_true(later > before, "his turn moved back (%.0f -> %.0f)" % [before, later])
	var second: BattleAction = _party_hit(fight, _member(fight, &"darius"), true)
	kit.on_action(second)
	assert_true(not " ".join(second.notes).contains("loses his footing"), "no chain: once until he acts")
	assert_eq(fight.timeline.get_work(boss), later)


func test_refreshing_a_slow_he_is_already_under_costs_nothing() -> void:
	var fight: Battle = _battle(&"main_story")
	var boss: Combatant = _boss(fight)
	assert_true(_until_turn(fight, _member(fight, &"player")), "Sergio's turn")
	boss.add_status(SLOWED, _member(fight, &"darius"))
	var kit: VolkovKit = _kit(fight)
	kit.on_action(_party_hit(fight, _member(fight, &"player")))  # he was slowed before this action
	var again: BattleAction = _party_hit(fight, _member(fight, &"darius"), true)
	kit.on_action(again)
	assert_true(not (" ".join(again.notes).contains("loses his footing")))


# ---- answered blows: he overcommits ----------------------------------------------

func test_stepping_in_front_of_his_blow_leaves_him_open() -> void:
	var fight: Battle = _battle(&"main_story")
	var sergio: Combatant = _member(fight, &"player")
	var tina: Combatant = _member(fight, &"tina")
	var blow: BattleAction = _his_blow(fight, &"volkov_exploit", sergio, {"for": tina})
	_boss(fight).exposed = false
	_kit(fight).on_action(blow)
	assert_true(_boss(fight).exposed, "the next hit on him lands harder")
	assert_true(" ".join(blow.notes).contains("overcommits"))


func test_an_answered_announced_blow_pushes_his_next_turn_back() -> void:
	var fight: Battle = _battle(&"main_story", 1000, 2)
	assert_true(_until_turn(fight, _member(fight, &"player")), "Sergio's turn")
	var kit: VolkovKit = _kit(fight)
	var before: float = fight.timeline.get_work(_boss(fight))
	var blow: BattleAction = _his_blow(fight, &"volkov_neutralize", _member(fight, &"darius"), {"guarded": true})
	kit._landing = true
	kit.on_action(blow)
	kit._landing = false
	assert_true(fight.timeline.get_work(_boss(fight)) > before, "a failed gamble costs him time")
	assert_true(_boss(fight).exposed)
	assert_true(not _boss(fight).bonus_pending, "an answered blow earns no press")


func test_an_unanswered_announced_blow_in_iii_lets_him_press() -> void:
	var fight: Battle = _battle(&"main_story", 1000, 2)
	var kit: VolkovKit = _kit(fight)
	assert_eq(kit.phase, 2)
	var blow: BattleAction = _his_blow(fight, &"volkov_neutralize", _member(fight, &"darius"))
	kit._landing = true
	kit.on_action(blow)
	kit._landing = false
	assert_true(_boss(fight).bonus_pending, "ignored, it lands clean and he keeps going")
	assert_true(" ".join(blow.notes).contains("presses the advantage"))


func test_last_resort_never_earns_a_press() -> void:
	var fight: Battle = _battle(&"main_story", 1000, 2)
	var kit: VolkovKit = _kit(fight)
	var blow: BattleAction = _his_blow(fight, &"volkov_last_resort", _member(fight, &"darius"))
	kit._landing = true
	kit.on_action(blow)
	kit._landing = false
	assert_true(not (_boss(fight).bonus_pending))


func test_an_unannounced_blow_never_presses_or_overextends() -> void:
	var fight: Battle = _battle(&"main_story", 1000, 2)
	var blow: BattleAction = _his_blow(fight, &"volkov_breakthrough", _member(fight, &"darius"), {"guarded": true})
	_kit(fight).on_action(blow)
	assert_true(not (_boss(fight).bonus_pending))
	assert_true(not (" ".join(blow.notes).contains("overcommits")))


# ---- Tina's anticipation -----------------------------------------------------

func test_a_hit_on_someone_tina_already_protected_brings_her_turn_forward() -> void:
	var fight: Battle = _battle(&"main_story")
	assert_true(_until_turn(fight, _member(fight, &"player")), "Sergio's turn")
	var tina: Combatant = _member(fight, &"tina")
	var darius: Combatant = _member(fight, &"darius")
	darius.add_status(SCENE_SAFE, tina)
	fight.shift_turn(tina, 60.0)  # room to come forward
	var before: float = fight.timeline.get_work(tina)
	var blow: BattleAction = _his_blow(fight, &"volkov_exploit", darius)
	_kit(fight).on_action(blow)
	assert_true(fight.timeline.get_work(tina) < before, "she was ready for it")
	assert_true(" ".join(blow.notes).contains("was ready for it"))


func test_her_preparation_blunts_his_offensive_moves() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	var skill: AbilityData = kit.move(&"volkov_exploit")
	var plain: int = kit.strike_percent(darius, skill, {})
	darius.add_status(SCENE_SAFE, _member(fight, &"tina"))
	assert_eq(kit.strike_percent(darius, skill, {}), plain - kit.vk().prepared_percent)


func test_marked_blows_give_two_party_decisions_to_answer() -> void:
	var fight: Battle = _battle(&"main_story")
	assert_eq(_kit(fight).vk().mark_window, 2, "two decisions: one to see it, one to answer it")


# ---- BRACES: he learns who takes it on the guard ------------------------------------

func test_blocking_his_blows_builds_a_braces_belief() -> void:
	var mind := VolkovMind.new(1)
	var o := VolkovObservation.new()
	o.seq = 1
	o.kind = O.BLOCKED
	o.who = 2
	o.on = O.SELF
	var batch: Array[VolkovObservation] = [o]
	mind.observe(batch)
	assert_true(mind.beliefs.weight(2, B.BRACES) > 0.0, "one block is noticed")
	assert_eq(mind.beliefs.weight(1, B.BRACES), 0.0, "only about who blocked")


func test_in_iii_he_marks_someone_who_braces_less_often() -> void:
	var fight: Battle = _battle(&"main_story", 1000, 2)
	var kit: VolkovKit = _kit(fight)
	var pick: int = kit.mind.decision._best_target(kit.perception.scene(), kit.mind.beliefs)
	assert_true(pick >= 0)
	for i: int in 5:
		var o := VolkovObservation.new()
		o.seq = 100 + i
		o.kind = O.BLOCKED
		o.who = pick
		o.on = O.SELF
		var batch: Array[VolkovObservation] = [o]
		kit.mind.observe(batch)
	assert_true(kit.mind.decision._brace(kit.mind.beliefs, pick) > 0.0)
	assert_true(kit.mind.decision._best_target(kit.perception.scene(), kit.mind.beliefs) != pick,
			"he stops feeding a wall")


# ---- fairness ----------------------------------------------------------------

func test_hidden_stamina_and_bag_never_change_the_balanced_fight() -> void:
	# Same seed, same decisions by the party: a different bag and hidden SP
	# that never crosses a visible band leave his whole fight identical.
	var a: Battle = _battle(&"main_story", 1004)
	var setup: GantrySetup = _setup(&"main_story")
	setup.bag.add(load(CHIPS), 9)
	var b: Battle = setup.make_battle(1004)
	b.start()
	var logs: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	var fights: Array[Battle] = [a, b]
	for n: int in 2:
		var fight: Battle = fights[n]
		var into: PackedStringArray = logs[n]
		fight.action_resolved.connect(func(act: BattleAction) -> void:
			if act.actor == _boss(fight):
				into.append("%d %s %s" % [fight.turn_count, act.ability.id if act.ability != null else &"attack",
						act.target.get_display_name() if act.target != null else "-"]))
		GantryPolicy.named("coordinated").play(fight, 160)
	assert_true(logs[0].size() > 10)
	assert_eq(logs[1], logs[0], "nothing hidden changes what he does")


func test_policies_measure_decisions_not_luck() -> void:
	# Paired seeds: the coordinated party should clear far more of them than
	# the one mashing Attack. (Rates: docs/GANTRY_BALANCE.md.)
	var basic: int = 0
	var coordinated: int = 0
	for seed: int in range(2000, 2040):
		if _played(_battle(&"main_story", seed), "basic").outcome == Battle.Outcome.VICTORY:
			basic += 1
		GameState.reset()
		if _played(_battle(&"main_story", seed), "coordinated").outcome == Battle.Outcome.VICTORY:
			coordinated += 1
		GameState.reset()
	assert_true(coordinated >= basic + 10, "coordinated %d vs basic %d of 40" % [coordinated, basic])


func test_the_busiest_woman_in_queens_stays_possible() -> void:
	# Tina playing well while the other three only mash Attack (the closest
	# the sims come to the achievement) still wins some fights.
	var wins: int = 0
	for seed: int in range(1000, 1012):
		if _played(_battle(&"main_story", seed), "busiest").outcome == Battle.Outcome.VICTORY:
			wins += 1
		GameState.reset()
	assert_true(wins > 0, "legitimately possible (%d of 12)" % wins)
