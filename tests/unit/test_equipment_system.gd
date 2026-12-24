extends TestCase
## The full equipment system (docs/COMBAT_DESIGN.md, "Equipment", "Grail
## items", "Neighborhood gear"; ADR 0013): eight slots, restrictions, the
## shared party inventory, unique and unsellable pieces, cosmetic looks,
## comparison with turn order, migration from the three-slot prototype,
## every documented passive, and Ettore's Watch. Headless and seeded.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"
const DARIUS: String = "res://data/characters/darius.tres"
const TINA: String = "res://data/characters/tina.tres"
const LAB: PackedScene = preload("res://src/debug/combat_lab.tscn")

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002


func _member(path: String) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	if data.kit != null:
		data.kit = data.kit.duplicate() as KitData
	return CharacterState.new(data)


func _item(id_: String) -> EquipmentData:
	var item: EquipmentData = EquipmentCatalog.find(StringName(id_))
	assert_true(item != null, "%s exists" % id_)
	return item


## An enemy: TEC 40 so it never misses, LCK 0 so it never dodges, VIT 0.
func _foe(hp: int, str_: int = 1, spd: int = 5) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, str_, 0, spd, 40, 0)
	return CharacterState.new(data)


func _battle(members: Array[CharacterState], foes: Array[CharacterState]) -> Battle:
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], foes, inventory, rng, allies)
	battle.start()
	return battle


## Passes turns (party members guard, enemies attack whoever) until
## [param who] is up.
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


## The first enemy's next turn, aimed at [param on].
func _enemy_hits(battle: Battle, on: Combatant) -> BattleAction:
	var foe: Combatant = battle.enemies[0]
	assert_true(_turn_of(battle, foe), "enemy's turn")
	foe.forced_target = on
	return battle.run_enemy_turn()


func _noted(action: BattleAction, prefix: String) -> bool:
	for note: String in action.notes:
		if note.contains(prefix):
			return true
	return false


# ---- slots, restrictions, inventory ---------------------------------------

func test_eight_slots_and_what_fits_them() -> void:
	assert_eq(EquipmentData.Slot.size(), 8)
	var names: PackedStringArray = []
	for value: int in EquipmentData.Slot.values():
		names.append(EquipmentData.slot_name(value as EquipmentData.Slot))
	assert_eq(names, PackedStringArray(["Headgear", "Top", "Bottom", "Footwear", "Accessory 1",
			"Accessory 2", "Weapon", "Holster"]))
	var studs: EquipmentData = _item("diamond_studs")
	assert_true(studs.fits(EquipmentData.Slot.ACCESSORY_1) and studs.fits(EquipmentData.Slot.ACCESSORY_2))
	assert_true(not studs.fits(EquipmentData.Slot.TOP))
	var sergio: CharacterState = _member(SERGIO)
	assert_true(sergio.why_cannot_wear(studs, EquipmentData.Slot.TOP) != "", "wrong slot refused")
	sergio.equip(studs)
	assert_eq(sergio.find_slot(studs), EquipmentData.Slot.ACCESSORY_1)
	sergio.equip(_item("rosary"))
	assert_eq(sergio.find_slot(_item("rosary")), EquipmentData.Slot.ACCESSORY_2, "second accessory fills slot 2")


func test_restrictions_by_character() -> void:
	var watch: EquipmentData = _item("ettores_watch")
	assert_eq(_member(SERGIO).why_cannot_wear(watch), "")
	assert_eq(_member(ALEX).why_cannot_wear(watch), "")
	assert_true(_member(DARIUS).why_cannot_wear(watch).begins_with("Only Sergio or Alex"))
	assert_true(_member(TINA).equip(watch) == null and _member(TINA).get_worn().is_empty(), "refused, nothing worn")
	assert_true(_member(ALEX).why_cannot_wear(_item("darius_first_chain")) != "", "personal pieces stay with their owners")
	assert_eq(_member(DARIUS).why_cannot_wear(_item("darius_first_chain")), "")
	var knife := EquipmentData.new()
	knife.id = &"test_knife"
	knife.display_name = "Test knife"
	knife.kind = EquipmentData.Kind.WEAPON
	knife.family = EquipmentData.Family.BLADE
	assert_true(_member(TINA).why_cannot_wear(knife).contains("won't use"), "Tina refuses lethal blades")
	assert_eq(_member(DARIUS).why_cannot_wear(knife), "")
	var gun := EquipmentData.new()
	gun.id = &"test_gun"
	gun.kind = EquipmentData.Kind.HOLSTER
	gun.family = EquipmentData.Family.HANDGUN
	assert_true(_member(TINA).why_cannot_wear(gun) != "", "and firearms")
	assert_eq(_member(ALEX).why_cannot_wear(gun, EquipmentData.Slot.HOLSTER), "", "holster is its own slot")


func test_shared_party_inventory() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	party.add_member(sergio)
	party.add_member(alex)
	var hoodie: EquipmentData = _item("heavyweight_hoodie")
	assert_true(party.acquire(hoodie))
	assert_true(party.equip(alex, hoodie))
	assert_eq(party.inventory.get_count(hoodie), 0, "worn from the shared bag")
	assert_true(not party.equip(sergio, hoodie), "only one hoodie: Alex has it")
	assert_true(party.acquire(hoodie))
	assert_true(party.equip(sergio, hoodie), "a second one from the bag")
	assert_eq(party.get_wearer(hoodie), sergio)
	assert_true(party.unequip(alex, EquipmentData.Slot.TOP))
	assert_eq(party.inventory.get_count(hoodie), 1, "back in the shared bag")
	assert_true(GameState.party.inventory == GameState.inventory, "the game's party shares the game's bag")
	assert_eq(GameState.party.members[0], GameState.player)


func test_unique_pieces_exist_once() -> void:
	var party := Party.new()
	party.add_member(_member(SERGIO))
	var watch: EquipmentData = _item("ettores_watch")
	assert_true(party.acquire(watch))
	assert_true(not party.acquire(watch), "no second watch")
	assert_true(not party.inventory.add(watch), "the bag won't hold two")
	party.equip(party.members[0], watch)
	assert_true(not party.acquire(watch), "not even while it's worn")
	assert_true(watch.unique and _item("the_golden_gloves").unique)
	var game := GameStateNode.new()
	scratch.add_child(game)
	var shop := ShopData.new()
	shop.stock = [watch]
	assert_true(shop.buy(watch, game))
	var money: int = game.money
	assert_true(not shop.buy(watch, game), "a shop can't sell you a second")
	assert_eq(game.money, money, "and keeps nothing for trying")


func test_unsellable_and_bulk_sales() -> void:
	var bag := Inventory.new()
	var watch: EquipmentData = _item("ettores_watch")
	bag.add(watch)
	assert_eq(bag.sell(watch), -1, "the watch can't be sold")
	assert_true(not bag.discard(watch), "or thrown away")
	assert_eq(bag.get_count(watch), 1)
	var genuine: EquipmentData = _item("one_hundred_percent_genuine")
	var chain: EquipmentData = _item("lucky_chain")
	bag.add(genuine)
	bag.add(chain, 2)
	assert_eq(bag.sell_all_of_kind(EquipmentData.Kind.ACCESSORY), chain.price / 2 * 2, "bulk sale skips 100% Genuine and the watch")
	assert_eq(bag.get_count(genuine), 1)
	assert_eq(bag.sell(genuine), 1200, "worth $12")
	for id_: String in ["morales_family_rosary", "ettores_signet_ring", "darius_first_chain", "tinas_first_responder_badge"]:
		assert_true(not _item(id_).sellable and _item(id_).unique, "%s stays" % id_)


func test_watch_transfers_between_fights_only() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	var darius: CharacterState = _member(DARIUS)
	for m: CharacterState in [sergio, alex, darius]:
		party.add_member(m)
	var watch: EquipmentData = _item("ettores_watch")
	party.acquire(watch)
	assert_true(party.equip(sergio, watch), "first choice is the player's")
	assert_true(party.transfer(watch, alex))
	assert_eq(party.get_wearer(watch), alex, "Alex has it now")
	assert_eq(sergio.find_slot(watch), -1)
	assert_eq(party.inventory.get_count(watch), 0, "never duplicated")
	assert_true(not party.transfer(watch, darius), "only the brothers")
	party.locked = true
	assert_eq(party.why_cannot_equip(sergio, watch), "Not during a fight.")
	assert_true(not party.transfer(watch, sergio))
	party.locked = false
	assert_true(party.transfer(watch, sergio))


func test_watch_raises_base_stats_before_equipment_without_healing() -> void:
	var sergio: CharacterState = _member(SERGIO)
	var base: StatBlock = sergio.data.base_stats
	sergio.equip(_item("leather_jacket"))
	sergio.take_damage(10)
	var health: int = sergio.health
	sergio.equip(_item("ettores_watch"))
	var stats: StatBlock = sergio.get_stats()
	assert_eq(stats.max_health, base.max_health + base.max_health / 10)
	assert_eq(stats.defense, base.defense + base.defense / 10 + 5, "10% of base, then the jacket's +5")
	assert_eq(stats.luck, base.luck + base.luck / 10)
	assert_eq(sergio.health, health, "no free healing")


func test_cosmetic_looks_are_independent_of_stats() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	party.add_member(sergio)
	var hoodie: EquipmentData = _item("heavyweight_hoodie")
	var suit: EquipmentData = _item("italian_suit_jacket")
	party.acquire(hoodie)
	assert_true(not party.set_look(sergio, EquipmentData.Slot.TOP, suit), "only looks the party has had")
	party.acquire(suit)
	party.equip(sergio, hoodie)
	party.inventory.sell(suit)
	assert_true(party.has_look(suit), "a look stays after the piece is sold")
	var before: StatBlock = sergio.get_stats()
	assert_true(party.set_look(sergio, EquipmentData.Slot.TOP, suit))
	assert_eq(sergio.get_look(EquipmentData.Slot.TOP), suit, "shows the suit")
	assert_eq(sergio.get_equipped(EquipmentData.Slot.TOP), hoodie, "wears the hoodie")
	assert_eq(sergio.get_stats().defense, before.defense, "stats come from the hoodie")
	assert_true(party.set_look(sergio, EquipmentData.Slot.TOP, null))
	assert_eq(sergio.get_look(EquipmentData.Slot.TOP), hoodie)
	assert_true(not party.set_look(_member(DARIUS), EquipmentData.Slot.ACCESSORY_1, _item("ettores_watch")))


func test_migrates_the_three_slot_prototype() -> void:
	assert_eq(EquipmentData.migrate_legacy_slot(EquipmentData.LEGACY_CLOTHING), EquipmentData.Slot.TOP)
	assert_eq(EquipmentData.migrate_legacy_slot(EquipmentData.LEGACY_WEAPON), EquipmentData.Slot.WEAPON)
	assert_eq(EquipmentData.migrate_legacy_slot(EquipmentData.LEGACY_ACCESSORY), EquipmentData.Slot.ACCESSORY_1)
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	party.add_member(sergio)
	party.load_equipment({"clothing": "leather_jacket", "weapon": "aluminum_bat", "accessory": "lucky_chain"},
			EquipmentCatalog.find)
	assert_eq(sergio.get_equipped(EquipmentData.Slot.TOP), _item("leather_jacket"), "jacket in Top")
	assert_eq(sergio.get_equipped(EquipmentData.Slot.WEAPON), _item("aluminum_bat"), "weapon kept")
	assert_eq(sergio.get_equipped(EquipmentData.Slot.ACCESSORY_1), _item("lucky_chain"), "accessory in Accessory 1")
	for slot: EquipmentData.Slot in [EquipmentData.Slot.HEADGEAR, EquipmentData.Slot.BOTTOM,
			EquipmentData.Slot.FOOTWEAR, EquipmentData.Slot.ACCESSORY_2, EquipmentData.Slot.HOLSTER]:
		assert_eq(sergio.get_equipped(slot), null, "%s starts empty" % EquipmentData.slot_name(slot))
	# The prototype's pieces themselves moved to their new kinds.
	assert_eq(_item("track_jacket").kind, EquipmentData.Kind.TOP)
	assert_eq(_item("aluminum_bat").family, EquipmentData.Family.TWO_HANDED_BLUNT)


func test_save_round_trip() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	party.add_member(sergio)
	party.add_member(alex)
	party.apply_loadout(alex, EquipmentCatalog.get_loadouts(&"alex")[0])
	party.acquire(_item("ettores_watch"))
	party.equip(sergio, _item("ettores_watch"))
	party.acquire(_item("leather_jacket"))
	party.set_look(sergio, EquipmentData.Slot.TOP, _item("leather_jacket"))
	var saved: Dictionary = party.save_equipment()
	assert_eq(saved["version"], Party.SAVE_VERSION)
	var copy := Party.new()
	var sergio2: CharacterState = _member(SERGIO)
	var alex2: CharacterState = _member(ALEX)
	copy.add_member(sergio2)
	copy.add_member(alex2)
	copy.load_equipment(saved, EquipmentCatalog.find)
	assert_eq(sergio2.get_equipped(EquipmentData.Slot.ACCESSORY_1), _item("ettores_watch"))
	assert_eq(sergio2.get_look(EquipmentData.Slot.TOP), _item("leather_jacket"))
	assert_eq(alex2.get_worn().size(), alex.get_worn().size())
	assert_true(copy.has_look(_item("italian_suit_jacket")))


func test_comparison_shows_stats_passives_and_turn_order() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	party.add_member(sergio)
	party.add_member(alex)
	var shoes := EquipmentData.new()
	shoes.id = &"test_rockets"
	shoes.display_name = "Test rockets"
	shoes.kind = EquipmentData.Kind.FOOTWEAR
	shoes.modifiers = StatBlock.make(0, 0, 0, 0, 12, 0, 0)
	party.acquire(shoes)
	var c := EquipmentComparison.make(alex, EquipmentData.Slot.FOOTWEAR, shoes, party)
	assert_eq(c.after.speed - c.before.speed, 12)
	assert_true(c.describe_stats()[0].begins_with("SPD"), "only SPD changes")
	assert_true(c.changes_turn_order(), "faster Alex moves up the queue")
	assert_true(c.order_after.count("Alex") > c.order_before.count("Alex"))
	assert_true(c.describe().contains("Turns:"))
	var swiss := EquipmentComparison.make(sergio, EquipmentData.Slot.ACCESSORY_1, _item("swiss_automatic"), party)
	assert_true(swiss.describe_passives()[0].contains("no use to Sergio"), "says who benefits")
	var for_alex := EquipmentComparison.make(alex, EquipmentData.Slot.ACCESSORY_1, _item("swiss_automatic"), party)
	assert_true(for_alex.describe_passives()[0].contains("Alex's calls"), "and which actions")
	var blocked := EquipmentComparison.make(_member(DARIUS), EquipmentData.Slot.ACCESSORY_1, _item("ettores_watch"))
	assert_true(blocked.blocked != "")
	var empty := EquipmentComparison.make(alex, EquipmentData.Slot.FOOTWEAR, null, party)
	assert_eq(empty.describe_stats().size(), 0, "previewing an empty slot")


func test_strongest_duplicate_passive_applies() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("diamond_studs"), EquipmentData.Slot.ACCESSORY_1)
	var better := _item("diamond_studs").duplicate(true) as EquipmentData
	better.id = &"test_better_studs"
	better.passives[0].amount = 25
	sergio.equip(better, EquipmentData.Slot.ACCESSORY_2)
	assert_eq(sergio.get_passive_amount(&"crit_points"), 25, "max, not 35")


func test_every_documented_piece_and_loadout() -> void:
	for name_: String in ["Digital Shock Watch", "Swiss Automatic", "Gold Cuban Link", "Mirrored Aviators",
			"EMS Trauma Shears", "Lucky Subway Token", "Diamond Studs", "Rosary", "Two-Way Pager",
			"Rooks Championship Ring (1973)", "Ettore’s Watch", "Morales Family Rosary", "Ettore’s Signet Ring",
			"Darius’s First Chain", "Tina’s First Responder Badge", "JHS 914 Gym Shirt", "Forty Seconds of Anti-Skip",
			"The International", "100% Genuine", "Whitestone Athletic Club Jacket", "King of Main Street",
			"Last Train Home", "The Golden Gloves", "Jamaica Avenue Exclusive", "Local 912 Work Boots"]:
		assert_true(EquipmentCatalog.get_all().any(func(e: EquipmentData) -> bool: return e.display_name == name_),
				"%s authored" % name_)
	var expected: Dictionary[StringName, Array] = {
		&"player": ["Black fitted", "Heavyweight hoodie", "Cargo pants", "White Uptowns", "Digital Shock Watch", "Gold Cuban Link"],
		&"alex": ["Italian suit jacket", "Tailored trousers", "Italian loafers", "Swiss Automatic", "Two-Way Pager"],
		&"darius": ["Durag", "Throwback jersey", "Baggy denim", "Basketball sneakers", "Diamond Studs", "Lucky Subway Token"],
		&"tina": ["EMS cap", "EMS duty jacket", "Tactical trousers", "Duty boots", "EMS Trauma Shears", "Rosary"],
	}
	for who: StringName in expected:
		var loadout: LoadoutData = EquipmentCatalog.get_loadouts(who).filter(
				func(l: LoadoutData) -> bool: return not l.id.ends_with("gantry"))[0]
		var names: Array = []
		for value: int in EquipmentData.Slot.values():
			if loadout.slots.has(value):
				names.append(loadout.slots[value].display_name)
		assert_eq(names, expected[who], "%s's sample loadout" % who)
	var party := Party.new()
	for path: String in [SERGIO, ALEX, DARIUS, TINA]:
		var m: CharacterState = _member(path)
		party.add_member(m)
		for loadout: LoadoutData in EquipmentCatalog.get_loadouts(m.data.id):
			assert_eq(party.apply_loadout(m, loadout).size(), 0, "%s fits %s" % [loadout.display_name, m.data.display_name])


# ---- passives in combat ---------------------------------------------------

func test_shock_watch_boosts_unarmed_damage_only() -> void:
	var damage := func(armed: bool, watch: bool) -> int:
		var sergio: CharacterState = _member(SERGIO)
		if watch:
			sergio.equip(_item("digital_shock_watch"))
		if armed:
			sergio.equip(_item("aluminum_bat"))
		rng.seed = 7
		var battle := _battle([sergio] as Array[CharacterState], [_foe(999, 1, 1)] as Array[CharacterState])
		_turn_of(battle, battle.party[0])
		return battle.attack(battle.enemies[0]).hits[0].damage
	var plain: int = damage.call(false, false)
	assert_true(absi(damage.call(false, true) - plain * 115 / 100) <= 1, "+15% bare-handed")
	assert_eq(damage.call(true, true), damage.call(true, false), "nothing with a bat")


func test_golden_gloves_count_as_unarmed_bypass_and_streak() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("the_golden_gloves"))
	assert_true(sergio.is_unarmed(), "counts as unarmed")
	assert_eq(sergio.get_defense_bypass(), 30)
	var foe_data := CharacterData.new()
	foe_data.display_name = "Wall"
	foe_data.base_stats = StatBlock.make(999, 0, 1, 20, 1, 40, 0)
	var battle := _battle([sergio] as Array[CharacterState], [CharacterState.new(foe_data)] as Array[CharacterState])
	var gear: GearKit = battle.party[0].gear
	for i: int in 4:
		_turn_of(battle, battle.party[0])
		battle.attack(battle.enemies[0])
	assert_eq(gear.streak, 4, "four in a row")
	assert_eq(gear.damage_percent(null, true), 15, "capped at +15%")


func test_diamond_studs_and_cuban_link() -> void:
	var darius: CharacterState = _member(DARIUS)
	darius.equip(_item("diamond_studs"))
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("gold_cuban_link"))
	var battle := _battle([sergio, darius] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	assert_eq(battle.party[1].get_points(&"crit"), 10, "+10 crit points")
	assert_eq(battle.party[0].gear.threat_bonus(), 2)
	var picks: Dictionary = {}
	for i: int in 200:
		var target: Combatant = battle._pick_party_target(battle.enemies[0])
		picks[target] = picks.get(target, 0) + 1
	assert_true(picks[battle.party[0]] > picks.get(battle.party[1], 0) * 2, "the chain draws attention")


func test_immunities_from_gear() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("mirrored_aviators"))
	sergio.equip(_item("knicks_championship_ring"))
	sergio.equip(_item("jhs_194_gym_shirt"))
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	for id_: String in ["blinded", "despair", "shaken"]:
		var st: StatusData = load("res://data/statuses/dev/%s.tres" % id_)
		assert_true(me.why_immune(st) != "", "%s bounces" % id_)
		assert_true(not me.add_status(st, null))
	assert_eq(me.why_immune(load("res://data/statuses/dev/slowed.tres")), "", "others still land")


func test_rosary_resolves_before_emergency_response() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("rosary"))
	sergio.take_damage(90)
	var battle := _battle([_member(TINA), sergio] as Array[CharacterState], [_foe(999, 99)] as Array[CharacterState])
	var tina := battle.party[0].kit as TinaKit
	var action: BattleAction = _enemy_hits(battle, battle.party[1])
	assert_eq(sergio.health, 1, "holds on")
	assert_eq(action.hits[0].saved_note, "Rosary")
	assert_eq(tina.charges, 3, "Tina keeps her charges")
	_enemy_hits(battle, battle.party[1])
	assert_true(sergio.is_defeated() or tina.charges == 0, "once per battle: then Tina, or nothing")


func test_morales_family_rosary_refills_sp_and_shares_the_save() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("morales_family_rosary"))
	sergio.equip(_item("rosary"))
	sergio.take_damage(90)
	sergio.spend_stamina(20)
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999, 99)] as Array[CharacterState])
	var action: BattleAction = _enemy_hits(battle, battle.party[0])
	assert_eq(sergio.health, 1)
	assert_eq(action.hits[0].saved_note, "Morales Family Rosary", "the stronger one answers")
	assert_eq(sergio.stamina, sergio.get_max_stamina(), "all SP back")
	_enemy_hits(battle, battle.party[0])
	assert_true(sergio.is_defeated(), "the two rosaries share one save")


func test_trauma_shears_improve_healing_items() -> void:
	var slice: ItemData = load("res://data/items/pizza_slice.tres")
	var healed := func(shears: bool) -> int:
		inventory = Inventory.new()
		inventory.add(slice)
		var tina: CharacterState = _member(TINA)
		var data: CharacterData = tina.data
		data.kit = null
		if shears:
			tina.equip(_item("ems_trauma_shears"))
		tina.take_damage(80)
		var battle := _battle([tina] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
		_turn_of(battle, battle.party[0])
		return battle.use_item(slice).hits[0].healed
	assert_eq(healed.call(true), healed.call(false) * 150 / 100, "50% more HP")


func test_lucky_metrocard_bonus_action_cannot_chain() -> void:
	var card := _item("lucky_metrocard").duplicate(true) as EquipmentData
	card.passives[0].amount = 100
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(card)
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999, 1, 1)] as Array[CharacterState])
	_turn_of(battle, battle.party[0])
	var first: BattleAction = battle.guard()
	assert_true(_noted(first, "goes again"))
	assert_eq(battle.get_current_actor(), battle.party[0], "bonus action now")
	assert_true(battle.party[0].on_bonus_turn)
	var second: BattleAction = battle.guard()
	assert_true(not _noted(second, "goes again"), "no chaining")


func test_swiss_automatic_powers_alex_calls() -> void:
	var damage := func(swiss: bool) -> int:
		var alex: CharacterState = _member(ALEX)
		if swiss:
			alex.equip(_item("swiss_automatic"))
		rng.seed = 11
		var battle := _battle([alex] as Array[CharacterState], [_foe(999, 1, 1)] as Array[CharacterState])
		_turn_of(battle, battle.party[0])
		var kit := battle.party[0].kit as AlexKit
		kit.influence = 6
		var options: Array[KitOption] = battle.get_signature_options()
		# Site Clearance is prepared (ADR 0037): wait for the call to land.
		var landed: Array[BattleAction] = []
		battle.action_resolved.connect(func(a: BattleAction) -> void:
			if a.kind == BattleAction.Kind.CALL and landed.is_empty():
				landed.append(a))
		for i: int in options.size():
			if options[i].label.begins_with("Site Clearance"):
				battle.use_signature(i, battle.enemies[0])
				for n: int in 40:
					if not landed.is_empty() or battle.is_over():
						break
					if battle.is_enemy_turn():
						battle.run_enemy_turn()
					elif battle.is_player_turn():
						battle.guard()
				return landed[0].hits[0].damage if not landed.is_empty() else -1
		return -1
	var plain: int = damage.call(false)
	assert_true(plain > 0, "Site Clearance hit")
	assert_true(absi(damage.call(true) - plain * 120 / 100) <= 1, "+20%")


func test_signet_ring_and_the_international() -> void:
	var alex: CharacterState = _member(ALEX)
	alex.equip(_item("ettores_signet_ring"))
	alex.equip(_item("the_international"))
	var battle := _battle([alex] as Array[CharacterState], [_foe(999, 1, 1)] as Array[CharacterState])
	var kit := battle.party[0].kit as AlexKit
	assert_eq(kit.influence, (kit.data as AlexKitData).max_influence, "full Influence")
	_turn_of(battle, battle.party[0])
	var options: Array[KitOption] = battle.get_signature_options()
	assert_true(options[0].label.contains("(was"), "the discount is previewed")
	var contact: ContactData = (kit.data as AlexKitData).get_equipped()[0]
	var before: int = kit.influence
	battle.use_signature(0, battle.enemies[0])
	assert_eq(kit.influence, before - maxi(contact.influence_cost - 1, 0), "one less on the first call")
	assert_eq(kit.cost_of_call(contact), contact.influence_cost, "then full price")


func test_darius_first_chain_and_jamaica_exclusive() -> void:
	var darius: CharacterState = _member(DARIUS)
	darius.equip(_item("darius_first_chain"))
	darius.equip(_item("jamaica_avenue_exclusive"))
	var battle := _battle([darius] as Array[CharacterState], [_foe(999, 10, 1)] as Array[CharacterState])
	var kit := battle.party[0].kit as DariusKit
	kit.heat = 5
	var clean := BattleAction.new(BattleAction.Kind.ATTACK, battle.enemies[0], battle.party[0])
	var hit := BattleAction.Hit.new(battle.party[0])
	hit.damage = 5
	clean.add_hit(hit)
	kit.on_action(clean)
	assert_eq(kit.heat, 2, "keeps half, rounded down")
	var crit := BattleAction.new(BattleAction.Kind.ATTACK, battle.party[0], battle.enemies[0])
	var landed := BattleAction.Hit.new(battle.enemies[0])
	landed.damage = 5
	landed.critical = true
	crit.add_hit(landed)
	kit.on_action(crit)
	assert_eq(kit.heat, 5, "attack +1, critical +1, Jamaica +1")


func test_first_responder_badge_makes_the_first_emergency_free() -> void:
	var tina: CharacterState = _member(TINA)
	tina.equip(_item("tinas_first_responder_badge"))
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(90)
	var battle := _battle([tina, sergio] as Array[CharacterState], [_foe(999, 99)] as Array[CharacterState])
	var kit := battle.party[0].kit as TinaKit
	assert_true(_turn_of(battle, battle.enemies[0]))
	kit.charges = 0
	battle.enemies[0].forced_target = battle.party[1]
	battle.run_enemy_turn()
	assert_eq(sergio.health, 1, "saved at zero charges")
	assert_eq(kit.charges, 0)


func test_local_79_boots_resist_stagger_and_delay() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("local_79_work_boots"))
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(me.resists_displacement())
	var delay: AbilityData = load("res://data/abilities/dev/delay.tres")
	var before: float = battle.timeline.get_work(me)
	var hit := BattleAction.Hit.new(me)
	battle._shift(me, delay, hit)
	assert_eq(battle.timeline.get_work(me), before, "no delay")
	var heavy: AbilityData = load("res://data/abilities/dev/haymaker.tres").duplicate() as AbilityData
	heavy.stagger_chance = 100
	battle._after_hit(battle.enemies[0], me, heavy, BattleAction.Hit.new(me))
	assert_true(not me.staggered, "no stagger")


func test_last_train_home_and_king_of_main_street() -> void:
	var alex: CharacterState = _member(ALEX)
	alex.equip(_item("last_train_home"))
	alex.equip(_item("king_of_main_street"))
	var sergio: CharacterState = _member(SERGIO)
	sergio.take_damage(95)
	var battle := _battle([alex, sergio] as Array[CharacterState], [_foe(999, 99)] as Array[CharacterState])
	var me: Combatant = battle.party[0]
	assert_true(_turn_of(battle, battle.enemies[0]))
	var before: float = battle.timeline.get_work(me)
	battle.enemies[0].forced_target = battle.party[1]
	var action: BattleAction = battle.run_enemy_turn()
	assert_true(battle.party[1].is_out())
	assert_true(_noted(action, "Last Train Home"), "teammate fell")
	assert_true(battle.timeline.get_work(me) < before, "Alex moves up")
	var gear: GearKit = me.gear
	alex.spend_stamina(20)
	var strip := BattleAction.new(BattleAction.Kind.SPECIAL, me, battle.enemies[0])
	strip.ability = load("res://data/abilities/dev/dispel.tres")
	var removed := BattleAction.Hit.new(battle.enemies[0])
	removed.statuses_removed = 1
	strip.add_hit(removed)
	var sp: int = alex.stamina
	gear.on_action(strip)
	assert_eq(alex.stamina, sp + 5, "SP for stripping a buff")


func test_whitestone_jacket_counters_after_covering() -> void:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("whitestone_athletic_club_jacket"))
	var battle := _battle([sergio, _member(ALEX)] as Array[CharacterState], [_foe(999, 5)] as Array[CharacterState])
	assert_true(_turn_of(battle, battle.enemies[0]))
	battle.party[0].covering = battle.party[1]
	battle.enemies[0].forced_target = battle.party[1]
	var action: BattleAction = battle.run_enemy_turn()
	assert_eq(action.hits[0].target, battle.party[0], "Sergio covers")
	assert_true(action.hits.any(func(h: BattleAction.Hit) -> bool: return h.counter and h.by == battle.party[0]), "and counters")
	assert_eq(action.hits.filter(func(h: BattleAction.Hit) -> bool: return h.counter).size(), 1, "one counter")


func test_anti_skip_low_battery_on_victory() -> void:
	var deck := _item("forty_seconds_of_anti_skip").duplicate(true) as EquipmentData
	for p: PassiveData in deck.passives:
		if p.effect == &"low_battery":
			p.amount = 100
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(deck)
	var battle := _battle([sergio] as Array[CharacterState], [_foe(1)] as Array[CharacterState])
	_turn_of(battle, battle.party[0])
	battle.attack(battle.enemies[0])
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)
	assert_true(battle.victory_notes[0].ends_with("LOW BATTERY"))


func test_dormant_passives_say_so() -> void:
	for id_: String in ["two_way_pager", "one_hundred_percent_genuine", "forty_seconds_of_anti_skip", "ettores_signet_ring"]:
		assert_true(_item(id_).passives.any(func(p: PassiveData) -> bool: return p.dormant_reason != ""), id_)
	var alex: CharacterState = _member(ALEX)
	alex.equip(_item("two_way_pager"))
	assert_eq(alex.get_passive(&"call_delay"), null, "a dormant passive never applies")


# ---- Ettore's Watch -------------------------------------------------------

## Sergio wears the watch; Darius at [param darius_health] HP; a foe that hits for
## about 10.
func _watch_fight(darius_health: int, extra: Array[CharacterState] = []) -> Battle:
	var sergio: CharacterState = _member(SERGIO)
	sergio.equip(_item("ettores_watch"))
	var darius: CharacterState = _member(DARIUS)
	darius.take_damage(darius.health - darius_health)
	var members: Array[CharacterState] = [sergio, darius]
	members.append_array(extra)
	return _battle(members, [_foe(999, 12, 8)] as Array[CharacterState])


func test_watch_marks_an_ally_who_drops_below_a_quarter() -> void:
	var battle := _watch_fight(20)
	var sergio: Combatant = battle.party[0]
	var darius: Combatant = battle.party[1]
	var drop: BattleAction = _enemy_hits(battle, darius)
	assert_true(darius.state.health * 4 < darius.state.get_max_health(), "below 25%")
	assert_eq(battle.get_watch_protector(darius), sergio, "Sergio's promise")
	assert_true(drop.notes.has("Sergio will take the next hit on Darius."))
	var darius_health: int = darius.state.health
	var next: BattleAction = _enemy_hits(battle, darius)
	assert_eq(next.hits[0].target, sergio, "Sergio takes it")
	assert_true(next.hits[0].by_watch and next.hits[0].intercepted_for == darius)
	assert_eq(darius.state.health, darius_health, "Darius untouched")
	assert_eq(battle.get_watch_protector(darius), null, "spent")
	var again: BattleAction = _enemy_hits(battle, darius)
	assert_eq(again.hits[0].target, darius, "staying low doesn't renew it")


func test_watch_mark_is_spent_even_on_a_dodge() -> void:
	var battle := _watch_fight(20)
	var sergio: Combatant = battle.party[0]
	var darius: Combatant = battle.party[1]
	_enemy_hits(battle, darius)
	sergio.add_status(load("res://data/statuses/kits/you_missed.tres"), sergio)
	var dodge: BattleAction = _enemy_hits(battle, darius)
	assert_eq(dodge.hits[0].target, sergio)
	assert_true(dodge.hits[0].missed, "Sergio slips it")
	assert_eq(battle.get_watch_protector(darius), null, "still spent")


func test_deliberate_cover_first_leaves_the_watch_ready() -> void:
	var battle := _watch_fight(20, [_member(ALEX)] as Array[CharacterState])
	var darius: Combatant = battle.party[1]
	var alex: Combatant = battle.party[2]
	_enemy_hits(battle, darius)
	assert_true(_turn_of(battle, battle.enemies[0]))
	alex.covering = darius
	assert_eq(battle.predict_interceptor(darius), alex, "one chosen protector shown")
	battle.enemies[0].forced_target = darius
	var covered: BattleAction = battle.run_enemy_turn()
	assert_eq(covered.hits[0].target, alex, "I Got You resolves first")
	assert_true(not covered.hits[0].by_watch)
	assert_eq(battle.get_watch_protector(darius), battle.party[0], "the watch is still ready")


func test_group_damage_bypasses_the_watch() -> void:
	var battle := _watch_fight(20)
	var darius: Combatant = battle.party[1]
	_enemy_hits(battle, darius)
	var sweep: AbilityData = load("res://data/abilities/dev/sweep.tres")
	var foe: Combatant = battle.enemies[0]
	assert_true(_turn_of(battle, foe))
	var action: BattleAction = battle._run_skill(foe, sweep, null)
	assert_true(action.hits.any(func(h: BattleAction.Hit) -> bool: return h.target == darius and not h.by_watch), "Darius takes the sweep")
	assert_true(battle.get_watch_protector(darius) != null or darius.is_out(), "the mark isn't spent")


func test_watch_mark_clears_on_knockout() -> void:
	var battle := _watch_fight(20)
	var sergio: Combatant = battle.party[0]
	var darius: Combatant = battle.party[1]
	_enemy_hits(battle, darius)
	assert_eq(battle.get_watch_protector(darius), sergio)
	sergio.state.take_damage(sergio.state.health)
	battle._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, darius, darius))
	assert_eq(battle.get_watch_protector(darius), null, "the wearer went down")
	assert_eq(battle.get_watch_wearer(), null)


func test_watch_and_triage_stabilize_keeps_the_promise() -> void:
	var battle := _watch_fight(20, [_member(TINA)] as Array[CharacterState])
	var darius: Combatant = battle.party[1]
	var action: BattleAction = _enemy_hits(battle, darius)
	var watch_note: int = -1
	var stabilize_note: int = -1
	for i: int in action.notes.size():
		if action.notes[i].contains("will take the next hit"):
			watch_note = i
		if action.notes[i].begins_with("Stabilize"):
			stabilize_note = i
	assert_true(watch_note >= 0 and stabilize_note > watch_note, "marked before Stabilize")
	assert_true(darius.state.health * 4 >= darius.state.get_max_health(), "Tina patched Darius up")
	assert_eq(battle.get_watch_protector(darius), battle.party[0], "the promise still stands")
	var next: BattleAction = _enemy_hits(battle, darius)
	assert_eq(next.hits[0].target, battle.party[0])


func test_watch_after_emergency_response() -> void:
	var battle := _watch_fight(20, [_member(TINA)] as Array[CharacterState])
	var darius: Combatant = battle.party[1]
	var foe: Combatant = battle.enemies[0]
	foe.state.data.base_stats.attack = 200
	_enemy_hits(battle, darius)
	assert_true(not darius.is_out(), "Emergency Response kept Darius up")
	assert_eq(battle.get_watch_protector(darius), battle.party[0], "marked after fatal protection")


func test_watch_transfers_to_alex_and_alex_covers() -> void:
	var party := Party.new()
	var sergio: CharacterState = _member(SERGIO)
	var alex: CharacterState = _member(ALEX)
	var darius: CharacterState = _member(DARIUS)
	for m: CharacterState in [sergio, alex, darius]:
		party.add_member(m)
	party.acquire(_item("ettores_watch"))
	party.equip(sergio, _item("ettores_watch"))
	party.transfer(_item("ettores_watch"), alex)
	darius.take_damage(darius.health - 20)
	var battle := _battle([sergio, alex, darius] as Array[CharacterState], [_foe(999, 12, 1)] as Array[CharacterState])
	assert_eq(battle.get_watch_wearer(), battle.party[1], "Alex wears it")
	_enemy_hits(battle, battle.party[2])
	assert_eq(battle.get_watch_protector(battle.party[2]), battle.party[1])
	assert_true(battle.describe_intent(battle.enemies[0]) == "", "intent hidden until revealed")
	battle.enemies[0].revealed = true
	battle.enemies[0].plan = {"ability": null, "target": battle.party[2]}
	assert_true(battle.describe_intent(battle.enemies[0]).ends_with("(Alex steps in)"), "shows who'll take it")


func test_made_in_queens_does_not_need_the_watch() -> void:
	var sergio: CharacterState = _member(SERGIO)
	var kit_data := sergio.data.kit as SergioKitData
	kit_data.start_marks = kit_data.marks_needed
	var battle := _battle([sergio] as Array[CharacterState], [_foe(999)] as Array[CharacterState])
	_turn_of(battle, battle.party[0])
	assert_eq(battle.why_no_ultimate(), "", "ready without the watch")


# ---- menus ----------------------------------------------------------------

func test_lab_loadouts_extra_piece_and_watch() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.party_on = [true, true, true, true] as Array[bool]
	lab.loadout_pick = [1, 1, 1, 1] as Array[int]
	lab.watch_on = 2
	var pieces: Array[EquipmentData] = lab.get_piece_options(3)
	lab.piece_pick[3] = pieces.find(EquipmentCatalog.find(&"tinas_first_responder_badge")) + 1
	assert_true(lab.find_row("loadout", 3) >= 0 and lab.find_row("watch") >= 0 and lab.find_row("piece", 0) >= 0)
	var combat: CombatScene = lab.start_fight()
	var party: Party = lab.last_party
	assert_eq(party.get_wearer(EquipmentCatalog.find(&"ettores_watch")), party.members[1], "Alex wears the watch")
	assert_eq(party.members[2].get_equipped(EquipmentData.Slot.HEADGEAR).display_name, "Durag")
	assert_eq(party.members[3].get_equipped(EquipmentData.Slot.ACCESSORY_2), EquipmentCatalog.find(&"tinas_first_responder_badge"))
	assert_true(not pieces.has(EquipmentCatalog.find(&"darius_first_chain")), "Tina's list has only what she can wear")
	assert_true(not party.members[1].get_passives().is_empty(), "Alex's passives go into the fight")
	assert_true(combat != null)
	lab.free()


func test_item_menu_slot_list_and_comparison() -> void:
	GameState.reset()
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	GameState.party.acquire(_item("white_uptowns"))
	GameState.party.acquire(_item("ettores_watch"))
	menu.open()
	menu._on_pick((menu._rows as Array).find("items"))
	assert_true(menu._footer.text.contains("SPD"), "first item is the sneakers: comparison shows SPD")
	menu._back()
	menu._on_pick((menu._rows as Array).find("equipment"))
	var options: PackedStringArray = menu.get_options()
	assert_true(options.has("Footwear: -") and options.has("Holster: -"), "all eight slots")
	var row: int = options.find("Footwear: -")
	menu._on_pick(row)
	assert_eq(menu.mode, ItemMenu.Mode.SLOT)
	assert_true(menu.get_options()[0].begins_with("White Uptowns"))
	menu._select(0)
	assert_true(menu._footer.text.contains("SPD"), "comparison for the highlighted piece")
	menu._on_pick(0)
	assert_eq(GameState.player.get_equipped(EquipmentData.Slot.FOOTWEAR), _item("white_uptowns"))
	assert_eq(menu.mode, ItemMenu.Mode.EQUIP, "back on the slots")
	assert_eq(menu.get_selected(), row, "on the slot that changed")
	menu.free()
	GameState.reset()
