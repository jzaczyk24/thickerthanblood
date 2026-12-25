extends TestCase
## The Valuables economy (docs/QUEENS_DEEP_CUTS.md, "Electronics", "Fell
## Off a Truck"; ADR 0018): the catalog, resale with Darius's bonus, Sell All,
## buyers and shop templates, persistent loot, drops, theft and rewards,
## and Sergio's stereo, which never sells.

## Plain names until James picks fictional brands.
const GENERIC_SHOP_NAMES: PackedStringArray = ["Bodega", "Clothing & Gear", "Salumeria", "Electronics Shop",
		"Jewelry Store", "Pawnshop", "Sneaker Store", "Sporting Goods", "Darius's Storefront"]
const CATALOG: String = "res://docs/data/valuables.json"
const DIR: String = "res://data/valuables/"
const STEREO: ItemData = preload("res://data/keepsakes/secondhand_stereo.tres")
const PAWNSHOP: ShopData = preload("res://data/shops/templates/pawnshop.tres")
const ELECTRONICS: ShopData = preload("res://data/shops/templates/electronics.tres")
const STOREFRONT: ShopData = preload("res://data/shops/templates/darius_storefront.tres")
const JEWELRY: ShopData = preload("res://data/shops/templates/jewelry.tres")
const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _v(id_: String) -> ValuableData:
	return load(DIR + id_ + ".tres") as ValuableData


func _add_darius() -> void:
	GameState.party.add_member(CharacterState.new(load("res://data/characters/darius.tres")))


func _catalog() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(CATALOG))


# ---- catalog ----------------------------------------------------------------------

func test_all_18_items_match_the_catalog() -> void:
	var entries: Array = _catalog()
	assert_eq(entries.size(), 18)
	for entry: Dictionary in entries:
		var item: ValuableData = _v(entry["id"])
		assert_true(item != null, "%s exists" % entry["id"])
		if item == null:
			continue
		assert_eq(item.display_name, entry["name"])
		assert_eq(item.base_usd, int(entry["base_usd"]))
		assert_eq(item.price, int(entry["base_usd"]) * 100)
		assert_eq(String(item.rarity), entry["rarity"])
		assert_eq(item.description, entry.get("description", ""), "%s description verbatim" % entry["id"])
	assert_eq(DirAccess.get_files_at(DIR).size(), 18, "no extras")


func test_valuables_do_nothing_but_sell() -> void:
	var player := CharacterState.new(load("res://data/characters/player.tres"))
	for entry: Dictionary in _catalog():
		var item: ValuableData = _v(entry["id"])
		assert_true(not (item as Object) is EquipmentData and not item.usable_in_combat, "%s not combat or gear" % item.id)
		assert_true(not item.would_help(player) and not item.use_on(player))
	GameState.inventory.add(_v("cd_player"))
	assert_true(not GameState.inventory.use(_v("cd_player"), GameState.player), "can't be used")
	assert_eq(GameState.inventory.get_non_valuables().size(), 0, "own category")
	assert_eq(GameState.inventory.get_valuables().size(), 1)


func test_combat_item_list_excludes_valuables() -> void:
	GameState.inventory.add(_v("titanium_laptop"))
	GameState.inventory.add(load("res://data/items/pizza_slice.tres"))
	var usable: Array[ItemData] = GameState.inventory.get_items().filter(
			func(i: ItemData) -> bool: return i.usable_in_combat)
	assert_eq(usable.size(), 1)
	assert_true(not usable.has(_v("titanium_laptop")))


# ---- resale -----------------------------------------------------------------------

func test_documented_example_stranger_and_family() -> void:
	var basket: Dictionary = {_v("titanium_laptop"): 1, _v("broken_titanium_laptop"): 1}
	var p: Progression = GameState.progression
	assert_eq(Resale.quote(basket, Resale.bonus_percent(p, STOREFRONT))["total"], 157500, "$1,575 at Stranger")
	p.set_rank(&"sergio_darius", 4)
	var q: Dictionary = Resale.quote(basket, Resale.bonus_percent(p, STOREFRONT))
	assert_eq(q["base"], 157500)
	assert_eq(q["bonus"], 78700, "bonus rounded down to whole dollars once")
	assert_eq(q["total"], 236200, "$2,362 at Family")


func test_tier_bonuses() -> void:
	var p: Progression = GameState.progression
	var expected: Array[int] = [0, 10, 20, 30, 50]
	for rank: int in 5:
		p.set_rank(&"sergio_darius", rank)
		assert_eq(Resale.tier(p), rank)
		assert_eq(Resale.bonus_percent(p, STOREFRONT), expected[rank], Resale.TIERS[rank])
	assert_eq(Resale.bonus_percent(p, PAWNSHOP), 30, "Family's 50% only through Darius's network")


func test_bonus_rounds_once_on_the_basket() -> void:
	# 3 x $5 at 10%: per item would be $0 each; once on the basket, $1.
	var q: Dictionary = Resale.quote({_v("disposable_camera"): 3}, 10)
	assert_eq(q["bonus"], 100)
	assert_eq(q["total"], 1600)


func test_sell_all_skips_rewinder_keepsakes_and_gear() -> void:
	var bag: Inventory = GameState.inventory
	bag.add(_v("car_stereo"))
	bag.add(_v("minidisc"), 12)
	bag.add(_v("dvd_rewinder"))
	bag.add(STEREO)
	bag.add(load("res://data/equipment/lucky_chain.tres"))
	var basket: Dictionary = Resale.sell_all_basket(bag, PAWNSHOP)
	assert_eq(basket.size(), 2)
	assert_eq(basket.get(_v("minidisc")), 12, "every player counts")
	var q: Dictionary = Resale.sell(basket, PAWNSHOP, GameState)
	assert_eq(q["total"], (100 + 85 * 12) * 100)
	assert_true(not bag.has(_v("car_stereo")), "Car Stereo sold")
	assert_true(bag.has(STEREO), "the Secondhand Stereo stays put")
	assert_true(bag.has(_v("dvd_rewinder")), "Rewinder kept")
	assert_true(bag.has(load("res://data/equipment/lucky_chain.tres")), "gear untouched")


func test_stereo_can_never_be_sold_or_thrown_out() -> void:
	var bag: Inventory = GameState.inventory
	bag.add(STEREO)
	assert_true(STEREO.keepsake and not (STEREO as Object) is ValuableData, "separate from electronics")
	assert_true(bag.why_unsellable(STEREO) != "")
	assert_eq(bag.sell(STEREO), -1)
	assert_true(not bag.discard(STEREO))
	assert_eq(Resale.sell({STEREO: 1}, PAWNSHOP, GameState), {}, "no buyer takes it")
	assert_true(bag.has(STEREO))


func test_quest_goods_never_sell() -> void:
	var envelope := ValuableData.new()
	envelope.id = &"test_quest_cash"
	envelope.display_name = "Test"
	envelope.base_usd = 50
	envelope.quest_item = true
	GameState.inventory.add(envelope)
	assert_true(Resale.sell_all_basket(GameState.inventory, PAWNSHOP).is_empty())


func test_rewinder_goes_only_when_discarded() -> void:
	GameState.inventory.add(_v("dvd_rewinder"))
	assert_true(GameState.inventory.discard(_v("dvd_rewinder")))
	assert_true(not GameState.inventory.has(_v("dvd_rewinder")))


func test_buyers_and_non_buyers() -> void:
	var laptop: ValuableData = _v("titanium_laptop")
	assert_true(Resale.buys(PAWNSHOP, laptop) and Resale.buys(ELECTRONICS, laptop) and Resale.buys(STOREFRONT, laptop))
	assert_true(not Resale.buys(JEWELRY, laptop))
	GameState.inventory.add(laptop)
	assert_eq(Resale.sell({laptop: 1}, JEWELRY, GameState), {}, "jeweler won't take it")
	assert_true(GameState.inventory.has(laptop))


func test_shop_templates() -> void:
	for t: String in ["sporting_goods", "sneakers", "jewelry", "electronics", "pawnshop", "darius_storefront"]:
		var shop: ShopData = load("res://data/shops/templates/%s.tres" % t)
		assert_true(shop != null and not shop.stock.is_empty(), t)
		assert_eq(String(shop.template), t)
		assert_true(shop.display_name in GENERIC_SHOP_NAMES, "%s has no real brand: %s" % [t, shop.display_name])
	var sporting: ShopData = load("res://data/shops/templates/sporting_goods.tres")
	for item: ItemData in sporting.stock:
		assert_true(not "/grails/" in item.resource_path, "no grails in %s" % item.id)
	assert_true(STOREFRONT.wholesale_network and STOREFRONT.requires_flag == &"darius_storefront_open")


func test_storefront_needs_its_flag() -> void:
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(STOREFRONT)
	assert_true(not menu.is_open_now())
	assert_eq(menu.get_options(), PackedStringArray(["Leave"]))
	GameState.set_flag(&"darius_storefront_open")
	menu.open(STOREFRONT)
	assert_true(menu.is_open_now() and menu.get_options().size() > 1)


func test_shop_menu_confirmation_breakdown() -> void:
	GameState.progression.set_rank(&"sergio_darius", 4)
	GameState.set_flag(&"darius_storefront_open")
	GameState.inventory.add(_v("titanium_laptop"))
	GameState.inventory.add(_v("broken_titanium_laptop"))
	GameState.inventory.add(STEREO)
	var money: int = GameState.money
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(STOREFRONT)
	menu.show_sell()
	assert_true(menu.get_options()[0].begins_with("Sell All Valuables   (2)"))
	menu._on_pick(0)
	var text: String = menu.get_breakdown()
	assert_true("Base value $1575.00" in text, text)
	assert_true("Darius's bonus (Family, 50%) $787.00" in text, text)
	assert_true("Total $2362.00" in text, text)
	assert_eq(GameState.money, money, "nothing sold before confirming")
	menu._on_pick(0)
	assert_eq(GameState.money, money + 236200)
	assert_true(GameState.inventory.has(STEREO))
	assert_eq(GameState.inventory.get_valuables().size(), 0)


func test_shop_menu_cancel_keeps_everything() -> void:
	GameState.inventory.add(_v("car_stereo"))
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(PAWNSHOP)
	menu.show_sell()
	menu._on_pick(0)
	menu._on_pick(1)
	assert_true(GameState.inventory.has(_v("car_stereo")))


# ---- loot -------------------------------------------------------------------------

func test_award_loot_once_across_reloads() -> void:
	var items: Array[ItemData] = [_v("sealed_console")]
	assert_eq(GameState.award_loot(&"test_box", items).size(), 1)
	assert_eq(GameState.award_loot(&"test_box", items).size(), 0, "second visit")
	var saved: Dictionary = GameState.get_flags().duplicate()
	GameState.reset()
	for flag: StringName in saved:
		GameState.set_flag(flag, saved[flag])
	assert_eq(GameState.award_loot(&"test_box", items).size(), 0, "after a reload")
	assert_true(GameState.is_looted(&"test_box"))


func _box(contents: Array[ItemData], counts: Array[int] = []) -> LootContainer:
	var box := LootContainer.new()
	box.loot_id = &"test_truck"
	box.contents = contents
	box.counts = counts
	box.is_truck = true
	box.present_override = [&"sergio"]
	return box


func test_truck_box_counts_and_empties() -> void:
	var box := _box([_v("minidisc")] as Array[ItemData], [12] as Array[int])
	var found: PackedStringArray = box.interact()
	assert_eq(found, PackedStringArray(["Found MiniDisc Player x12."]))
	assert_eq(GameState.inventory.get_count(_v("minidisc")), 12)
	assert_true(box.is_empty())
	assert_eq(box.interact().size(), 0)
	var again := _box([_v("minidisc")] as Array[ItemData], [12] as Array[int])
	assert_true(again.is_empty(), "a new node for the same box, after a transition")
	assert_eq(GameState.inventory.get_count(_v("minidisc")), 12)


func test_darius_previews_first() -> void:
	var box := _box([_v("car_stereo")] as Array[ItemData])
	box.present_override = [&"sergio", &"darius"]
	assert_eq(box.interact().size(), 0)
	assert_true("Car Stereo" in box.last_notes[0])
	assert_true(not GameState.inventory.has(_v("car_stereo")))
	assert_eq(box.interact().size(), 1)
	assert_true(GameState.inventory.has(_v("car_stereo")))


func test_truck_banter_once_with_darius_and_alex() -> void:
	var box := _box([_v("car_stereo")] as Array[ItemData])
	box.present_override = [&"sergio", &"darius", &"alex"]
	box.interact()
	box.interact()
	assert_true(box.last_lines.begins_with("ALEX: Did you just steal that?\nDARIUS: Fell off a truck."))


func test_distefano_truck_with_alex() -> void:
	var box := _box([_v("car_stereo")] as Array[ItemData])
	box.owner_family = &"distefano"
	box.present_override = [&"sergio", &"alex"]
	assert_eq(box.interact().size(), 0)
	assert_eq(box.last_lines, "ALEX: That’s ours.\nSERGIO: Oh.\nALEX: Put it back.\n")
	assert_true(GameState.is_flag_set(&"achievement_embezzlement"))
	assert_true(not GameState.inventory.has(_v("car_stereo")) and not box.is_empty(), "the box stays")
	box.present_override = [&"sergio"]
	assert_eq(box.interact().size(), 1, "without Alex it's just a truck")


func test_excluded_never_loots() -> void:
	var box := _box([_v("car_stereo")] as Array[ItemData])
	box.excluded = true
	assert_eq(box.interact().size(), 0)
	assert_true(not GameState.inventory.has(_v("car_stereo")))


func test_confrontation_after_looting() -> void:
	var box := _box([_v("car_stereo")] as Array[ItemData])
	box.confrontation = EncounterData.new()
	box.confrontation_chance = 100
	box.interact()
	assert_true(GameState.inventory.has(_v("car_stereo")), "loot kept")


func test_container_in_scene_labels_empty() -> void:
	var box: LootContainer = (load("res://src/world/props/loot_container.tscn") as PackedScene).instantiate()
	box.loot_id = &"test_crate"
	box.contents = [_v("clock_radio")] as Array[ItemData]
	box.present_override = [&"sergio"]
	scratch.add_child(box)
	assert_true(box.is_interactive())
	box.interact()
	assert_true(box.label_text.ends_with("(empty)"))


# ---- other sources ----------------------------------------------------------------

func test_enemy_drops_once_per_encounter() -> void:
	var foe := CharacterData.new()
	foe.id = &"test_dropper"
	var drops: Array[ItemData] = [_v("cordless_phone")]
	foe.drops = drops
	var fight := EncounterData.new()
	fight.id = &"test_drop_fight"
	var foes: Array[CharacterData] = [foe]
	fight.enemies = foes
	for i: int in 2:
		GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
		GameState.finish_encounter(true)
	assert_eq(GameState.inventory.get_count(_v("cordless_phone")), 1)


func test_theft_takes_a_valuable() -> void:
	var foe_data := CharacterData.new()
	foe_data.display_name = "Mark"
	foe_data.base_stats = StatBlock.make(900, 100, 5, 0, 1, 10, 0)
	foe_data.steal_item = _v("portable_dvd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2002
	var darius := CharacterState.new(load("res://data/characters/darius.tres"))
	var battle := Battle.new(darius, [CharacterState.new(foe_data)] as Array[CharacterState], GameState.inventory, rng)
	battle.start()
	for i: int in 20:
		if battle.get_current_actor() == battle.party[0]:
			break
		battle.run_enemy_turn()
	var lift: BattleAction = battle.use_skill(load("res://data/abilities/darius/five_finger_discount.tres"), battle.enemies[0])
	assert_eq(lift.hits[0].stolen, _v("portable_dvd"))
	assert_eq(GameState.inventory.get_valuables().size(), 1)


func test_tournament_and_side_story_rewards() -> void:
	assert_true(GameState.progression_event(&"prize_tournament_placeholder").size() > 0)
	assert_true(GameState.inventory.has(_v("sealed_console")))
	assert_eq(GameState.progression_event(&"prize_tournament_placeholder").size(), 0, "once")
	assert_eq(GameState.inventory.get_count(_v("sealed_console")), 1)
	GameState.progression_event(&"reward_side_story_placeholder")
	assert_true(GameState.inventory.has(_v("digital_camera")))


# ---- item menu --------------------------------------------------------------------

func test_item_menu_valuables_category() -> void:
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	GameState.inventory.add(_v("cd_player"))
	GameState.inventory.add(STEREO)
	menu.open()
	menu._on_pick((menu._rows as Array).find("items"))
	var items: PackedStringArray = menu.get_options()
	assert_true(items[0].begins_with("Secondhand Stereo") and "(keepsake)" in items[0])
	assert_true(not items[0].begins_with("Portable CD Player"), "not with the items")
	menu._back()
	var row: int = Array(menu.get_options()).find("Valuables (1)")
	assert_true(row > 0, "Valuables row")
	menu._on_pick(row)
	assert_eq(menu.mode, ItemMenu.Mode.VALUABLES)
	assert_true(menu.get_options()[0].begins_with("Portable CD Player   x1   $25   Common"))
	assert_true("Forty seconds of anti-skip protection." in menu._footer.text)
	menu._on_pick(0)
	assert_true(GameState.inventory.has(_v("cd_player")), "first pick only asks")
	menu._on_pick(0)
	assert_true(not GameState.inventory.has(_v("cd_player")), "second pick discards")


func test_broken_laptop_with_darius_once() -> void:
	_add_darius()
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	GameState.inventory.add(_v("broken_titanium_laptop"))
	menu.open()
	menu.show_valuables()
	assert_eq(menu.last_lines, "DARIUS: Why’s the screen pointing the other way?\nSERGIO: Convertible.\nDARIUS: Motherfucker.\n")
	assert_true(GameState.is_flag_set(ItemMenu.LAPTOP_FLAG))
	assert_true(DialogueScript.parse("== start\n" + menu.last_lines).is_valid())
