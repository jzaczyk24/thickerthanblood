extends TestCase
## Melee weapons (docs/COMBAT_DESIGN.md, "Melee weapons"; ADR 0014): the
## seven families, ordinary finds, neighborhood grails and their skills, the
## four personal ultimate weapons, His Father's Hands as a permanent mastery,
## persistent acquisition flags and the developer unlocks. Headless, seeded.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"
const DARIUS: String = "res://data/characters/darius.tres"
const TINA: String = "res://data/characters/tina.tres"
const F := EquipmentData.Family

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _member(path: String, edit: Callable = Callable()) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	if data.kit != null:
		data.kit = data.kit.duplicate() as KitData
		if edit.is_valid():
			edit.call(data.kit)
	return CharacterState.new(data)


func _item(id_: String) -> EquipmentData:
	var item: EquipmentData = EquipmentCatalog.find(StringName(id_))
	assert_true(item != null, "%s exists" % id_)
	return item


## An enemy: TEC 40 so it never misses, LCK 0 so it never dodges.
func _foe(hp: int, str_: int = 1, spd: int = 5, vit: int = 0) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, str_, vit, spd, 40, 0)
	return CharacterState.new(data)


func _battle(members: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], foes, inventory, rng, allies)
	battle.start()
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


func _skill_named(fighter: Combatant, id_: StringName) -> AbilityData:
	for a: AbilityData in fighter.get_skills():
		if a.id == id_:
			return a
	return null


# ---- families and the catalog -----------------------------------------------

func test_seven_families_with_grades() -> void:
	var families: Array[FamilyData] = EquipmentCatalog.get_families()
	assert_eq(families.size(), 7)
	assert_eq(EquipmentCatalog.get_family(F.UNARMED).basic_recovery, TurnTimeline.QUICK, "bare hands: quick")
	assert_eq(EquipmentCatalog.get_family(F.TWO_HANDED_BLUNT).basic_recovery, TurnTimeline.HEAVY, "speed D: heavy")
	assert_eq(EquipmentCatalog.get_family(F.FIST).guard_percent, 65, "fists trade defensive options")
	assert_true(EquipmentCatalog.get_family(F.IMPROVISED).proficiency.is_empty(), "improvised: item tricks only")


func test_documented_weapons_exist() -> void:
	var weapons: Array[EquipmentData] = EquipmentCatalog.get_all().filter(
			func(e: EquipmentData) -> bool: return e.kind == EquipmentData.Kind.WEAPON)
	assert_eq(weapons.size(), 49, "37 ordinary, 8 grails, 4 personal")
	for id_: String in ["bare_knuckles", "boxing_wraps", "leather_gloves", "weighted_gloves", "brass_knuckles",
			"imported_fighting_gloves", "wooden_baton", "tire_iron", "police_nightstick", "claw_hammer", "lead_pipe",
			"black_walnut_cane", "wooden_baseball_bat", "aluminum_bat", "hockey_stick", "crowbar", "sledgehammer",
			"demolition_hammer", "pocketknife", "box_cutter", "switchblade", "hunting_knife", "stiletto",
			"straight_razor", "heavy_flashlight", "collapsible_baton", "reinforced_flashlight", "rescue_tool",
			"training_baton", "rolled_up_newspaper", "frozen_turkey", "pool_cue", "umbrella", "folding_chair",
			"snow_shovel", "steering_wheel_lock", "boombox"]:
		_item(id_)
	assert_eq(_item("police_nightstick").basic_recovery, -1.0, "the nightstick uses its family's standard")
	assert_eq(CharacterState.new(load(SERGIO)).get_basic_recovery(), TurnTimeline.QUICK)
	var sergio := CharacterState.new(load(SERGIO))
	sergio.equip(_item("police_nightstick"))
	assert_eq(sergio.get_basic_recovery(), TurnTimeline.STANDARD, "nightstick: standard")
	sergio.equip(_item("sledgehammer"))
	assert_eq(sergio.get_basic_recovery(), TurnTimeline.HEAVY, "sledgehammer: heavy")
	assert_eq(_item("pocketknife").basic_recovery, TurnTimeline.QUICK, "the pocketknife recovers quickly")


func test_authored_descriptions_are_verbatim() -> void:
	var lines: Dictionary = {
		"la_chancla": "Size 7. Floral pattern. Covered in blood.",
		"the_golden_gloves": "The leather is cracked. The stitching has been repaired three times. The man who wore them went 38–2.",
		"the_shop_steward": "A framing hammer. D.S. is stamped into the handle, somewhere under forty years of concrete dust.",
		"the_kid": "White ash. Black lettering. A faded number 8 on the knob. Somebody wrote “Believe” underneath the tape.",
		"the_heavyweight": "A demolition hammer from a building that no longer exists.",
		"sunday_best": "An imported Italian straight razor with a mother-of-pearl handle. The barber who owned it shaved three generations of the same families.",
		"the_sunday_gravy": "A cast-iron skillet. Older than everyone in your party. Better maintained, too.",
		"fold_the_world": "A “souvenir” from the Stag Lodge from the night Tank Malone declared himself Fold the World champion.",
		"his_fathers_hands": "He taught you more than you realized.",
		"the_walking_stick": "Black walnut. A brass ferrule. Somebody’s put a rubber tip on it so it won’t mark up the good floors.",
		"paid_in_full": "Gray work gloves. Black rubber palms. A strip of masking tape across each wrist says DARIUS in somebody else’s handwriting.",
		"night_shift": "A battered six-cell flashlight. The initials of half a dozen EMTs are scratched into the casing. They used to pass it to whoever was going out next.",
	}
	for id_: String in lines:
		assert_eq(_item(id_).description, lines[id_], id_)
	assert_eq(_item("fold_the_world").inscription, "FTW · 5/14/98")


func test_restrictions_and_personal_owners() -> void:
	var tina := CharacterState.new(load(TINA))
	assert_true(tina.why_cannot_wear(_item("switchblade")) != "", "Tina refuses lethal blades")
	assert_eq(tina.why_cannot_wear(_item("night_shift")), "")
	var sergio := CharacterState.new(load(SERGIO))
	for id_: String in ["the_walking_stick", "paid_in_full", "night_shift"]:
		assert_true(sergio.why_cannot_wear(_item(id_)) != "", "%s stays with its owner" % id_)
	assert_true(not _item("night_shift").sellable and _item("night_shift").unique)
	assert_true(_item("la_chancla").unique and _item("la_chancla").tracks_acquisition)


# ---- proficiency and His Father's Hands -------------------------------------

func test_proficiency_by_favor_and_mastery() -> void:
	var darius := CharacterState.new(load(DARIUS))
	assert_true(darius.is_proficient(F.UNARMED) and darius.is_proficient(F.FIST) and darius.is_proficient(F.BLADE))
	var sergio: CharacterState = GameState.player
	assert_true(not sergio.is_proficient(F.BLADE), "Sergio learns families, none to start")
	GameState.set_flag(GameStateNode.mastery_flag(F.BLADE))
	assert_true(sergio.is_proficient(F.BLADE), "a mastery flag applies at once")
	sergio.equip(_item("switchblade"))
	assert_true(sergio.get_proficiency_passives().any(func(p: PassiveData) -> bool: return p.effect == &"vs_light_armor"))
	GameState.clear_flag(GameStateNode.mastery_flag(F.BLADE))
	assert_true(not sergio.is_proficient(F.BLADE))


func test_unarmed_stays_viable() -> void:
	var sergio := CharacterState.new(load(SERGIO))
	assert_true(sergio.is_unarmed())
	assert_eq(sergio.get_basic_power(), 100, "bare hands: damage B")
	assert_eq(sergio.get_basic_recovery(), TurnTimeline.QUICK, "speed S")
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	assert_eq(battle.attack_recovery(battle.party[0]), TurnTimeline.QUICK)


func test_fathers_hands_is_the_empty_weapon_slot() -> void:
	var sergio: CharacterState = GameState.player
	assert_eq(sergio.get_weapon(), null, "locked: bare hands")
	GameState.set_flag(GameStateNode.FATHERS_HANDS_FLAG)
	assert_eq(sergio.get_weapon(), _item("his_fathers_hands"), "the empty slot reads His Father's Hands")
	assert_true(sergio.is_unarmed() and sergio.get_basic_recovery() == TurnTimeline.QUICK, "keeps bare-hand speed")
	sergio.equip(_item("police_nightstick"))
	assert_true(not sergio.has_fathers_hands(), "equipping a weapon suspends it")
	sergio.unequip(EquipmentData.Slot.WEAPON)
	assert_true(sergio.has_fathers_hands(), "unequipping restores it")
	assert_true(sergio.get_immune_tags().has(&"disarm"), "cannot be disarmed")
	assert_true(not GameState.party.acquire(_item("his_fathers_hands")), "never an item in the bag")
	assert_true(not DevUnlocks.grant(&"his_fathers_hands"), "never an item in the bag")
	var alex := CharacterState.new(load(ALEX))
	alex.fathers_hands = true
	assert_true(not alex.has_fathers_hands(), "Sergio's alone")


func test_fathers_hands_inherits_capped_proficiency() -> void:
	DevUnlocks.set_mastery_count(7)
	DevUnlocks.set_fathers_hands(true)
	var sergio: CharacterState = GameState.player
	assert_eq(sergio.masteries.size(), 7)
	assert_eq(sergio.get_defense_bypass(), 15, "inherited fist bypass (cap 30)")
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var combo := AbilityData.new()
	combo.hits = 3
	var on: Combatant = battle.enemies[0]
	on.guarding = true
	var percent: int = me.gear.strike_percent(on, combo, {"single": false, "counter": true})
	assert_eq(percent, CharacterState.FATHERS_HANDS_DAMAGE_CAP, "combo, counter, area: +20% at most")


func test_fathers_hands_counter_sp_and_double_mark() -> void:
	DevUnlocks.set_fathers_hands(true)
	var sergio: CharacterState = GameState.player
	var tina := _member(TINA)
	var battle := _battle([sergio, tina] as Array[CharacterState], [_foe(5000, 1, 25)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var kit := me.kit as SergioKit
	kit.marks = 0
	assert_true(_turn_of(battle, me))
	battle.party[1].add_status(load("res://data/statuses/kits/taunting.tres"), null)
	var cover: AbilityData = load("res://data/abilities/sergio/i_got_you.tres")
	assert_true(battle.use_skill(cover, battle.party[1]) != null, "covers Tina")
	var before: int = kit.marks
	assert_true(battle.get_current_actor() == battle.enemies[0] or _turn_of(battle, battle.enemies[0]))
	battle.run_enemy_turn()
	assert_eq(kit.marks, before + 2, "first interception after his turn: two marks")
	assert_true(not kit.double_mark_ready, "spent until his next normal turn")


# ---- acquisition flags and quest rewards ------------------------------------

func test_acquisition_flags_from_any_source() -> void:
	assert_true(not GameState.is_flag_set(&"acquired_la_chancla"))
	assert_true(DevUnlocks.grant(&"la_chancla"))
	assert_true(GameState.is_flag_set(&"acquired_la_chancla"), "a dev grant sets the same flag")
	assert_true(not DevUnlocks.grant(&"la_chancla"), "unique: once")
	var fight := EncounterData.new()
	fight.id = &"weapon_reward_test"
	var rewards: Array[ItemData] = [_item("the_kid")]
	fight.reward_items = rewards
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	assert_true(GameState.is_flag_set(&"acquired_the_kid"), "an encounter reward records the find")
	assert_true(GameState.inventory.has(_item("the_kid")))
	assert_eq(DevUnlocks.grant_all_grails(), 10,
			"the other six grails, three personal weapons and The Gentleman's .45")


# ---- grail skills ------------------------------------------------------------

func test_cuando_lleguemos_a_casa_dread() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("la_chancla"))
	var battle := _battle([sergio] as Array[CharacterState],
			[_foe(5000, 1, 30), _foe(5000, 1, 30)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var cuando: AbilityData = _skill_named(me, &"cuando_lleguemos_a_casa")
	assert_true(cuando != null, "La Chancla grants it")
	assert_true(_turn_of(battle, me))
	battle.use_skill(cuando)
	for foe: Combatant in battle.enemies:
		assert_eq(foe.dread_turns, 3, "a countdown on each")
	var foe0: Combatant = battle.enemies[0]
	var hp: int = foe0.state.health
	var landed: bool = false
	for i: int in 30:
		if foe0.dread_turns == 0:
			landed = true
			break
		if battle.is_player_turn():
			battle.guard()
		else:
			battle.run_enemy_turn()
	assert_true(landed and foe0.state.health < hp, "the hit lands after the third turn")


func test_cuando_cannot_stack_or_postpone() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("la_chancla"))
	sergio.restore_stamina(999)
	var battle := _battle([sergio] as Array[CharacterState], [_foe(5000, 1, 1)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var cuando: AbilityData = _skill_named(me, &"cuando_lleguemos_a_casa")
	assert_true(_turn_of(battle, me))
	battle.use_skill(cuando)
	battle.enemies[0].dread_turns = 2
	assert_true(_turn_of(battle, me))
	me.state.restore_stamina(999)
	battle.use_skill(cuando)
	assert_eq(battle.enemies[0].dread_turns, 2, "the original deadline stands")


func test_la_chancla_always_connects() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("la_chancla"))
	var foe_data := CharacterData.new()
	foe_data.display_name = "Slippery"
	foe_data.base_stats = StatBlock.make(9999, 100, 1, 0, 1, 40, 99)
	var battle := _battle([sergio] as Array[CharacterState], [CharacterState.new(foe_data)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	for i: int in 6:
		assert_true(_turn_of(battle, me))
		assert_true(not battle.attack(battle.enemies[0]).hits[0].missed, "never misses")
	assert_true(me.gear.points(&"crit") >= 25, "+25 crit")


func test_bah_gawd_from_fold_the_world() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("fold_the_world"))
	var battle := _battle([sergio] as Array[CharacterState], [_foe(5000)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var bah: AbilityData = _skill_named(me, &"bah_gawd")
	assert_true(bah != null and bah.stamina_cost == 18 and bah.weight == AbilityData.Weight.HEAVY)
	assert_true(_turn_of(battle, me))
	var action: BattleAction = battle.use_skill(bah, battle.enemies[0])
	assert_true(action.callouts.has("CRASH!"), "the crash on impact")
	assert_true(me.gear.threat_bonus() > 0, "hits raise threat")
	sergio.unequip(EquipmentData.Slot.WEAPON)
	assert_eq(_skill_named(me, &"bah_gawd"), null, "the skill leaves with the chair")


func test_the_kid_fourth_connection_crits() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("the_kid"))
	var battle := _battle([sergio] as Array[CharacterState], [_foe(99999, 1, 1)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var crits: Array[bool] = []
	for i: int in 4:
		assert_true(_turn_of(battle, me))
		crits.append(battle.attack(battle.enemies[0]).hits[0].critical)
	assert_true(crits[3], "the fourth is a guaranteed critical")


func test_heavyweight_breaks_guard_and_splashes_once() -> void:
	var sergio := _member(SERGIO)
	sergio.equip(_item("the_heavyweight"))
	var battle := _battle([sergio] as Array[CharacterState],
			[_foe(9999, 1, 1), _foe(9999, 1, 1), _foe(9999, 1, 1)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	battle.enemies[0].guarding = true
	var action: BattleAction = battle.attack(battle.enemies[0])
	assert_true(action.hits[0].guard_broken, "an ordinary guard breaks on contact")
	assert_eq(action.hits.filter(func(h: BattleAction.Hit) -> bool: return h.target != battle.enemies[0]).size(), 2,
			"splash once on each other foe")


func test_sunday_gravy_doubles_food() -> void:
	var tina := _member(TINA)
	tina.equip(_item("the_sunday_gravy"))
	var battle := _battle([tina] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	assert_eq(battle.party[0].gear.item_health_percent(), 100, "double HP")
	assert_true(battle.party[0].state.get_immune_tags().has(&"disarm"))


# ---- personal weapons ---------------------------------------------------------

func test_put_it_on_my_tab() -> void:
	var darius := _member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).start_heat = 5)
	darius.equip(_item("paid_in_full"))
	assert_true(darius.is_unarmed(), "the gloves count as unarmed")
	var tina := _member(TINA)
	var battle := _battle([darius, tina] as Array[CharacterState], [_foe(99999, 1, 1)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var kit := me.kit as DariusKit
	assert_true(_turn_of(battle, me))
	kit.heat = 5
	var tab: AbilityData = _skill_named(me, &"put_it_on_my_tab")
	assert_true(tab != null)
	assert_true(kit.skill_note(tab).contains("5 -> 2"), "shows the Heat bonuses he'll lose")
	assert_true(not battle.get_targets(tab).has(me), "no self-target")
	var work_before: float = battle.timeline.get_work(battle.party[1])
	var action: BattleAction = battle.use_skill(tab, battle.party[1], 0)
	assert_eq(kit.heat, 2, "exactly three spent, nothing gained back")
	assert_true(battle.timeline.get_work(battle.party[1]) < work_before, "Tina moves up")
	assert_eq(battle.party[1].tab_target, battle.enemies[0])
	assert_eq(action.ability.weight, AbilityData.Weight.QUICK)
	assert_true(_turn_of(battle, battle.party[1]))
	var hit: BattleAction.Hit = battle.attack(battle.enemies[0]).hits[0]
	assert_true(hit.critical and hit.on_the_tab, "guaranteed critical")
	assert_eq(battle.party[1].tab_target, null, "expires after her next normal turn")
	assert_true(_turn_of(battle, me))
	kit.heat = 2
	assert_true(battle.why_not(tab) != "", "needs three Heat")


func test_walking_stick_im_here() -> void:
	var alex := _member(ALEX)
	alex.equip(_item("the_walking_stick"))
	var tina := _member(TINA)
	var battle := _battle([alex, tina] as Array[CharacterState], [_foe(99999, 1, 30)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var kit := me.kit as AlexKit
	var contacts: Array[ContactData] = kit.kit().get_equipped()
	assert_true(_turn_of(battle, me))
	kit.influence = 0
	kit.cooldowns[contacts[0].id] = 3
	assert_true(battle.get_guard_cover_targets().has(battle.party[1]))
	battle.guard(battle.party[1], 0)
	battle.party[1].add_status(load("res://data/statuses/kits/taunting.tres"), null)
	assert_eq(battle.predict_interceptor(battle.party[1]), me, "one chosen protector")
	assert_true(battle.get_current_actor() == battle.enemies[0] or _turn_of(battle, battle.enemies[0]))
	var action: BattleAction = battle.run_enemy_turn()
	var took: BattleAction.Hit = action.hits[0]
	assert_eq(took.target, me, "Alex takes the hit")
	assert_true(took.guarded, "with Guard applied")
	assert_eq(kit.influence, 1, "one Influence")
	assert_eq(kit.get_cooldown(contacts[0]), 2, "the named contact ticks down one")


func test_night_shift_guard_cover_and_stun_recharge() -> void:
	var tina := _member(TINA)
	tina.equip(_item("night_shift"))
	var sergio := _member(SERGIO)
	var battle := _battle([tina, sergio] as Array[CharacterState], [_foe(99999, 5, 1)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	var kit := me.kit as TinaKit
	assert_true(_turn_of(battle, me))
	kit.charges = 0
	var stun: StatusData = load("res://data/statuses/weapons/stunned.tres")
	var action := BattleAction.new(BattleAction.Kind.ATTACK, me, battle.enemies[0])
	var hit := BattleAction.Hit.new(battle.enemies[0])
	hit.statuses_added.append(stun)
	action.add_hit(hit)
	kit.on_action(action)
	assert_eq(kit.charges, kit.kit().charges_per_action + 1, "an incapacitation restores one charge")
	assert_true(battle.get_guard_cover_targets().has(battle.party[1]), "Guard can cover an ally")


func test_paid_in_full_tape_note_and_name_once() -> void:
	var darius := _member(DARIUS, func(k: KitData) -> void: (k as DariusKitData).start_heat = 5)
	darius.equip(_item("paid_in_full"))
	var battle := _battle([darius] as Array[CharacterState], [_foe(99999)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, me))
	(me.kit as DariusKit).heat = 5
	var action: BattleAction = battle.use_ultimate(battle.enemies[0])
	assert_true(action.notes.has("Before the beat drops, he tightens the tape with his teeth."))
	assert_true(action.callouts.has(me.get_display_name().to_upper()), "the first time, his name")
	assert_true(GameState.is_flag_set(&"seen_paid_in_full_tape"))


# ---- menus and the lab ------------------------------------------------------

func test_item_menu_shows_fathers_hands_in_the_empty_slot() -> void:
	var sergio: CharacterState = GameState.player
	assert_eq(ItemMenu._slot_line(sergio, EquipmentData.Slot.WEAPON), "Weapon: bare hands")
	DevUnlocks.set_fathers_hands(true)
	assert_eq(ItemMenu._slot_line(sergio, EquipmentData.Slot.WEAPON), "Weapon: His Father’s Hands")
	assert_true(ItemMenu.weapon_text(sergio, sergio.get_weapon()).begins_with("He taught you more than you realized."))
	assert_true(ItemMenu.weapon_text(sergio, _item("fold_the_world"), false).contains("FTW · 5/14/98"))


func test_comparison_shows_attack_recovery() -> void:
	var sergio := CharacterState.new(load(SERGIO))
	var c := EquipmentComparison.make(sergio, EquipmentData.Slot.WEAPON, _item("sledgehammer"))
	assert_eq(c.recovery_before, TurnTimeline.QUICK)
	assert_eq(c.recovery_after, TurnTimeline.HEAVY)
	assert_true(c.describe().contains("Attack recovery: quick > heavy"))


func test_lab_weapon_rows_and_dev_unlocks() -> void:
	var lab: CombatLab = load("res://src/debug/combat_lab.tscn").instantiate()
	var root: Node = (Engine.get_main_loop() as SceneTree).root
	root.add_child(lab)
	assert_true(lab.find_row("weapon", 0) >= 0 and lab.find_row("weapon", 3) >= 0)
	lab.activate(lab.find_row("hands"))
	assert_true(GameState.player.fathers_hands, "the dev row unlocks His Father's Hands")
	lab.activate(lab.find_row("mastery"))
	assert_eq(GameState.player.masteries.size(), 1)
	assert_true(lab.get_rows()[lab.find_row("weapon", 0)].contains("His Father’s Hands"))
	lab.weapon_pick[3] = lab.get_weapon_options(3).find(_item("night_shift")) + 1
	assert_true(lab.get_weapon_options(3).has(_item("night_shift")) and not lab.get_weapon_options(0).has(_item("night_shift")))
	lab.queue_free()
