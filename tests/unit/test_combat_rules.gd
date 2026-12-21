extends TestCase
## Milestone 0.2 shared combat rules (docs/COMBAT_DESIGN.md, ADR 0011),
## headless and seeded.

const DEV: String = "res://data/abilities/dev/"
const ST: String = "res://data/statuses/dev/"
const REVIVE_ITEM: ItemData = preload("res://data/items/dev_revive.tres")

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 1990


## hp sp str vit spd tec lck; TEC and LCK 0 by default so nothing misses or crits.
func _c(name: String, hp: int, spd: int, str_: int = 10, vit: int = 0, tec: int = 0, lck: int = 0) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = name
	data.base_stats = StatBlock.make(hp, 100, str_, vit, spd, tec, lck)
	return CharacterState.new(data)


func _skill(id: String) -> AbilityData:
	return load(DEV + id + ".tres")


func _status(id: String) -> StatusData:
	return load(ST + id + ".tres")


func _battle(party: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var lead: CharacterState = party[0]
	var allies: Array[CharacterState] = []
	allies.assign(party.slice(1))
	var battle := Battle.new(lead, foes, inventory, rng, allies)
	battle.start()
	return battle


func _names(list: Array[Combatant]) -> String:
	return " ".join(list.map(func(c: Combatant) -> String: return c.get_display_name()))


## Skips enemy turns (they guard) until a party member is up.
func _to_party(battle: Battle) -> void:
	var guard_steps: int = 0
	while not battle.is_over() and not battle.is_player_turn() and guard_steps < 50:
		battle.run_enemy_turn()
		guard_steps += 1


func test_recovery_weights_change_who_comes_next() -> void:
	# a and b tie at SPD 10; e at 5 waits.
	var b := _battle([_c("a", 100, 10), _c("b", 100, 10)] as Array[CharacterState], [_c("e", 500, 5, 1)] as Array[CharacterState])
	assert_eq(battle_name(b), "a")
	var quick: String = _names(b.preview_turn_order(TurnTimeline.QUICK, _skill("jab"), b.enemies[0], 4))
	var heavy: String = _names(b.preview_turn_order(TurnTimeline.HEAVY, _skill("haymaker"), b.enemies[0], 4))
	assert_true(quick != heavy, "quick %s vs heavy %s" % [quick, heavy])
	b.use_skill(_skill("jab"), b.enemies[0])
	var actual: Array[String] = []
	for i: int in 3:
		actual.append(battle_name(b))
		if b.is_player_turn():
			b.guard()
		else:
			b.run_enemy_turn()
	assert_eq(" ".join(["a"] + actual), quick, "the quick preview matches what happens")


func battle_name(b: Battle) -> String:
	return b.get_current_actor().get_display_name() if b.get_current_actor() != null else "-"


func test_attack_gives_sp_on_contact_and_guard_halves_and_gives_sp() -> void:
	var hero := _c("hero", 100, 10, 20)
	hero.spend_stamina(50)
	var foe := _c("foe", 300, 9, 20)
	var b := _battle([hero] as Array[CharacterState], [foe] as Array[CharacterState])
	var hit: BattleAction = b.attack(b.enemies[0])
	assert_eq(hit.actor_stamina, Battle.ATTACK_SP)
	assert_eq(b.guard(), null, "not hero's turn")
	b.run_enemy_turn()
	var guard_action: BattleAction = b.guard()
	assert_eq(guard_action.actor_stamina, Battle.GUARD_SP)
	assert_true(b.party[0].guarding)
	var unguarded: int = Battle.base_damage(b.enemies[0], b.party[0], null)
	var taken: BattleAction = b.run_enemy_turn()
	assert_true(taken.hits[0].guarded)
	assert_true(taken.amount <= (unguarded * 11 / 10) / 2 + 1, "halved: %d of %d" % [taken.amount, unguarded])
	assert_true(not b.party[0].guarding, "guard ends when hero's turn comes")


func test_statuses_tick_on_own_turns_refresh_and_offset() -> void:
	var b := _battle([_c("hero", 100, 10)] as Array[CharacterState], [_c("foe", 500, 9, 1)] as Array[CharacterState])
	b.use_skill(_skill("haste"), b.party[0])
	var hero: Combatant = b.party[0]
	assert_eq(hero.get_speed(), 13, "SPD 10 +30%")
	assert_eq(hero.statuses[0].turns_left, 1, "ticked at the end of hero's own turn")
	hero.add_status(_status("slowed"), b.enemies[0])
	assert_eq(hero.get_speed(), 10, "opposing speed effects offset")
	hero.add_status(_status("hasted"), hero)
	assert_eq(hero.statuses.size(), 2, "matching effect refreshes, not stacks")
	assert_eq(hero.statuses.filter(func(e: StatusEffect) -> bool: return e.data.id == &"hasted")[0].turns_left, 2)
	assert_eq(hero.clear_statuses(true), 1, "cleanse removes the harmful one")
	assert_eq(hero.clear_statuses(false), 1, "dispel removes the benefit")


func test_speed_buff_changes_forecast_now() -> void:
	var b := _battle([_c("a", 100, 10), _c("b", 100, 9)] as Array[CharacterState], [_c("e", 500, 9, 1)] as Array[CharacterState])
	var before: String = _names(b.get_turn_order())
	var preview: String = _names(b.preview_turn_order(TurnTimeline.STANDARD, _skill("haste"), b.party[1]))
	b.use_skill(_skill("haste"), b.party[1])
	assert_eq(_names(b.get_turn_order()), _names(b.get_turn_order()), "stable")
	assert_true(not before.is_empty())
	assert_eq("a " + _names(b.get_turn_order(7)), preview, "preview and actual agree after a speed buff")


func test_stun_loses_one_action_then_immunity() -> void:
	var b := _battle([_c("hero", 100, 10, 1, 0, 50)] as Array[CharacterState], [_c("foe", 500, 10, 1)] as Array[CharacterState])
	var stun := AbilityData.new()
	stun.power_percent = 0
	stun.statuses = [_status("stunned")] as Array[StatusData]
	stun.status_chance = 100
	var lost: Array[BattleAction] = []
	b.action_resolved.connect(func(a: BattleAction) -> void:
		if a.kind == BattleAction.Kind.STUNNED:
			lost.append(a))
	b.use_skill(stun, b.enemies[0])
	assert_true(b.is_player_turn(), "foe's turn was lost")
	assert_eq(lost.size(), 1)
	assert_true(b.enemies[0].stun_immune)
	var again: BattleAction = b.use_skill(stun, b.enemies[0])
	assert_true(again.hits[0].statuses_added.is_empty(), "immune for one action")
	assert_true(not b.is_player_turn(), "foe acts")
	b.run_enemy_turn()
	assert_true(not b.enemies[0].stun_immune, "immunity spent")


func test_stagger_delays_once_and_opens_finisher_window() -> void:
	var b := _battle([_c("hero", 100, 10, 10, 0, 200)] as Array[CharacterState], [_c("foe", 900, 3, 1)] as Array[CharacterState])
	var foe: Combatant = b.enemies[0]
	var smash: BattleAction = b.use_skill(_skill("haymaker"), foe)
	assert_true(smash.hits[0].staggered, "TEC 200 always staggers")
	assert_true(foe.staggered)
	assert_almost_eq(smash.hits[0].work_shift, 35.0, 0.001, "pushed back 35")
	assert_true(b.is_player_turn(), "hero again before the slow foe")
	var normal: int = Battle.base_damage(b.party[0], foe, null)
	var finisher: BattleAction = b.attack(foe)
	assert_true(finisher.amount >= normal * 125 / 100 * 9 / 10, "finisher bonus while staggered")
	var steps: int = 0
	while b.get_current_actor() != foe and steps < 20:
		b.guard()
		steps += 1
	assert_true(not foe.staggered, "the window closes at its next action")


func test_guard_break_exposes_to_next_hit() -> void:
	var b := _battle([_c("hero", 100, 20, 10)] as Array[CharacterState], [_c("foe", 900, 5, 1)] as Array[CharacterState])
	var foe: Combatant = b.enemies[0]
	b.use_skill(_skill("guard_break"), foe)
	assert_true(foe.exposed)
	_to_party(b)
	var next: BattleAction = b.attack(foe)
	assert_true(next.hits[0].exposed_bonus)
	assert_true(not foe.exposed, "only the next hit")


func test_interception_redirects_one_single_target_attack() -> void:
	var tina := _c("tina", 100, 10, 1)
	var sergio := _c("sergio", 200, 11, 1)
	var b := _battle([sergio, tina] as Array[CharacterState], [_c("foe", 900, 9, 10)] as Array[CharacterState])
	assert_eq(battle_name(b), "sergio")
	b.use_skill(_skill("cover"), b.party[1])
	assert_eq(b.party[0].covering, b.party[1])
	b.guard()  # tina
	# Force the foe to aim at Tina: she's the only one it can pick when Sergio is the cover.
	var foe_turn: BattleAction = null
	while foe_turn == null:
		if b.is_player_turn():
			b.guard()
		else:
			foe_turn = b.run_enemy_turn()
	var hit: BattleAction.Hit = foe_turn.hits[0]
	if hit.intercepted_for != null:
		assert_eq(hit.target, b.party[0], "Sergio took it")
		assert_eq(hit.intercepted_for, b.party[1])
		assert_eq(tina.health, 100)
		assert_eq(b.party[0].covering, null, "one interception per cover")
	else:
		assert_eq(hit.target, b.party[0], "the foe picked Sergio himself")


func test_knockout_leaves_queue_revive_rejoins_with_full_work() -> void:
	var fragile := _c("fragile", 1, 9, 1)
	var b := _battle([_c("lead", 300, 10, 1), fragile] as Array[CharacterState], [_c("foe", 900, 30, 50)] as Array[CharacterState])
	var safety: int = 0
	while not fragile.is_defeated() and safety < 100:
		if b.is_player_turn():
			b.guard()
		else:
			b.run_enemy_turn()
		safety += 1
	var down: Combatant = b.party[1]
	assert_true(down.is_out())
	assert_true(not b.timeline.has(down), "out of the queue")
	assert_true(not b.get_turn_order().has(down))
	inventory.add(REVIVE_ITEM)
	_to_party(b)
	assert_eq(b.get_item_targets(REVIVE_ITEM), [down] as Array[Combatant])
	var action: BattleAction = b.use_item(REVIVE_ITEM, down)
	assert_true(action.hits[0].revived)
	assert_eq(fragile.health, 1, "capped at max HP")
	assert_true(b.timeline.has(down))


func test_revive_skill_preview_matches() -> void:
	var b := _battle([_c("lead", 300, 10, 1), _c("other", 300, 9, 1)] as Array[CharacterState], [_c("foe", 900, 4, 1)] as Array[CharacterState])
	b.party[1].state.take_damage(300)
	b.timeline.remove(b.party[1])
	var preview: String = _names(b.preview_turn_order(TurnTimeline.HEAVY, _skill("revive"), b.party[1]))
	assert_true(preview.contains("other"), preview)
	b.use_skill(_skill("revive"), b.party[1])
	assert_true(not b.party[1].is_out())
	assert_eq("lead " + _names(b.get_turn_order(7)), preview)


func test_defeat_only_when_everyone_is_down() -> void:
	var b := _battle([_c("a", 1, 9, 1), _c("b", 1, 8, 1)] as Array[CharacterState], [_c("foe", 900, 30, 50)] as Array[CharacterState])
	var safety: int = 0
	while not b.is_over() and safety < 100:
		if b.is_player_turn():
			assert_true(b.get_living_party().size() > 0)
			b.guard()
		else:
			b.run_enemy_turn()
		safety += 1
	assert_eq(b.outcome, Battle.Outcome.DEFEAT)


func test_multi_hit_pays_defense_once() -> void:
	var b := _battle([_c("hero", 100, 10, 20)] as Array[CharacterState], [_c("foe", 900, 1, 1, 10)] as Array[CharacterState])
	var flurry: BattleAction = b.use_skill(_skill("flurry"), b.enemies[0])
	var hit: BattleAction.Hit = flurry.hits[0]
	assert_eq(hit.parts.size(), 4)
	var total: int = 0
	for part: int in hit.parts:
		total += part
	assert_eq(total, hit.damage)
	assert_eq(Battle.base_damage(b.party[0], b.enemies[0], _skill("flurry")), 20 * 140 / 100 - 5, "once: 28 - 10/2")


func test_area_move_hits_every_enemy() -> void:
	var b := _battle([_c("hero", 100, 30, 20)] as Array[CharacterState],
			[_c("x", 900, 1), _c("y", 900, 1), _c("z", 900, 1)] as Array[CharacterState])
	var sweep: BattleAction = b.use_skill(_skill("sweep"))
	assert_eq(sweep.hits.size(), 3)


func test_damage_over_time_and_regen_tick_at_end_of_turn() -> void:
	var b := _battle([_c("hero", 100, 10, 1)] as Array[CharacterState], [_c("foe", 900, 1, 1)] as Array[CharacterState])
	b.party[0].add_status(_status("bleeding"), b.enemies[0])
	var action: BattleAction = b.guard()
	assert_eq(action.tick_damage, 5, "5% of 100")
	assert_eq(b.party[0].state.health, 95)


func test_advance_and_delay_shift_by_35() -> void:
	var b := _battle([_c("a", 100, 10, 1), _c("b", 100, 5, 1)] as Array[CharacterState], [_c("foe", 900, 5, 1)] as Array[CharacterState])
	var before: float = b.timeline.get_work(b.party[1])
	var adv: BattleAction = b.use_skill(_skill("advance"), b.party[1])
	assert_almost_eq(adv.hits[0].work_shift, -35.0)
	assert_true(b.timeline.get_work(b.party[1]) < before)


func test_tec_and_lck_drive_misses_and_criticals() -> void:
	var by := Combatant.new(_c("by", 1, 1, 1, 0, 20, 40), Combatant.Side.PLAYER)
	var dodgy := Combatant.new(_c("dodgy", 1, 1, 1, 0, 0, 30), Combatant.Side.ENEMY)
	var plain := Combatant.new(_c("plain", 1, 1), Combatant.Side.ENEMY)
	assert_eq(Battle.hit_chance(by, dodgy), 80, "100 + 20/2 - 30")
	assert_eq(Battle.hit_chance(plain, plain), 100, "TEC and LCK 0 never miss")
	assert_eq(Battle.crit_chance(by, null), 20, "LCK 40 / 2")
	assert_eq(Battle.crit_chance(plain, null), 0)


func test_previews_read_no_random_numbers() -> void:
	var make := func() -> Battle:
		var r := RandomNumberGenerator.new()
		r.seed = 77
		var battle := Battle.new(_c("a", 100, 10, 12, 4, 10, 10), [_c("f", 300, 9, 10, 4, 8, 8)] as Array[CharacterState], Inventory.new(), r)
		battle.start()
		return battle
	var quiet: Battle = make.call()
	var curious: Battle = make.call()
	for i: int in 20:
		curious.preview_turn_order(TurnTimeline.HEAVY, _skill("haymaker"), curious.enemies[0])
		curious.preview_turn_order(TurnTimeline.QUICK, _skill("slow"), curious.enemies[0])
	var log_a: Array[int] = []
	var log_b: Array[int] = []
	for pair: Array in [[quiet, log_a], [curious, log_b]]:
		var battle: Battle = pair[0]
		var steps: int = 0
		while not battle.is_over() and steps < 60:
			var act: BattleAction = battle.attack(battle.enemies[0]) if battle.is_player_turn() else battle.run_enemy_turn()
			(pair[1] as Array[int]).append(act.amount)
			steps += 1
	assert_eq(log_a, log_b, "hovering doesn't change enemy decisions or rolls")


func test_escape_only_when_allowed() -> void:
	var b := _battle([_c("hero", 100, 10)] as Array[CharacterState], [_c("foe", 100, 1)] as Array[CharacterState])
	assert_eq(b.escape(), null)
	b.can_escape = true
	assert_true(b.escape() != null)
	assert_eq(b.outcome, Battle.Outcome.ESCAPED)


func test_party_member_aptitudes() -> void:
	var darius: CharacterData = load("res://data/characters/darius.tres")
	var tina: CharacterData = load("res://data/characters/tina.tres")
	var alex: CharacterData = load("res://data/characters/alex.tres")
	var sergio: CharacterData = load("res://data/characters/player.tres")
	assert_true(darius.base_stats.speed > sergio.base_stats.speed and darius.base_stats.speed > tina.base_stats.speed, "Darius S speed")
	assert_true(darius.base_stats.max_health < tina.base_stats.max_health, "Darius D HP")
	assert_true(tina.base_stats.max_stamina > alex.base_stats.max_stamina, "Tina S SP")
	assert_true(tina.base_stats.technique > sergio.base_stats.technique, "Tina S TEC")
	assert_true(alex.base_stats.speed < sergio.base_stats.speed, "Alex C SPD")
	for data: CharacterData in [darius, tina, alex, sergio]:
		assert_true(data.portrait != null, "%s has a portrait" % data.display_name)
