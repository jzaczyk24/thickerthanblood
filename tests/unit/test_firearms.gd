extends TestCase
## Firearm escalation and Tina's Taser (docs/COMBAT_DESIGN.md, "Firearms and
## escalation"; ADR 0015). Deterministic: the morale coin is fixed through
## [member Firearms.forced_morale], enemies draw on fixed triggers.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"
const DARIUS: String = "res://data/characters/darius.tres"
const TINA: String = "res://data/characters/tina.tres"
const ROUNDS: String = "res://data/items/handgun_rounds.tres"
const CARTRIDGES: String = "res://data/items/taser_cartridge.tres"

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _member(path: String, holster: String = "", rounds: int = 6) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	if data.kit != null:
		data.kit = data.kit.duplicate() as KitData
	var state := CharacterState.new(data)
	if holster != "":
		state.equip(EquipmentCatalog.find(StringName(holster)))
	state.loaded_rounds = rounds
	state.taser_cartridges = 2
	return state


## An enemy: TEC 40 so it never misses, LCK 0 so it never dodges.
func _foe(hp: int = 500, gun: bool = false, trigger: StringName = &"never", spd: int = 5,
		behavior: StringName = &"hesitate") -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, 1, 0, spd, 40, 0)
	data.carries_handgun = gun
	data.draw_trigger = trigger
	data.panic_behavior = behavior
	return CharacterState.new(data)


func _battle(members: Array[CharacterState], foes: Array[CharacterState],
		morale: Firearms.Morale = Firearms.Morale.NONE) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], foes, inventory, rng, allies)
	battle.start()
	battle.firearms.forced_morale = morale
	return battle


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


func _enemy_turn_of(battle: Battle, who: Combatant) -> bool:
	return battle.get_current_actor() == who or _turn_of(battle, who)


# ---- data ------------------------------------------------------------------------

func test_every_handgun_reads_the_same_rules() -> void:
	var guns: Array[EquipmentData] = EquipmentCatalog.get_all().filter(
			func(e: EquipmentData) -> bool: return e.family == EquipmentData.Family.HANDGUN)
	assert_eq(guns.size(), 7)
	for gun: EquipmentData in guns:
		assert_eq(gun.kind, EquipmentData.Kind.HOLSTER, "%s goes in the holster" % gun.display_name)
		assert_true(gun.passives.is_empty() and gun.modifiers.attack == 0, "no unique combat effects")
	var gentleman: EquipmentData = EquipmentCatalog.find(&"the_gentlemans_45")
	assert_eq(gentleman.description,
			"Ivory grips. Blued steel. His initials engraved beneath the slide. You’ve seen it exactly twice in your life.")
	assert_true(gentleman.unique and not gentleman.sellable)
	assert_true(GameState.party.acquire(gentleman))
	assert_true(GameState.is_flag_set(&"completion_the_gentlemans_45"), "completion credit without equipping it")
	assert_true(not GameState.party.acquire(gentleman), "one copy")


func test_holster_restrictions() -> void:
	var tina := CharacterState.new(load(TINA))
	assert_true(tina.why_cannot_wear(EquipmentCatalog.find(&"service_nine")) != "", "Tina refuses firearms")
	assert_eq(tina.why_cannot_wear(EquipmentCatalog.find(&"taser")), "")
	var sergio: CharacterState = GameState.player
	assert_true(sergio.why_cannot_wear(EquipmentCatalog.find(&"taser")) != "", "Sergio learns it first")
	GameState.set_flag(GameStateNode.TASER_FLAG)
	assert_eq(sergio.why_cannot_wear(EquipmentCatalog.find(&"taser")), "", "basic use through Tina's arc")


# ---- escalation ----------------------------------------------------------------

func test_firearm_free_victory_stays_unarmed() -> void:
	var sergio := _member(SERGIO, "service_nine", 6)
	var battle := _battle([sergio] as Array[CharacterState], [_foe(5)] as Array[CharacterState])
	while not battle.is_over():
		if battle.is_player_turn():
			battle.attack(battle.get_living_enemies()[0])
		else:
			battle.run_enemy_turn()
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)
	assert_eq(battle.firearms.state, Firearms.State.UNARMED)
	assert_eq(battle.firearms.morale, Firearms.Morale.NONE, "no coin flipped")
	assert_eq(sergio.loaded_rounds, 6, "no rounds spent")


func test_party_draws_first_panic() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var battle := _battle([sergio] as Array[CharacterState], [_foe(), _foe()] as Array[CharacterState], Firearms.Morale.PANIC)
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	var draw_option: KitOption = battle.get_holster_options()[0]
	assert_eq(draw_option.ability.effect, &"draw")
	assert_true(draw_option.detail.contains("coin"), "warns about the coin before the first draw")
	var action: BattleAction = battle.use_holster(&"draw")
	assert_eq(action.kind, BattleAction.Kind.FIREARM)
	assert_eq(battle.firearms.state, Firearms.State.THREATENED)
	assert_eq(battle.firearms.morale, Firearms.Morale.PANIC)
	assert_true(battle.firearms.party_drew_first)
	for foe: Combatant in battle.enemies:
		assert_true(Firearms.has_tag(foe, &"panic"), "enemy morale plummets")
	assert_true(not Firearms.has_tag(me, &"panic"), "only the other side")


func test_party_draws_first_resolve() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var battle := _battle([sergio] as Array[CharacterState], [_foe()] as Array[CharacterState], Firearms.Morale.RESOLVE)
	var foe: Combatant = battle.enemies[0]
	foe.add_status(load("res://data/statuses/weapons/heavily_intimidated.tres"), null)
	assert_true(_turn_of(battle, battle.party[0]))
	battle.use_holster(&"draw")
	assert_eq(battle.firearms.morale, Firearms.Morale.RESOLVE)
	assert_true(not Firearms.has_tag(foe, &"intimidation"), "enemy morale back to maximum")
	assert_true(Firearms.has_tag(foe, &"intimidation_resistant"))


func test_enemy_initiated_escalation_and_fair_response() -> void:
	var sergio := _member(SERGIO)
	var battle := _battle([sergio] as Array[CharacterState],
			[_foe(500, true, &"always", 50)] as Array[CharacterState], Firearms.Morale.PANIC)
	var foe: Combatant = battle.enemies[0]
	assert_true(_enemy_turn_of(battle, foe))
	var action: BattleAction = battle.run_enemy_turn()
	assert_eq(action.firearm, &"draw", "the enemy draws first")
	assert_eq(battle.firearms.state, Firearms.State.THREATENED)
	assert_true(not battle.firearms.party_drew_first)
	assert_true(Firearms.has_tag(battle.party[0], &"panic"), "party Panic: accuracy down, slower")
	# Fast enemy: it may act again before Sergio, but can't fire yet.
	var shots: int = 0
	var decided: bool = false
	for i: int in 12:
		if battle.is_over():
			break
		if battle.is_player_turn():
			decided = true
			battle.guard()
		else:
			var move: BattleAction = battle.run_enemy_turn()
			if move.firearm == &"fire":
				assert_true(decided, "the party got a decision first")
				shots += 1
	assert_true(shots > 0, "then it fires")


func test_morale_rolls_once_no_reroll_after_holster_or_disarm() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var battle := _battle([sergio] as Array[CharacterState], [_foe(500, true, &"never")] as Array[CharacterState],
			Firearms.Morale.RESOLVE)
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw")
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"holster")
	battle.firearms.forced_morale = Firearms.Morale.PANIC
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw")
	assert_eq(battle.firearms.morale, Firearms.Morale.RESOLVE, "no reroll by holstering")
	me.add_status(load("res://data/statuses/weapons/disarmed.tres"), null)
	assert_true(me.gun_lost and me.in_hand == &"", "a disarm takes it for good")
	assert_eq(battle.firearms.state, Firearms.State.THREATENED, "the state stays")
	assert_true(_turn_of(battle, me))
	assert_eq(battle.use_holster(&"draw"), null, "never returned")


func test_first_shot_free_draws_both_sides_even_on_a_miss() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var alex := _member(ALEX, "metropolitan")
	var slippery := _foe(500, true, &"never")
	slippery.data.base_stats.luck = 0
	var battle := _battle([sergio, alex] as Array[CharacterState],
			[slippery, _foe(500, true, &"never"), _foe(500)] as Array[CharacterState], Firearms.Morale.PANIC)
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw")
	assert_true(_turn_of(battle, me))
	var order_before: Array[Combatant] = battle.get_turn_order()
	var warning: String = battle.firearms.fire_warning(me, battle.enemies[0])
	assert_true(warning.contains("free"), "the player knows what firing permits")
	assert_true(warning.contains(battle.party[1].get_display_name()), "known carriers are named")
	battle.firearms.rules = battle.firearms.rules.duplicate() as FirearmRules
	battle.firearms.rules.accuracy_points = -200
	var action: BattleAction = battle.use_holster(&"fire", battle.enemies[0])
	assert_true(action.hits[0].missed, "a miss")
	assert_eq(battle.firearms.state, Firearms.State.SHOTS_FIRED, "still Shots Fired")
	assert_eq(action.free_draws.size(), 3, "Alex and both armed enemies, at once")
	assert_true(not action.free_draws.has(battle.enemies[2]), "the unarmed one doesn't")
	assert_eq(sergio.loaded_rounds, 5)
	assert_eq(alex.loaded_rounds, 6, "a free draw gives no ammunition or shot")
	var others := func(order: Array[Combatant]) -> Array[Combatant]:
		return order.filter(func(c: Combatant) -> bool: return c != me).slice(0, 3)
	assert_eq(others.call(battle.get_turn_order()), others.call(order_before.slice(1)), "queue positions kept")
	# Simultaneous enemy draws share one response window.
	for foe: Combatant in [battle.enemies[0], battle.enemies[1]]:
		assert_true(battle.firearms.why_cannot_fire(foe) != "", "no fire before a party decision")


func test_a_clean_hit_takes_an_ordinary_opponent_out() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var battle := _battle([sergio] as Array[CharacterState], [_foe(500), _foe(500)] as Array[CharacterState],
			Firearms.Morale.RESOLVE)
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw")
	assert_true(_turn_of(battle, me))
	battle.firearms.rules = battle.firearms.rules.duplicate() as FirearmRules
	battle.firearms.rules.accuracy_points = 200
	battle.use_holster(&"fire", battle.enemies[0])
	assert_true(battle.enemies[0].is_out(), "an ordinary opponent goes down")


func test_reload_is_a_full_turn_from_persistent_ammunition() -> void:
	var sergio := _member(SERGIO, "service_nine", 0)
	inventory.add(load(ROUNDS), 4)
	var battle := _battle([sergio] as Array[CharacterState], [_foe()] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	var action: BattleAction = battle.use_holster(&"reload")
	assert_eq(action.firearm, &"reload", "a full turn")
	assert_eq(sergio.loaded_rounds, 4, "what the bag had")
	assert_eq(inventory.get_count(load(ROUNDS)), 0)
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw")
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"fire", battle.enemies[0])
	assert_eq(sergio.loaded_rounds, 3, "spent rounds stay spent after the fight")


func test_drop_it_disarms_a_readied_shooter() -> void:
	var tina := _member(TINA, "taser")
	var battle := _battle([tina] as Array[CharacterState], [_foe(500, true, &"always", 1)] as Array[CharacterState],
			Firearms.Morale.RESOLVE)
	var me: Combatant = battle.party[0]
	var foe: Combatant = battle.enemies[0]
	assert_true(_enemy_turn_of(battle, foe))
	battle.run_enemy_turn()
	assert_eq(foe.in_hand, &"handgun")
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw_taser")
	assert_eq(battle.firearms.state, Firearms.State.THREATENED, "the Taser doesn't change escalation")
	assert_true(_turn_of(battle, me))
	battle.firearms.rules = battle.firearms.rules.duplicate() as FirearmRules
	battle.firearms.rules.accuracy_points = 200
	battle.use_holster(&"drop_it", foe)
	assert_true(foe.gun_lost and foe.in_hand == &"", "the shooter drops it before firing")
	assert_eq(battle.firearms.state, Firearms.State.THREATENED, "still Threatened: no shot")
	assert_eq(tina.taser_cartridges, 1, "a ranged discharge spends a cartridge")


func test_taser_moves_and_restrictions() -> void:
	GameState.set_flag(GameStateNode.TASER_FLAG)
	var sergio: CharacterState = GameState.player
	sergio.equip(EquipmentCatalog.find(&"taser"))
	sergio.taser_cartridges = 2
	var tina := _member(TINA, "taser")
	var battle := _battle([sergio, tina] as Array[CharacterState], [_foe(500, true, &"never", 1), _foe(500)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var her: Combatant = battle.party[1]
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw_taser")
	assert_eq(battle.firearms.state, Firearms.State.UNARMED, "drawing a Taser never escalates")
	assert_eq(battle.firearms.morale, Firearms.Morale.NONE, "nor spends the coin")
	assert_true(_turn_of(battle, me))
	assert_true(battle.firearms.why_not_taser(me, &"contact_stun") != "", "advanced moves are Tina's")
	battle.firearms.rules = battle.firearms.rules.duplicate() as FirearmRules
	battle.firearms.rules.accuracy_points = 200
	battle.use_holster(&"ride_the_lightning", battle.enemies[0])
	assert_eq(battle.enemies[0].incapacitated_turns, 3, "three target turns")
	assert_true(_turn_of(battle, her))
	battle.use_holster(&"draw_taser")
	assert_true(_turn_of(battle, her))
	var cartridges: int = tina.taser_cartridges
	battle.use_holster(&"stay_down", battle.enemies[0])
	assert_true(battle.enemies[0].incapacitated_turns >= 3, "extended by one target turn")
	assert_true(_turn_of(battle, her))
	battle.use_holster(&"contact_stun", battle.enemies[1])
	assert_true(battle.enemies[1].is_stunned(), "close-range stun")
	assert_eq(tina.taser_cartridges, cartridges, "no cartridge spent")
	assert_eq(battle.firearms.state, Firearms.State.UNARMED)


func test_taser_against_a_boss_interrupts_and_delays() -> void:
	var tina := _member(TINA, "taser")
	var boss := _foe(5000)
	boss.data.is_boss = true
	var battle := _battle([tina] as Array[CharacterState], [boss] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	battle.use_holster(&"draw_taser")
	assert_true(_turn_of(battle, me))
	battle.firearms.rules = battle.firearms.rules.duplicate() as FirearmRules
	battle.firearms.rules.accuracy_points = 200
	var action: BattleAction = battle.use_holster(&"ride_the_lightning", battle.enemies[0])
	assert_eq(battle.enemies[0].incapacitated_turns, 0, "no long incapacitation for bosses")
	assert_true(action.hits[0].work_shift > 0.0, "a turn delay instead")


func test_panic_can_make_enemies_flee() -> void:
	var sergio := _member(SERGIO, "service_nine")
	var battle := _battle([sergio] as Array[CharacterState],
			[_foe(500, false, &"never", 5, &"flee")] as Array[CharacterState], Firearms.Morale.PANIC)
	assert_true(_turn_of(battle, battle.party[0]))
	battle.use_holster(&"draw")
	assert_true(_enemy_turn_of(battle, battle.enemies[0]) or battle.is_over())
	if not battle.is_over():
		battle.run_enemy_turn()
	assert_true(battle.enemies[0].departed, "they run")
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "everyone gone settles the fight")
