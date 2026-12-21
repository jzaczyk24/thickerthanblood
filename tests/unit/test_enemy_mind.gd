extends TestCase
## Enemy intelligence and morale (docs/COMBAT_DESIGN.md, "How enemies make
## decisions"; ADR 0016). Deterministic: decisions read no RNG, morale rolls
## are fixed through [member EnemyMind.forced_morale].

const DEV: String = "res://data/abilities/dev/"
const AI: String = "res://data/abilities/dev/ai/"
const ENCOUNTER: String = "res://data/encounters/dev/ai_tier_%d.tres"

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002
	GameState.reset()


func after_each() -> void:
	GameState.reset()


## A plain party member: VIT 40 so enemy damage is tiny, TEC 40 so it
## never misses, LCK 0.
func _member(name_: String, hp: int = 100, spd: int = 5, skills: Array[AbilityData] = []) -> CharacterState:
	var data := CharacterData.new()
	data.id = StringName(name_.to_lower())
	data.display_name = name_
	data.base_stats = StatBlock.make(hp, 100, 30, 40, spd, 40, 0)
	data.skills = skills
	return CharacterState.new(data)


func _foe(tier: int, skills: Array[AbilityData] = [], traits: Array[StringName] = [], hp: int = 100,
		spd: int = 5, job: StringName = &"", sp: int = 100, str_: int = 10) -> CharacterState:
	var data := CharacterData.new()
	data.id = &"foe"
	data.display_name = "Foe %d" % tier
	data.base_stats = StatBlock.make(hp, sp, str_, 0, spd, 40, 0)
	data.intelligence_tier = tier
	data.archetype = job
	data.traits = traits
	data.skills = skills
	return CharacterState.new(data)


func _battle(members: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], foes, inventory, rng, allies)
	battle.start()
	return battle


func _move(path: String) -> AbilityData:
	return load(path) as AbilityData


func _hurt(c: Combatant, percent_left: int) -> void:
	c.state.take_damage(c.state.health - c.state.get_max_health() * percent_left / 100)


## Runs turns until [param who] acts; party members guard, enemies act.
func _turn_of(battle: Battle, who: Combatant, limit: int = 60) -> bool:
	for i: int in limit:
		if battle.is_over():
			return false
		var now: Combatant = battle.get_current_actor()
		if now == who:
			return true
		if now.is_party():
			battle.guard()
		else:
			battle.run_enemy_turn()
	return battle.get_current_actor() == who


func _reasons(choice: Dictionary) -> String:
	return " | ".join(choice["reasons"])


func _candidate(battle: Battle, enemy: Combatant, label: String) -> Dictionary:
	for c: Dictionary in battle.mind.reports[enemy]["candidates"]:
		if c["label"] == label:
			return c
	return {}


## A resolved party action for the observers to see.
func _seen(battle: Battle, kind: BattleAction.Kind, actor: Combatant, target: Combatant,
		setup: Callable = Callable()) -> void:
	var action := BattleAction.new(kind, actor, target)
	if setup.is_valid():
		setup.call(action)
	battle.mind.observe(action)


# ---- tiers ----------------------------------------------------------------------

func test_tier_one_keeps_the_simple_pick() -> void:
	var battle := _battle([_member("A")], [_foe(1, [_move(DEV + "jab.tres")])])
	var foe: Combatant = battle.enemies[0]
	assert_true(not battle.mind.uses_brain(foe), "tier I uses Battle's weighted pick")
	assert_true(_turn_of(battle, foe))
	battle.run_enemy_turn()
	assert_true(not battle.mind.reports.has(foe), "no scoring for tier I")
	assert_true(battle.mind.explain(foe)[1].contains("Tier I"), "the inspector says so")


func test_tier_two_goes_after_the_vulnerable_target() -> void:
	var battle := _battle([_member("A"), _member("B")], [_foe(2)])
	_hurt(battle.party[1], 20)
	var choice: Dictionary = battle.mind.decide(battle.enemies[0])
	assert_eq(choice["target"], battle.party[1], "goes after the hurt one")
	assert_true(_reasons(choice).contains("B is vulnerable"), _reasons(choice))


func test_tier_two_guards_when_hurt() -> void:
	var battle := _battle([_member("A")], [_foe(2)])
	_hurt(battle.enemies[0], 20)
	var choice: Dictionary = battle.mind.decide(battle.enemies[0])
	assert_true(choice["guard"], "guards: %s" % choice["label"])
	assert_true(_reasons(choice).contains("hurt: guards"))


func test_tier_three_protects_a_partner() -> void:
	var cover: AbilityData = _move(AI + "ai_cover.tres")
	var battle := _battle([_member("A")], [_foe(3, [cover], [], 100, 5, &"enforcer"), _foe(1)])
	_hurt(battle.enemies[1], 30)
	var choice: Dictionary = battle.mind.decide(battle.enemies[0])
	assert_eq(choice["ability"], cover)
	assert_eq(choice["target"], battle.enemies[1])
	assert_true(_reasons(choice).contains("protects"), _reasons(choice))
	var tier_two := _battle([_member("A")], [_foe(2, [cover]), _foe(1)])
	_hurt(tier_two.enemies[1], 30)
	assert_true(tier_two.mind.decide(tier_two.enemies[0])["ability"] != cover, "tier II does not think of it")


func test_tier_three_exploits_an_opening() -> void:
	var battle := _battle([_member("A"), _member("B")], [_foe(3)])
	battle.party[0].exposed = true
	var choice: Dictionary = battle.mind.decide(battle.enemies[0])
	assert_eq(choice["target"], battle.party[0])
	assert_true(_reasons(choice).contains("opening: A is exposed"), _reasons(choice))


func test_tier_three_interrupts_a_visible_setup() -> void:
	var stun: AbilityData = _move(DEV + "stun.tres")
	var battle := _battle([_member("A"), _member("B")], [_foe(3, [stun])])
	var buff: StatusData = load("res://data/statuses/dev/ai_enraged.tres")
	battle.party[1].add_status(buff, battle.party[1])
	var choice: Dictionary = battle.mind.decide(battle.enemies[0])
	assert_eq(choice["ability"], stun)
	assert_eq(choice["target"], battle.party[1])
	assert_true(_reasons(choice).contains("interrupts B's setup"), _reasons(choice))


func test_tier_four_saves_sp_until_an_opening() -> void:
	var jab: AbilityData = _move(DEV + "jab.tres")
	var bleed: AbilityData = _move(DEV + "bleed.tres")
	var battle := _battle([_member("A")], [_foe(4, [jab, bleed], [], 100, 5, &"", 20)])
	var foe: Combatant = battle.enemies[0]
	foe.state.spend_stamina(10)
	battle.mind.decide(foe)
	var saving: Dictionary = _candidate(battle, foe, "PLACEHOLDER Bleed on A")
	assert_true(_reasons(saving).contains("saving SP"), _reasons(saving))
	battle.party[0].exposed = true
	battle.mind.decide(foe)
	var spending: Dictionary = _candidate(battle, foe, "PLACEHOLDER Bleed on A")
	assert_true(not _reasons(spending).contains("saving SP"), "an opening is worth the SP")


func test_tier_four_adapts_to_counters() -> void:
	var battle := _battle([_member("A"), _member("B")], [_foe(4)])
	var foe: Combatant = battle.enemies[0]
	var a: Combatant = battle.party[0]
	assert_eq(battle.mind.decide(foe)["target"], a, "A first by default (ties keep order)")
	_seen(battle, BattleAction.Kind.ATTACK, foe, a, func(action: BattleAction) -> void:
		var hit := BattleAction.Hit.new(foe)
		hit.counter = true
		hit.by = a
		action.add_hit(hit))
	var choice: Dictionary = battle.mind.decide(foe)
	assert_eq(choice["target"], battle.party[1], "stops swinging into the counter")
	assert_true(_reasons(_candidate(battle, foe, "Attack on A")).contains("A counters"))


func test_tier_five_reads_guarding_and_telegraphs_the_answer() -> void:
	var breaker: AbilityData = _move(AI + "ai_guard_break.tres")
	var battle := _battle([_member("A"), _member("B")], [_foe(5, [breaker])])
	var foe: Combatant = battle.enemies[0]
	for i: int in 3:
		var who: Combatant = battle.party[i % 2]
		_seen(battle, BattleAction.Kind.GUARD, who, who)
	assert_eq(battle.mind.patterns(foe).size(), 1, "recognizes the party guarding")
	var choice: Dictionary = battle.mind.decide(foe)
	assert_eq(choice["ability"], breaker)
	assert_true(_reasons(choice).contains("pattern: the party keeps guarding"))
	assert_eq(choice["tell"], "Foe 5 changes stance.", "a visible tell before it lands")
	var lower := _battle([_member("A"), _member("B")], [_foe(4, [breaker])])
	for i: int in 3:
		_seen(lower, BattleAction.Kind.GUARD, lower.party[0], lower.party[0])
	assert_true(lower.mind.patterns(lower.enemies[0]).is_empty(), "tier IV doesn't track patterns")
	# The pattern fades when the tactic stops.
	for i: int in EnemyMind.WINDOW:
		_seen(battle, BattleAction.Kind.ATTACK, battle.party[0], foe)
	assert_true(battle.mind.patterns(foe).is_empty(), "faded after %d other actions" % EnemyMind.WINDOW)


func test_tier_five_answers_cover_with_an_area_move_and_marks_the_reviver() -> void:
	var sweep: AbilityData = _move(AI + "ai_sweep.tres")
	var battle := _battle([_member("A"), _member("B")], [_foe(5, [sweep])])
	var foe: Combatant = battle.enemies[0]
	for i: int in 2:
		_seen(battle, BattleAction.Kind.ATTACK, foe, battle.party[1], func(action: BattleAction) -> void:
			var hit := BattleAction.Hit.new(battle.party[0])
			hit.intercepted_for = battle.party[1]
			action.add_hit(hit))
	var choice: Dictionary = battle.mind.decide(foe)
	assert_eq(choice["ability"], sweep, "a two-target attack against repeated cover")
	assert_true(_reasons(choice).contains("pattern: someone keeps covering"))
	var medic := _battle([_member("A"), _member("B")], [_foe(5)])
	for i: int in 2:
		_seen(medic, BattleAction.Kind.SPECIAL, medic.party[1], medic.party[0], func(action: BattleAction) -> void:
			var hit := BattleAction.Hit.new(medic.party[0])
			hit.revived = true
			action.add_hit(hit))
	var pick: Dictionary = medic.mind.decide(medic.enemies[0])
	assert_eq(pick["target"], medic.party[1], "marks the one who keeps reviving")
	assert_true(_reasons(pick).contains("keeps bringing people back"))


func test_tier_six_reads_the_crew_and_fear_narrows_options() -> void:
	var heal: AbilityData = _move(DEV + "heal.tres")
	var battle := _battle([_member("A"), _member("Medic", 100, 5, [heal])],
			[_foe(6, [heal], [&"never_surrenders"])])
	var foe: Combatant = battle.enemies[0]
	var choice: Dictionary = battle.mind.decide(foe)
	assert_eq(choice["target"], battle.party[1])
	assert_true(_reasons(choice).contains("reads the crew: Medic is the medic"), _reasons(choice))
	_hurt(foe, 20)
	battle.mind.decide(foe)
	var report: Dictionary = battle.mind.reports[foe]
	assert_eq(report["note"], "fear narrows the options")
	for c: Dictionary in report["candidates"]:
		assert_true(not c["guard"] and c["ability"] != heal, "only attacks left: %s" % c["label"])


func test_telegraphed_move_waits_for_the_party_and_keeps_its_target() -> void:
	var haymaker: AbilityData = _move(AI + "ai_haymaker.tres")
	var battle := _battle([_member("A", 300, 3), _member("B", 300, 3)], [_foe(2, [haymaker], [], 100, 40, &"", 100, 60)])
	var foe: Combatant = battle.enemies[0]
	assert_true(_turn_of(battle, foe))
	var windup: BattleAction = battle.run_enemy_turn()
	assert_eq(windup.kind, BattleAction.Kind.WINDUP, "announced first")
	var locked: Combatant = foe.commitment["target"]
	assert_true(battle.describe_intent(foe).begins_with("Winding up PLACEHOLDER Haymaker"))
	var other: Combatant = battle.party[1] if locked == battle.party[0] else battle.party[0]
	_hurt(other, 10)
	while battle.get_current_actor() == foe:
		var held: BattleAction = battle.run_enemy_turn()
		assert_eq(held.kind, BattleAction.Kind.WINDUP, "held until the party has answered")
	assert_true(battle.get_current_actor().is_party())
	battle.guard()
	assert_true(_turn_of(battle, foe))
	var landed: BattleAction = battle.run_enemy_turn()
	assert_eq(landed.ability, haymaker, "lands after a party decision")
	assert_eq(landed.target, locked, "a locked target stays locked")
	assert_true(foe.commitment.is_empty())


func test_cooldowns_are_respected() -> void:
	var jab: AbilityData = _move(DEV + "jab.tres")
	var haymaker: AbilityData = _move(AI + "ai_haymaker.tres")
	var battle := _battle([_member("A", 100, 3)], [_foe(2, [jab, haymaker])])
	var foe: Combatant = battle.enemies[0]
	foe.cooldowns[haymaker.id] = 2
	assert_true(_turn_of(battle, foe))
	battle.run_enemy_turn()
	var offered: bool = battle.mind.reports[foe]["candidates"].any(func(c: Dictionary) -> bool: return c["ability"] == haymaker)
	assert_true(not offered, "still cooling down")
	assert_true(_turn_of(battle, foe))
	battle.run_enemy_turn()
	offered = battle.mind.reports[foe]["candidates"].any(func(c: Dictionary) -> bool: return c["ability"] == haymaker)
	assert_true(offered, "ready again")


func test_decisions_never_read_the_bag_or_the_rng() -> void:
	var bleed: AbilityData = _move(DEV + "bleed.tres")
	var empty := _battle([_member("A"), _member("B")], [_foe(5, [bleed])])
	inventory = Inventory.new()
	inventory.add(load("res://data/items/pizza_slice.tres"), 9)
	inventory.add(load("res://data/items/dev_revive.tres"), 9)
	var stocked := _battle([_member("A"), _member("B")], [_foe(5, [bleed])])
	var before: int = rng.state
	var one: Dictionary = empty.mind.decide(empty.enemies[0])
	var two: Dictionary = stocked.mind.decide(stocked.enemies[0])
	assert_eq(rng.state, before, "scoring reads no RNG")
	assert_eq(one["label"], two["label"], "the party's bag changes nothing")
	assert_eq(one["score"], two["score"])


# ---- morale -----------------------------------------------------------------------

## Party member A knocks out the first enemy.
func _drop_first(battle: Battle) -> BattleAction:
	var leader: Combatant = battle.enemies[0]
	leader.state.take_damage(leader.state.health - 1)
	assert_true(_turn_of(battle, battle.party[0]))
	return battle.attack(leader)


func test_coward_gives_up_when_the_leader_falls() -> void:
	var battle := _battle([_member("A", 100, 50)], [_foe(4, [], [&"leader"]), _foe(2, [], [&"coward"]), _foe(2)])
	battle.mind.forced_morale = 1
	var action: BattleAction = _drop_first(battle)
	assert_true(battle.enemies[1].departed, "surrendered")
	assert_eq(battle.enemies[1].left_how, &"surrender")
	assert_true(" ".join(action.notes).contains("gives up"))
	assert_true(not battle.timeline.has(battle.enemies[1]), "out of the queue")
	assert_true(not battle.get_turn_order().has(battle.enemies[1]), "out of the forecast")


func test_coward_who_holds_wavers_and_terms_open() -> void:
	var battle := _battle([_member("A", 100, 50)], [_foe(4, [], [&"leader"]), _foe(2, [], [&"coward"])])
	battle.mind.forced_morale = 0
	assert_true(not battle.can_negotiate())
	_drop_first(battle)
	assert_true(battle.enemies[1].wavering, "wavers")
	assert_true(battle.can_negotiate(), "terms are possible before Alex spends SP")


func test_hired_gun_runs_when_the_employer_falls() -> void:
	var battle := _battle([_member("A", 100, 50)], [_foe(4, [], [&"leader"]), _foe(2, [], [&"hired"])])
	_drop_first(battle)
	assert_eq(battle.enemies[1].left_how, &"flee")
	assert_true(battle.is_over(), "no hostiles left")
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)


func test_loyal_soldier_gets_angrier_once_per_event() -> void:
	var battle := _battle([_member("A", 100, 50)], [_foe(2), _foe(3, [], [&"loyal"])])
	var action: BattleAction = _drop_first(battle)
	var loyal: Combatant = battle.enemies[1]
	assert_eq(loyal.rage, 1)
	assert_true(loyal.has_status(&"ai_enraged"), "hits harder")
	battle.mind.observe(action)
	assert_eq(loyal.rage, 1, "resolved once per event")


func test_professional_covers_a_retreat() -> void:
	var battle := _battle([_member("A", 100, 50)],
			[_foe(2), _foe(5, [], [&"professional"]), _foe(2, [], [], 100)])
	_hurt(battle.enemies[2], 30)
	_drop_first(battle)
	assert_eq(battle.enemies[2].left_how, &"retreat")
	assert_true(battle.enemies[1].guarding, "the professional covers it")


func test_never_surrenders_and_peaceful_win() -> void:
	var battle := _battle([_member("A", 100, 50)], [_foe(4, [], [&"leader"]), _foe(6, [], [&"never_surrenders", &"coward"])])
	battle.mind.forced_morale = 1
	_drop_first(battle)
	assert_true(not battle.enemies[1].departed, "never surrenders")
	var last := _battle([_member("A", 100, 50)], [_foe(2, [], [&"coward"]), _foe(2, [], [&"coward"])])
	last.mind.forced_morale = 1
	last.enemies[0].left_how = &"surrender"
	assert_true(_turn_of(last, last.party[0]))
	var action := BattleAction.new(BattleAction.Kind.SURRENDER, last.party[0], last.enemies[0])
	var hit := BattleAction.Hit.new(last.enemies[0])
	hit.departed = true
	action.add_hit(hit)
	last.depart(last.enemies[0])
	last.mind.observe(action)
	assert_true(last.enemies[1].departed, "the other coward follows")
	last.guard()
	assert_eq(last.outcome, Battle.Outcome.VICTORY)
	assert_true(last.peaceful, "everyone gave up: a peaceful win with full progression")


# ---- encounters -------------------------------------------------------------------

func test_representative_encounters_for_every_tier() -> void:
	for tier: int in range(1, 7):
		var fight: EncounterData = load(ENCOUNTER % tier) as EncounterData
		assert_true(fight != null and not fight.enemies.is_empty(), "tier %d encounter" % tier)
		var foes: Array[CharacterState] = []
		var top: int = 0
		for data: CharacterData in fight.enemies:
			foes.append(CharacterState.new(data))
			top = maxi(top, data.intelligence_tier)
		assert_eq(top, tier, "tier %d encounter is led by a tier %d enemy" % [tier, tier])
		var members: Array[CharacterState] = [
			CharacterState.new(load("res://data/characters/player.tres")),
			CharacterState.new(load("res://data/characters/alex.tres")),
			CharacterState.new(load("res://data/characters/darius.tres")),
			CharacterState.new(load("res://data/characters/tina.tres")),
		]
		var battle := _battle(members, foes)
		for enemy: Combatant in battle.enemies:
			assert_eq(enemy.state.get_max_health(), enemy.state.data.base_stats.max_health,
					"one authored difficulty: no stat scaling")
		var turns: int = 0
		while not battle.is_over() and turns < 400:
			var now: Combatant = battle.get_current_actor()
			if now.is_party():
				battle.attack(battle.get_living_enemies()[0])
			else:
				battle.run_enemy_turn()
			turns += 1
		assert_true(battle.is_over(), "tier %d encounter resolves (%d turns)" % [tier, turns])
		for enemy: Combatant in battle.enemies:
			if enemy.state.data.intelligence_tier >= 2 and enemy.turns_taken > 0:
				assert_true(battle.mind.reports.has(enemy), "%s decided by scoring" % enemy.get_display_name())
