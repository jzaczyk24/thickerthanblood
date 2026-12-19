extends TestCase
## Task 12: equipment slots and stat modifiers.

const PLAYER_DATA: CharacterData = preload("res://data/characters/player.tres")

var state: CharacterState


func before_each() -> void:
	state = CharacterState.new(PLAYER_DATA)


func _gear(kind: EquipmentData.Kind, attack: int = 0, defense: int = 0, max_health: int = 0) -> EquipmentData:
	var item := EquipmentData.new()
	item.id = StringName("test_%d_%d_%d_%d" % [kind, attack, defense, max_health])
	item.display_name = "Test gear"
	item.kind = kind
	item.modifiers = StatBlock.new()
	item.modifiers.attack = attack
	item.modifiers.defense = defense
	item.modifiers.max_health = max_health
	return item


func test_stats_without_gear_are_the_base_stats() -> void:
	var stats: StatBlock = state.get_stats()
	assert_eq(stats.attack, PLAYER_DATA.base_stats.attack)
	assert_eq(stats.defense, PLAYER_DATA.base_stats.defense)
	for value: int in EquipmentData.Slot.values():
		assert_eq(state.get_equipped(value as EquipmentData.Slot), null, "slot %d empty" % value)


func test_each_slot_adds_its_modifiers() -> void:
	state.equip(_gear(EquipmentData.Kind.TOP, 0, 3))
	state.equip(_gear(EquipmentData.Kind.WEAPON, 4))
	state.equip(_gear(EquipmentData.Kind.ACCESSORY, 1, 1, 10))
	var stats: StatBlock = state.get_stats()
	assert_eq(stats.attack, PLAYER_DATA.base_stats.attack + 5)
	assert_eq(stats.defense, PLAYER_DATA.base_stats.defense + 4)
	assert_eq(stats.max_health, PLAYER_DATA.base_stats.max_health + 10)


func test_equipping_replaces_and_returns_the_old_item() -> void:
	var old: EquipmentData = _gear(EquipmentData.Kind.TOP, 0, 1)
	var better: EquipmentData = _gear(EquipmentData.Kind.TOP, 0, 5)
	assert_eq(state.equip(old), null)
	assert_eq(state.equip(better), old, "old clothing comes back")
	assert_eq(state.get_stats().defense, PLAYER_DATA.base_stats.defense + 5)


func test_unequip_restores_base_stats_and_clamps_health() -> void:
	var vest: EquipmentData = _gear(EquipmentData.Kind.ACCESSORY, 0, 0, 20)
	state.equip(vest)
	state.heal(100)
	assert_eq(state.health, PLAYER_DATA.base_stats.max_health + 20, "healed into the bonus")
	assert_eq(state.unequip(EquipmentData.Slot.ACCESSORY_1), vest)
	assert_eq(state.health, PLAYER_DATA.base_stats.max_health, "health clamped to the new maximum")
	assert_eq(state.unequip(EquipmentData.Slot.ACCESSORY_1), null, "nothing left to take off")


func test_equipment_is_not_eaten() -> void:
	var gear: EquipmentData = _gear(EquipmentData.Kind.WEAPON, 2)
	var bag := Inventory.new()
	bag.add(gear)
	state.take_damage(10)
	assert_true(not bag.use(gear, state), "can't use gear like food")
	assert_eq(bag.get_count(gear), 1)
	assert_true(not gear.usable_in_combat)


func test_inventory_equip_swaps_through_the_bag() -> void:
	var bag := Inventory.new()
	var old: EquipmentData = _gear(EquipmentData.Kind.TOP, 0, 1)
	var better: EquipmentData = _gear(EquipmentData.Kind.TOP, 0, 5)
	bag.add(old)
	bag.add(better)
	assert_true(bag.equip(old, state))
	assert_eq(bag.get_count(old), 0, "worn, not carried")
	assert_true(bag.equip(better, state))
	assert_eq(bag.get_count(old), 1, "old clothing back in the bag")
	assert_eq(state.get_equipped(EquipmentData.Slot.TOP), better)
	assert_true(not bag.equip(better, state), "can't equip what isn't carried")
	assert_true(bag.unequip(EquipmentData.Slot.TOP, state))
	assert_eq(bag.get_count(better), 1)


func test_shops_sell_equipment_like_items() -> void:
	var game := GameStateNode.new()
	scratch.add_child(game)
	var gear: EquipmentData = _gear(EquipmentData.Kind.WEAPON, 2)
	gear.price = 500
	var shop := ShopData.new()
	shop.stock = [gear]
	assert_true(shop.buy(gear, game))
	assert_eq(game.inventory.get_count(gear), 1)
	assert_eq(game.money, GameStateNode.STARTING_MONEY - 500)


func test_describe_modifiers() -> void:
	assert_eq(_gear(EquipmentData.Kind.WEAPON, 3, -1).describe_modifiers(), "STR +3, VIT -1")
	assert_eq(EquipmentData.slot_name(EquipmentData.Slot.ACCESSORY_2), "Accessory 2")
	assert_eq(EquipmentData.kind_name(EquipmentData.Kind.HEADGEAR), "Headgear")


func test_every_data_resource_loads() -> void:
	var dirs: Array[String] = ["res://data/"]
	var count: int = 0
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			dirs.append(dir + sub + "/")
		for file: String in DirAccess.get_files_at(dir):
			if file.ends_with(".tres"):
				assert_true(load(dir + file) != null, dir + file + " loads")
				count += 1
	assert_true(count > 10, "found the data")
