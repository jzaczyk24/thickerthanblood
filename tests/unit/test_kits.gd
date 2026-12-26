extends TestCase
## The four character kits (docs/COMBAT_DESIGN.md, ADR 0012): Sergio's
## styles and Made in Queens, Alex's Influence, phonebook and Everybody
## Eats, Darius's Heat and Everything Must Go, Tina's Triage, standing orders
## and Golden Hour. Headless and seeded.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"
const DARIUS: String = "res://data/characters/darius.tres"
const TINA: String = "res://data/characters/tina.tres"
const KIT_ST: String = "res://data/statuses/kits/"

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002


## A party member from their character file, with a private copy of the kit
## that [param edit] can change: [code]func(kit: KitData) -> void[/code].
func _member(path: String, edit: Callable = Callable()) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	data.kit = data.kit.duplicate() as KitData
	if edit.is_valid():
		edit.call(data.kit)
	return CharacterState.new(data)


## An enemy: TEC 40 so it never misses, LCK 0 so it never dodges.
func _foe(hp: int, str_: int = 1, spd: int = 5, skills: Array[AbilityData] = [], chance: float = 0.0,
		weak: Array[StringName] = []) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, str_, 0, spd, 40, 0)
	data.skills = skills
	data.special_chance = chance
	data.weaknesses = weak
	return CharacterState.new(data)


func _battle(party: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(party.slice(1))
	var battle := Battle.new(party[0], foes, inventory, rng, allies)
	battle.start()
	return battle


## Passes turns (party members guard, enemies act) until [param who] is up.
func _turn_of(battle: Battle, who: Combatant, limit: int = 40) -> bool:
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


func _noted(action: BattleAction, prefix: String) -> bool:
	for note: String in action.notes:
		if note.begins_with(prefix):
			return true
	return false


func _skill(owner: String, id: String) -> AbilityData:
	return load("res://data/abilities/%s/%s.tres" % [owner, id])


func _status(id: String) -> StatusData:
	return load(KIT_ST + id + ".tres")


# ---- Sergio ---------------------------------------------------------------

func test_style_change_is_free_and_once_a_turn() -> void:
	var battle := _battle([_member(SERGIO)] as Array[CharacterState], [_foe(500)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	var kit := sergio.kit as SergioKit
	assert_eq(kit.current_style().id, &"brawler", "starts as a Brawler")
	var brawler_str: int = sergio.get_stat(&"attack")
	var options: Array[KitOption] = battle.get_signature_options()
	assert_eq(options.size(), 4, "four styles")
	assert_true(not options[0].enabled, "already in that style")
	var change: BattleAction = battle.use_signature(1)
	assert_eq(change.kind, BattleAction.Kind.FREE)
	assert_eq(battle.get_current_actor(), sergio, "the turn goes on")
	assert_eq(kit.current_style().id, &"boxer")
	assert_true(sergio.get_stat(&"attack") < brawler_str, "Boxer loses the Brawler's STR")
	assert_true(sergio.get_points(&"evasion") > 0 and sergio.get_points(&"counter") > 0, "Boxer: evasion, counters")
	assert_eq(battle.use_signature(2), null, "Adaptability: one change a turn")
	assert_true(not battle.get_signature_options()[2].enabled)


func test_styles_trade_off() -> void:
	var battle := _battle([_member(SERGIO, func(k: KitData) -> void: (k as SergioKitData).starting_style = 2)]
			as Array[CharacterState], [_foe(500)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	var kit := sergio.kit as SergioKit
	assert_eq(kit.current_style().id, &"enforcer")
	assert_true(sergio.get_speed() < sergio.state.get_stats().speed, "Enforcer: slower turns")
	assert_true(sergio.get_stat(&"defense") > sergio.state.get_stats().defense, "Enforcer: VIT")
	assert_eq(kit.threat(), 3, "Enforcer draws enemies")
	assert_true(kit.guards_interceptions())
	kit.style = 0
	assert_eq(kit.recovery_extra(), 15.0, "Brawler: longer recovery")
	kit.style = 3
	assert_true(kit.item_bonus_percent() > 0 and kit.status_bonus() > 0, "Operator: items and statuses")
	assert_true(kit.damage_percent(null, true) < 0, "Operator: less direct damage")


func test_style_ranks_scale_advantages_only() -> void:
	var battle := _battle([_member(SERGIO, func(k: KitData) -> void:
			(k as SergioKitData).style_ranks = [3, 3, 3, 3] as Array[int])] as Array[CharacterState],
			[_foe(500)] as Array[CharacterState])
	var kit := battle.party[0].kit as SergioKit
	kit.style = 2
	assert_eq(kit.stat_percent(&"defense"), 37, "rank 3: +50% on the advantage")
	assert_eq(kit.stat_percent(&"speed"), -15, "the tradeoff stays")


func test_made_in_queens_marks_one_per_action() -> void:
	var tina: CharacterState = _member(TINA)
	var foe: CharacterState = _foe(900, 1, 25, [] as Array[AbilityData], 0.0, [&"strike"] as Array[StringName])
	var battle := _battle([_member(SERGIO), tina] as Array[CharacterState], [foe] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	var kit := sergio.kit as SergioKit
	assert_true(_turn_of(battle, sergio))
	battle.attack(battle.enemies[0])
	assert_eq(kit.marks, 1, "exploiting a weakness")
	assert_true(_turn_of(battle, sergio))
	battle.use_signature(1)
	battle.use_skill(_skill("sergio", "one_two"), battle.enemies[0])
	assert_eq(kit.marks, 2, "weakness and a new style in one action: still one mark")
	assert_true(_turn_of(battle, sergio))
	# Waiting for his turn can earn one (a counter on the weakness).
	var before: int = kit.marks
	battle.party[1].add_status(_status("taunting"), null)
	battle.use_skill(_skill("sergio", "i_got_you"), battle.party[1])
	assert_eq(kit.marks, before, "covering alone earns nothing")
	assert_true(battle.get_current_actor() == battle.enemies[0] or _turn_of(battle, battle.enemies[0]))
	battle.run_enemy_turn()
	assert_eq(kit.marks, mini(before + 1, 4), "intercepting the attack on Tina")


func test_made_in_queens_hits_per_neighborhood() -> void:
	var battle := _battle([_member(SERGIO, func(k: KitData) -> void:
			(k as SergioKitData).start_marks = 4
			(k as SergioKitData).neighborhoods_completed = 3)] as Array[CharacterState],
			[_foe(5000)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	assert_eq(battle.get_ultimate_name(), "Made in Queens")
	assert_eq(battle.why_no_ultimate(), "")
	var action: BattleAction = battle.use_ultimate(battle.enemies[0])
	assert_eq(action.kind, BattleAction.Kind.ULTIMATE)
	assert_eq(action.hits[0].parts.size(), 5, "base strike, three neighborhoods, the watch")
	assert_eq(action.backdrops, PackedStringArray(["Whitestone", "Flushing", "Jamaica"]))
	assert_eq(action.cut_ins[0]["text"], "Sergio adjusts his watch.")
	assert_eq((sergio.kit as SergioKit).marks, 0, "meter spent")
	assert_true(battle.why_no_ultimate() != "" or battle.get_current_actor() != sergio)


func test_made_in_queens_with_no_neighborhoods() -> void:
	var battle := _battle([_member(SERGIO, func(k: KitData) -> void: (k as SergioKitData).start_marks = 4)]
			as Array[CharacterState], [_foe(5000)] as Array[CharacterState])
	assert_true(_turn_of(battle, battle.party[0]))
	assert_eq(battle.use_ultimate(battle.enemies[0]).hits[0].parts.size(), 2, "base strike and the watch")


# ---- Alex -----------------------------------------------------------------

func test_influence_from_commands_and_first_theft() -> void:
	var battle := _battle([_member(ALEX), _member(SERGIO)] as Array[CharacterState],
			[_foe(900)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	var kit := alex.kit as AlexKit
	assert_eq(kit.influence, 2, "starts at 2 of 6")
	assert_true(_turn_of(battle, alex))
	battle.use_skill(_skill("alex", "family_business"), battle.party[1])
	assert_eq(kit.influence, 3, "a successful command")
	assert_true(_turn_of(battle, alex))
	battle.enemies[0].add_status(load("res://data/statuses/dev/hasted.tres"), battle.enemies[0])
	var take: BattleAction = battle.use_skill(_skill("alex", "hostile_takeover"), battle.enemies[0])
	assert_eq(take.hits[0].buff_taken.id, &"hasted")
	assert_true(alex.has_status(&"hasted") and not battle.enemies[0].has_status(&"hasted"), "buff moved to Alex")
	assert_eq(kit.influence, 5, "first theft: +2")


func test_calls_cost_influence_and_cool_down() -> void:
	var battle := _battle([_member(ALEX)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	var kit := alex.kit as AlexKit
	assert_true(_turn_of(battle, alex))
	var options: Array[KitOption] = battle.get_signature_options()
	assert_eq(options.size(), 6, "six equipped contacts")
	assert_true(options.any(func(o: KitOption) -> bool: return o.enabled), "an early call is always reachable")
	var sunday: int = kit.kit().get_equipped().find(kit.kit().contacts.filter(
			func(c: ContactData) -> bool: return c.id == &"sunday_ride")[0])
	var call: BattleAction = battle.use_signature(sunday)
	assert_eq(call.kind, BattleAction.Kind.CALL)
	assert_eq(kit.influence, 1)
	assert_eq(alex.state.stamina, alex.state.get_max_stamina(), "calls cost no SP")
	assert_eq(call.cut_ins[0]["text"], "It's me. My father needs a favor.")
	assert_true(_turn_of(battle, alex))
	assert_true(not battle.get_signature_options()[sunday].enabled, "cooling down")
	assert_true(battle.get_signature_options()[sunday].why.contains("in 1 Alex turn"), "one more Alex turn")
	battle.guard()
	assert_true(_turn_of(battle, alex))
	assert_true(battle.get_signature_options()[sunday].enabled, "ready after two Alex turns")


func test_after_the_funeral_someone_answers_once() -> void:
	var battle := _battle([_member(ALEX, func(k: KitData) -> void:
			(k as AlexKitData).after_funeral = true
			(k as AlexKitData).start_influence = 6)] as Array[CharacterState],
			[_foe(900)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	assert_true(_turn_of(battle, alex))
	var first: BattleAction = battle.use_signature(4)
	assert_eq(first.cut_ins.size(), 2)
	assert_eq(first.cut_ins[0]["text"], "It's me,")
	assert_eq(first.cut_ins[1]["text"], "Yeah, kid. Where are you?")
	assert_true(_turn_of(battle, alex))
	assert_eq(battle.use_signature(5, battle.enemies[0]).cut_ins.size(), 0, "only the first time")


func test_everybody_eats() -> void:
	var tina: CharacterState = _member(TINA)
	tina.take_damage(40)
	var battle := _battle([_member(ALEX, func(k: KitData) -> void: (k as AlexKitData).start_influence = 5), tina]
			as Array[CharacterState], [_foe(2000), _foe(2000)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	var kit := alex.kit as AlexKit
	assert_true(_turn_of(battle, alex))
	assert_eq(battle.why_no_ultimate(), "Requires 6 Influence. Available 5.", "shows the missing condition")
	battle.use_signature(5)
	assert_true(_turn_of(battle, alex))
	kit.influence = 6
	var eats: BattleAction = battle.use_ultimate()
	assert_eq(eats.cut_ins[0]["text"], "Yeah. Everybody.")
	assert_eq(eats.cut_ins.size(), 7, "the line, then all six contacts")
	assert_eq(kit.influence, 0)
	assert_true(kit.cooldowns.is_empty(), "cooldowns cleared")
	assert_true(battle.enemies.all(func(e: Combatant) -> bool: return e.state.health < 2000), "area attack")
	assert_true(battle.party[1].has_status(&"everybody_eats"), "stat boost")
	assert_true(eats.effects.has(&"convoy"))


func test_sit_down_needs_terms_and_no_boss() -> void:
	var battle := _battle([_member(ALEX)] as Array[CharacterState], [_foe(900), _foe(900)] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	var sit: AbilityData = _skill("alex", "the_sit_down")
	assert_true(_turn_of(battle, alex))
	assert_eq(battle.why_not(sit), "No terms possible here.", "eligibility before spending")
	battle.terms_possible = true
	alex.state.restore_stamina(99)
	var done: BattleAction = battle.use_skill(sit)
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)
	assert_true(battle.peaceful)
	assert_true(done.hits.all(func(h: BattleAction.Hit) -> bool: return h.departed))
	var boss: CharacterState = _foe(900)
	boss.data.is_boss = true
	var second := _battle([_member(ALEX)] as Array[CharacterState], [boss] as Array[CharacterState])
	second.terms_possible = true
	assert_true(_turn_of(second, second.party[0]))
	assert_eq(second.why_not(sit), "No terms possible here.", "bosses never take terms")


## Runs [param command] for [param by]. A charged move (ADR 0037) goes off
## once its charge runs out: steps the fight (enemies act, other members
## guard) until it lands and returns what landed; anything else is returned
## as it is.
func _landed(battle: Battle, by: Combatant, command: Callable) -> BattleAction:
	var out: Array[BattleAction] = []
	var grab := func(a: BattleAction) -> void:
		if a.actor == by and a.kind != BattleAction.Kind.CHARGE and out.is_empty():
			out.append(a)
	battle.action_resolved.connect(grab)
	var started: BattleAction = command.call()
	if started == null or started.kind != BattleAction.Kind.CHARGE:
		battle.action_resolved.disconnect(grab)
		return started
	var guard: int = 0
	while out.is_empty() and not battle.is_over() and guard < 50:
		guard += 1
		if battle.is_enemy_turn():
			battle.run_enemy_turn()
		elif battle.is_player_turn():
			battle.guard()
	battle.action_resolved.disconnect(grab)
	return out[0] if not out.is_empty() else null


func test_tow_removes_a_foe_but_only_hurts_a_boss() -> void:
	var boss: CharacterState = _foe(2000)
	boss.data.is_boss = true
	var battle := _battle([_member(ALEX, func(k: KitData) -> void: (k as AlexKitData).start_influence = 6)]
			as Array[CharacterState], [_foe(900), boss] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	assert_true(_turn_of(battle, alex))
	var tow: BattleAction = _landed(battle, alex, func() -> BattleAction: return battle.use_signature(1, battle.enemies[0]))
	assert_true(tow.hits[0].departed and battle.enemies[0].is_out(), "towed")
	assert_true(not tow.knocked_out.has(battle.enemies[0]), "removed, not knocked out")
	assert_true(_turn_of(battle, alex))
	(alex.kit as AlexKit).cooldowns.clear()
	(alex.kit as AlexKit).influence = 6
	var on_boss: BattleAction = _landed(battle, alex, func() -> BattleAction: return battle.use_signature(1, battle.enemies[1]))
	assert_true(not on_boss.hits[0].departed and on_boss.hits[0].damage > 0, "heavy damage instead")


# ---- Darius ------------------------------------------------------------------

func _hit(action: BattleAction, on: Combatant, by: Combatant = null) -> BattleAction.Hit:
	var hit := BattleAction.Hit.new(on)
	hit.by = by
	action.add_hit(hit)
	return hit


func test_heat_rules() -> void:
	var battle := _battle([_member(DARIUS), _member(SERGIO)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var foe: Combatant = battle.enemies[0]
	var kit := darius.kit as DariusKit
	var mine := BattleAction.new(BattleAction.Kind.ATTACK, darius, foe)
	_hit(mine, foe).damage = 10
	kit.on_action(mine)
	assert_eq(kit.heat, 1, "a successful attack")
	var crit := BattleAction.new(BattleAction.Kind.ATTACK, darius, foe)
	var h := _hit(crit, foe)
	h.damage = 10
	h.critical = true
	kit.on_action(crit)
	assert_eq(kit.heat, 3, "a critical adds one extra")
	var dodge := BattleAction.new(BattleAction.Kind.ATTACK, foe, darius)
	var d := _hit(dodge, darius)
	d.missed = true
	_hit(dodge, foe, darius).damage = 5
	dodge.hits[1].counter = true
	kit.on_action(dodge)
	assert_eq(kit.heat, 5, "dodge and counter: one each")
	kit.on_action(mine)
	assert_eq(kit.heat, 5, "capped at five")
	var guarded := BattleAction.new(BattleAction.Kind.ATTACK, foe, darius)
	var g := _hit(guarded, darius)
	g.damage = 5
	g.guarded = true
	kit.on_action(guarded)
	assert_eq(kit.heat, 4, "guarded damage costs one")
	var tick := BattleAction.new(BattleAction.Kind.GUARD, darius, darius)
	tick.tick_damage = 9
	kit.on_action(tick)
	assert_eq(kit.heat, 4, "damage over time leaves it alone")
	var covered := BattleAction.new(BattleAction.Kind.ATTACK, foe, darius)
	var c := _hit(covered, battle.party[1])
	c.damage = 20
	c.intercepted_for = darius
	kit.on_action(covered)
	assert_eq(kit.heat, 4, "an interception protects the streak")
	var clean := BattleAction.new(BattleAction.Kind.ATTACK, foe, darius)
	_hit(clean, darius).damage = 5
	kit.on_action(clean)
	assert_eq(kit.heat, 0, "a clean hit resets it")


func test_heat_tiers_add_up() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var kit := darius.kit as DariusKit
	var base_speed: int = darius.get_speed()
	kit.heat = 1
	assert_eq(darius.get_speed(), base_speed + base_speed * 10 / 100, "1: +10% SPD")
	assert_eq(darius.get_points(&"crit"), 0)
	kit.heat = 2
	assert_eq(darius.get_points(&"crit"), 15, "2: +15 crit")
	assert_eq(kit.basic_attack_hits(), 1)
	kit.heat = 3
	assert_eq(kit.basic_attack_hits(), 2, "3: an extra basic hit")
	assert_eq(darius.get_points(&"evasion"), 0)
	kit.heat = 4
	assert_eq(darius.get_points(&"evasion"), 25, "4: evasion")
	assert_eq(darius.get_points(&"counter"), 25, "4: counters")
	assert_eq(kit.damage_percent(null, true), 0)
	assert_true(not kit.ultimate_ready())
	kit.heat = 5
	assert_eq(kit.damage_percent(null, true), 20, "5: damage")
	assert_true(kit.ultimate_ready(), "5: ultimate")
	assert_eq(darius.get_points(&"crit"), 15, "earlier tiers still count")


func test_first_come_first_served() -> void:
	var battle := _battle([_member(DARIUS), _member(SERGIO)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	assert_eq(battle.get_current_actor(), battle.party[0], "Darius opens")


func test_fresh_out_the_box() -> void:
	var darius_state: CharacterState = _member(DARIUS)
	var battle := _battle([darius_state] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var before: int = battle.party[0].get_speed()
	darius_state.equip(load("res://data/equipment/dev/premium_sneakers.tres"))
	assert_true(battle.party[0].get_speed() > before, "premium sneakers")


func test_double_or_nothing_pays() -> void:
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).double_chance = 100)]
			as Array[CharacterState], [_foe(900, 1, 30)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	battle.use_skill(_skill("darius", "double_or_nothing"))
	assert_eq(battle.get_current_actor(), darius, "bonus action right away")
	assert_true(darius.on_bonus_turn)
	darius.state.stamina = darius.state.get_max_stamina()
	var again: BattleAction = battle.use_skill(_skill("darius", "double_or_nothing"))
	assert_true(again.bonus)
	assert_true(again.notes[0].contains("can't grant another"), "no bonus from a bonus")
	assert_true(battle.get_current_actor() != darius or not darius.on_bonus_turn)


func test_double_or_nothing_costs_a_turn() -> void:
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).double_chance = 0)]
			as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var lost: Array[BattleAction] = []
	battle.action_resolved.connect(func(a: BattleAction) -> void:
		if a.kind == BattleAction.Kind.LOST_TURN:
			lost.append(a))
	assert_true(_turn_of(battle, darius))
	battle.use_skill(_skill("darius", "double_or_nothing"))
	for i: int in 10:
		if not lost.is_empty():
			break
		if battle.get_current_actor().is_party():
			battle.guard()
		else:
			battle.run_enemy_turn()
	assert_eq(lost.size(), 1, "his next turn is lost")
	assert_eq(lost[0].actor, darius)


func test_final_sale_and_run_it_back() -> void:
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).start_heat = 3)]
			as Array[CharacterState], [_foe(5000)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	var kit := darius.kit as DariusKit
	assert_true(_turn_of(battle, darius))
	darius.state.stamina = darius.state.get_max_stamina()
	assert_eq(battle.why_not(_skill("darius", "run_it_back")), "Nothing to run back yet.")
	battle.use_skill(_skill("darius", "check_your_pockets"), battle.enemies[0])
	assert_eq(kit.last_skill.id, &"darius_check_your_pockets")
	assert_true(_turn_of(battle, darius))
	darius.state.stamina = darius.state.get_max_stamina()
	var heat: int = kit.heat
	var sale: BattleAction = battle.use_skill(_skill("darius", "final_sale"), battle.enemies[0])
	assert_eq(sale.hits[0].parts.size(), heat + 1, "more Heat, more hits")
	assert_eq(kit.heat, 0, "cashed out")
	assert_eq(kit.last_skill.id, &"darius_check_your_pockets", "finishers aren't remembered")
	assert_true(_turn_of(battle, darius))
	darius.state.stamina = darius.state.get_max_stamina()
	var back: BattleAction = battle.use_skill(_skill("darius", "run_it_back"), battle.enemies[0])
	assert_eq(back.hits[0].parts.size(), 5, "Check Your Pockets again")
	assert_true(back.notes[0].contains("195%"), "at increased power")


func test_everything_must_go() -> void:
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).start_heat = 5), _member(SERGIO)]
			as Array[CharacterState], [_foe(9000), _foe(9000)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	var emg: BattleAction = battle.use_ultimate(battle.enemies[0])
	assert_eq(emg.cut_ins[0]["text"], "Hold this.", "the chain to Sergio")
	assert_eq(emg.cut_ins[emg.cut_ins.size() - 1]["text"], "Oh, you motherfucker.")
	var last: BattleAction.Hit = emg.hits[emg.hits.size() - 1]
	assert_true(last.critical, "the scuff is always a critical")
	assert_eq(last.target, battle.enemies[0])
	assert_true(emg.hits.any(func(h: BattleAction.Hit) -> bool: return h.target == battle.enemies[1]), "spare hits spread")
	assert_eq((darius.kit as DariusKit).heat, 0)


func test_everything_must_go_with_sergio_down() -> void:
	var sergio: CharacterState = _member(SERGIO)
	var battle := _battle([_member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).start_heat = 5), sergio]
			as Array[CharacterState], [_foe(9000)] as Array[CharacterState])
	sergio.take_damage(sergio.health)
	assert_true(_turn_of(battle, battle.party[0]))
	var emg: BattleAction = battle.use_ultimate(battle.enemies[0])
	assert_eq(emg.cut_ins.size(), 1, "no handoff, just the scuff")
	assert_true(emg.notes.has("Darius pockets the chain himself."))
	assert_true(emg.hits.all(func(h: BattleAction.Hit) -> bool: return h.target == battle.enemies[0]), "a lone enemy takes it all")


func test_limited_release_opening_turn() -> void:
	var release: AbilityData = _skill("darius", "limited_release")
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(9000)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	var first: int = battle.use_skill(release, battle.enemies[0]).hits[0].damage
	assert_true(_turn_of(battle, darius))
	darius.state.stamina = darius.state.get_max_stamina()
	var later: int = battle.use_skill(release, battle.enemies[0]).hits[0].damage
	assert_true(first > later * 2, "exceptional on his opening turn (%d vs %d)" % [first, later])


func test_steal_once_per_target() -> void:
	var foe: CharacterState = _foe(900)
	foe.data.steal_item = load("res://data/items/chips.tres")
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [foe] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	var lift: BattleAction = battle.use_skill(_skill("darius", "five_finger_discount"), battle.enemies[0])
	assert_eq(lift.hits[0].stolen.id, &"chips")
	assert_eq(inventory.get_count(foe.data.steal_item), 1)
	assert_true(_turn_of(battle, darius))
	assert_eq(battle.use_skill(_skill("darius", "five_finger_discount"), battle.enemies[0]).hits[0].stolen, null, "once")


func test_you_missed_dodges_and_counters() -> void:
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [_foe(900, 5, 14)] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	battle.use_skill(_skill("darius", "you_missed"))
	assert_true(_turn_of(battle, battle.enemies[0]))
	var swing: BattleAction = battle.run_enemy_turn()
	assert_true(swing.hits[0].auto_dodged)
	assert_true(swing.hits.size() == 2 and swing.hits[1].counter, "counters")
	assert_true(not darius.has_status(&"you_missed"), "used up")


func test_no_refunds_finishes_regulars_only() -> void:
	var weak: CharacterState = _foe(1000)
	weak.take_damage(750)
	var boss: CharacterState = _foe(1000)
	boss.data.is_boss = true
	boss.take_damage(750)
	var battle := _battle([_member(DARIUS)] as Array[CharacterState], [weak, boss] as Array[CharacterState])
	var darius: Combatant = battle.party[0]
	assert_true(_turn_of(battle, darius))
	assert_true(battle.use_skill(_skill("darius", "no_refunds"), battle.enemies[0]).hits[0].executed)
	assert_true(battle.enemies[0].is_out())
	assert_true(_turn_of(battle, darius))
	darius.state.stamina = darius.state.get_max_stamina()
	var on_boss: BattleAction = battle.use_skill(_skill("darius", "no_refunds"), battle.enemies[1])
	assert_true(not on_boss.hits[0].executed and not battle.enemies[1].is_out(), "heavy damage, no finish")


# ---- Tina -----------------------------------------------------------------

func test_emergency_response_leaves_one_hp() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(90)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(900, 99, 5)] as Array[CharacterState])
	var tina := battle.party[0].kit as TinaKit
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	var hit: BattleAction = battle.run_enemy_turn()
	assert_eq(sergio.health, 1, "left at 1 HP")
	assert_eq(hit.hits[0].saved_by, battle.party[0])
	assert_eq(tina.charges, 0, "costs three")
	assert_true(hit.notes.has("Emergency Response: Sergio holds on at 1 HP."))
	assert_eq(tina.golden, 1, "a successful intervention marks Golden Hour")


func test_emergency_response_off_or_tina_down() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(90)
	var tina_state: CharacterState = _member(TINA)
	var battle := _battle([tina_state, sergio] as Array[CharacterState], [_foe(900, 99, 5)] as Array[CharacterState])
	tina_state.take_damage(tina_state.health)
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	battle.run_enemy_turn()
	assert_true(battle.party[1].is_out(), "no interventions while she's down")


func test_stabilize_and_reserve() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(60)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(900, 60, 5)] as Array[CharacterState])
	var tina := battle.party[0].kit as TinaKit
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	var action: BattleAction = battle.run_enemy_turn()
	assert_true(_noted(action, "Stabilize"), "Stabilize answered")
	assert_eq(tina.charges, 2)
	assert_true(sergio.health * 100 / sergio.get_max_health() >= 25, "back above the line")
	# Counted for Tina, but still not one of the enemy action's own hits.
	assert_eq(action.other_healing.size(), 1, "the heal is reported")
	assert_eq(action.other_healing[0]["by"], battle.party[0])
	assert_eq(action.other_healing[0]["on"], battle.party[1])
	assert_eq(int(action.other_healing[0]["amount"]), sergio.health - (40 - action.hits[0].damage))
	assert_eq(action.amount, action.hits[0].damage, "the action's own total is only its damage")
	assert_true(action.hits.all(func(h: BattleAction.Hit) -> bool: return h.healed == 0))


func test_regeneration_reports_who_gave_it() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(50)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(900, 1, 5)] as Array[CharacterState])
	battle.party[1].add_status(_status("second_wind"), battle.party[0])
	assert_true(_turn_of(battle, battle.party[1]))
	var before: int = sergio.health
	var action: BattleAction = battle.guard()
	assert_true(sergio.health > before, "it healed")
	assert_eq(action.other_healing.size(), 1)
	assert_eq(action.other_healing[0]["by"], battle.party[0], "Tina's")
	assert_eq(int(action.other_healing[0]["amount"]), sergio.health - before)
	assert_eq(action.amount, 0, "Guard itself healed nothing")


func test_reserve_holds_charges_for_emergencies() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(60)
	var battle := _battle([_member(TINA, func(k: KitData) -> void: (k as TinaKitData).reserve = 3), sergio]
			as Array[CharacterState], [_foe(900, 30, 5)] as Array[CharacterState])
	var tina := battle.party[0].kit as TinaKit
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	battle.run_enemy_turn()
	assert_eq(tina.charges, 3, "minor orders won't dip into the reserve")


func test_clear_head_removes_a_stun_before_the_lost_action() -> void:
	var stun := AbilityData.new()
	stun.display_name = "Stun"
	stun.power_percent = 10
	stun.statuses = [_status("stunned")] as Array[StatusData]
	stun.status_chance = 100
	var sergio: CharacterState = _member(SERGIO)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState],
			[_foe(900, 1, 5, [stun] as Array[AbilityData], 1.0)] as Array[CharacterState])
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	var action: BattleAction = battle.run_enemy_turn()
	assert_true(_noted(action, "Clear Head"))
	assert_true(not battle.party[1].is_stunned())


func test_keep_moving_clears_a_slow() -> void:
	var slow := AbilityData.new()
	slow.display_name = "Slow"
	slow.power_percent = 0
	slow.statuses = [_status("slowed")] as Array[StatusData]
	var battle := _battle([_member(TINA), _member(SERGIO)] as Array[CharacterState],
			[_foe(900, 1, 5, [slow] as Array[AbilityData], 1.0)] as Array[CharacterState])
	battle.party[1].add_status(_status("taunting"), null)
	assert_true(_turn_of(battle, battle.enemies[0]))
	var action: BattleAction = battle.run_enemy_turn()
	assert_true(_noted(action, "Keep Moving"))
	assert_true(not battle.party[1].has_status(&"slowed"))


func test_charges_come_back_after_her_actions_not_reactions() -> void:
	var battle := _battle([_member(TINA, func(k: KitData) -> void: (k as TinaKitData).start_charges = 0), _member(SERGIO)]
			as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	var kit := tina.kit as TinaKit
	assert_true(_turn_of(battle, tina))
	battle.guard()
	assert_eq(kit.charges, 1, "+1 after a normal action")
	battle.party[1].add_status(_status("slowed"), null)
	assert_true(_turn_of(battle, tina))
	battle.use_skill(_skill("tina", "walk_it_off"), battle.party[1])
	assert_eq(kit.charges, 3, "+1 more for cleansing")
	assert_eq(kit.golden, 1, "cleansing marks Golden Hour")


func test_standing_orders_are_configurable() -> void:
	var battle := _battle([_member(TINA)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	var kit := tina.kit as TinaKit
	assert_true(_turn_of(battle, tina))
	var options: Array[KitOption] = battle.get_signature_options()
	assert_eq(options.size(), 6, "four orders, priority, reserve")
	assert_true(options.all(func(o: KitOption) -> bool: return o.free), "all free")
	assert_eq(battle.use_signature(0).kind, BattleAction.Kind.FREE)
	assert_true(not kit.enabled.has(&"emergency_response"), "switched off")
	battle.use_signature(4)
	assert_eq(kit.priority[0], &"clear_head", "rotated")
	battle.use_signature(5)
	assert_eq(kit.reserve, 1)
	assert_eq(battle.get_current_actor(), tina, "still her turn")


func test_long_shift_and_professional_courtesy() -> void:
	var battle := _battle([_member(TINA)] as Array[CharacterState], [_foe(900)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	var kit := tina.kit as TinaKit
	var aid: AbilityData = _skill("tina", "mass_casualty")
	assert_eq(tina.cost_of(aid), 30)
	kit.turns = 4
	assert_eq(tina.cost_of(aid), 22, "Long Shift")
	assert_eq(kit.item_bonus_percent(), 25, "Professional Courtesy")
	assert_true(kit.is_nonlethal(), "Do No Harm")


func test_golden_hour() -> void:
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	var battle := _battle([_member(TINA, func(k: KitData) -> void: (k as TinaKitData).start_golden = 5), sergio, alex]
			as Array[CharacterState], [_foe(900, 500, 5)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	sergio.take_damage(sergio.health)
	alex.take_damage(50)
	battle._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, tina, tina))
	assert_true(_turn_of(battle, tina))
	var gold: BattleAction = battle.use_ultimate()
	assert_eq(gold.cut_ins[0]["text"], "Everybody look at me. We're going home.")
	assert_true(gold.effects.has(&"drain_color"))
	assert_true(not battle.party[1].is_out() and sergio.health == sergio.get_max_health(), "revived to full")
	assert_eq(alex.health, alex.get_max_health(), "refilled")
	assert_eq((tina.kit as TinaKit).charges, 3)
	assert_eq(gold.amount - gold.hits.reduce(func(t: int, h: BattleAction.Hit) -> int: return t + h.healed, 0), 0, "zero damage")
	assert_true(tina.has_status(&"golden_hour"), "Tina keeps hers to her next turn")
	assert_true(battle.party[2].has_status(&"golden_hour"))
	var swing := BattleAction.new(BattleAction.Kind.ATTACK, battle.enemies[0], battle.party[2])
	var hit: BattleAction.Hit = battle.strike(swing, battle.enemies[0], battle.party[2], null)
	assert_true(hit.survived, "survives one fatal hit")
	assert_eq(alex.health, 1)
	assert_true(not battle.party[2].has_status(&"golden_hour"), "once")


# ---- shared hooks the kits use ----------------------------------------------

func test_mind_your_business_draws_two_enemy_actions() -> void:
	var battle := _battle([_member(SERGIO), _member(TINA)] as Array[CharacterState],
			[_foe(900, 1, 30)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	battle.use_skill(_skill("sergio", "mind_your_business"))
	var aimed: Array[Combatant] = []
	for i: int in 2:
		assert_true(_turn_of(battle, battle.enemies[0]))
		aimed.append(battle.run_enemy_turn().target)
	assert_eq(aimed, [sergio, sergio] as Array[Combatant])
	assert_true(not sergio.is_taunting(), "two enemy actions, then it's over")


func test_take_it_outside_isolates_a_regular() -> void:
	var battle := _battle([_member(SERGIO), _member(TINA)] as Array[CharacterState],
			[_foe(900), _foe(900)] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	battle.use_skill(_skill("sergio", "take_it_outside"), battle.enemies[0])
	assert_true(battle.enemies[0].is_dueling() and sergio.is_dueling())
	assert_true(_turn_of(battle, battle.party[1]))
	var targets: Array[Combatant] = battle.targets_for(battle.party[1], AbilityData.Target.ENEMY)
	assert_eq(targets, [battle.enemies[1]] as Array[Combatant], "others can't reach the duel")
	assert_eq(battle.targets_for(sergio, AbilityData.Target.ENEMY), [battle.enemies[0]] as Array[Combatant])


func test_take_it_outside_draws_a_boss() -> void:
	var boss: CharacterState = _foe(900)
	boss.data.is_boss = true
	var battle := _battle([_member(SERGIO), _member(TINA)] as Array[CharacterState], [boss] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	battle.use_skill(_skill("sergio", "take_it_outside"), battle.enemies[0])
	assert_true(not battle.enemies[0].is_dueling(), "no duel with a boss")
	assert_true(_turn_of(battle, battle.enemies[0]))
	assert_eq(battle.run_enemy_turn().target, sergio, "draws the next single hit")


func test_read_the_room_reveals_and_commits() -> void:
	var battle := _battle([_member(SERGIO), _member(TINA), _member(ALEX)] as Array[CharacterState],
			[_foe(900, 1, 5, [] as Array[AbilityData], 0.0, [&"kick"] as Array[StringName])] as Array[CharacterState])
	var sergio: Combatant = battle.party[0]
	assert_true(_turn_of(battle, sergio))
	battle.use_skill(_skill("sergio", "read_the_room"))
	var foe: Combatant = battle.enemies[0]
	assert_true(foe.revealed)
	var intent: String = battle.describe_intent(foe)
	assert_true(intent.begins_with("Attack on "), intent)
	var planned: Combatant = foe.plan["target"]
	assert_true(_turn_of(battle, foe))
	assert_eq(battle.run_enemy_turn().target, planned, "does what it showed")


func test_cease_and_desist_seals_and_previews_exceptions() -> void:
	var boss: CharacterState = _foe(900)
	boss.data.is_boss = true
	var jab := AbilityData.new()
	var battle := _battle([_member(ALEX)] as Array[CharacterState],
			[_foe(900, 1, 5, [jab] as Array[AbilityData], 1.0), boss] as Array[CharacterState])
	var alex: Combatant = battle.party[0]
	var cease: AbilityData = _skill("alex", "cease_and_desist")
	assert_true(_turn_of(battle, alex))
	alex.state.restore_stamina(99)
	assert_eq(battle.get_exceptions(cease), [battle.enemies[1]] as Array[Combatant], "the boss is exempt")
	battle.use_skill(cease)
	assert_true(battle.enemies[0].is_sealed() and not battle.enemies[1].is_sealed())
	assert_true(_turn_of(battle, battle.enemies[0]))
	assert_eq(battle.run_enemy_turn().kind, BattleAction.Kind.ATTACK, "sealed: no skills")


func test_knock_it_off_counters_with_a_stun_chance() -> void:
	var battle := _battle([_member(TINA)] as Array[CharacterState], [_foe(900, 1, 12)] as Array[CharacterState])
	var tina: Combatant = battle.party[0]
	assert_true(_turn_of(battle, tina))
	battle.use_skill(_skill("tina", "knock_it_off"))
	assert_true(_turn_of(battle, battle.enemies[0]))
	var swing: BattleAction = battle.run_enemy_turn()
	assert_true(swing.hits.any(func(h: BattleAction.Hit) -> bool: return h.counter and h.by == tina), "counters")


# ---- reaching everything ----------------------------------------------------

func test_every_documented_ability_is_in_the_kits() -> void:
	var expected: Dictionary[String, int] = {SERGIO: 10, ALEX: 10, DARIUS: 12, TINA: 12}
	for path: String in expected:
		var data: CharacterData = load(path)
		assert_eq(data.skills.size(), expected[path], "%s skills" % data.display_name)
		assert_true(data.kit != null, "%s has a kit" % data.display_name)
		assert_true(data.kit.ultimate_name != "", "%s has an ultimate" % data.display_name)
	var alex: AlexKitData = (load(ALEX) as CharacterData).kit as AlexKitData
	assert_eq(alex.contacts.size(), 10, "ten contacts")
	assert_eq(alex.get_equipped().size(), 6, "six equipped")
	assert_true(alex.get_equipped().any(func(c: ContactData) -> bool: return c.influence_cost <= alex.start_influence),
			"an early call at the starting Influence")
	for contact: ContactData in alex.contacts:
		assert_true(contact.influence_cost >= 1 and contact.influence_cost <= 3, "%s cost" % contact.id)
		assert_true(contact.cooldown >= 2 and contact.cooldown <= 4, "%s cooldown" % contact.id)
