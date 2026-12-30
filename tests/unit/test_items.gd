extends TestCase
## Task 11: consumables and the inventory.

const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const SODA: ItemData = preload("res://data/items/spark_cola.tres")
const TEA: ItemData = preload("res://data/items/chillsteep_peach.tres")
const TURBO: ItemData = preload("res://data/items/turbolixr.tres")
const ITEM_DIR: String = "res://data/items/"

var player: CharacterState
var inventory: Inventory


func before_each() -> void:
	var stats := StatBlock.new()
	stats.max_health = 100
	stats.max_stamina = 30
	var data := CharacterData.new()
	data.base_stats = stats
	player = CharacterState.new(data)
	inventory = Inventory.new()


func test_add_and_count() -> void:
	inventory.add(SLICE)
	inventory.add(SLICE, 2)
	assert_eq(inventory.get_count(SLICE), 3)
	assert_eq(inventory.get_items(), [SLICE] as Array[ItemData], "one stack")


func test_remove() -> void:
	inventory.add(SLICE, 2)
	assert_true(inventory.remove(SLICE))
	assert_eq(inventory.get_count(SLICE), 1)
	assert_true(inventory.remove(SLICE))
	assert_true(inventory.is_empty(), "empty stack goes away")


func test_cannot_remove_more_than_carried() -> void:
	inventory.add(SLICE)
	assert_true(not inventory.remove(SLICE, 2), "refused")
	assert_eq(inventory.get_count(SLICE), 1, "can't go below zero")


func test_using_food_heals_and_consumes_it() -> void:
	player.take_damage(40)
	player.spend_stamina(10)
	inventory.add(SLICE)
	assert_true(inventory.use(SLICE, player), "ate it")
	assert_eq(player.health, 60 + SLICE.restore_health)
	assert_eq(player.stamina, 20 + SLICE.restore_stamina)
	assert_eq(inventory.get_count(SLICE), 0, "used up")


func test_cannot_use_at_full_health_and_stamina() -> void:
	inventory.add(SLICE)
	assert_true(not inventory.use(SLICE, player), "refused")
	assert_eq(inventory.get_count(SLICE), 1, "not wasted")


func test_stamina_alone_is_reason_enough() -> void:
	player.spend_stamina(10)
	inventory.add(SODA)
	assert_true(inventory.use(SODA, player), "drunk for stamina at full health")


func test_food_restores_hp_and_drinks_restore_sp() -> void:
	assert_true(SLICE.restore_health > 0 and SLICE.restore_stamina == 0, "slice: HP only")
	for drink: ItemData in [SODA, TEA, TURBO]:
		assert_true(drink.is_drink, "%s is a drink" % drink.id)
		assert_true(drink.restore_stamina > 0 and drink.restore_health == 0, "%s: SP only" % drink.id)


func test_turbolixr_trades_hp_for_lots_of_sp() -> void:
	assert_true(TURBO.restore_stamina > 2 * TEA.restore_stamina, "a ton of SP")
	player.spend_stamina(30)
	inventory.add(TURBO)
	assert_true(inventory.use(TURBO, player))
	assert_eq(player.stamina, mini(TURBO.restore_stamina, 30), "capped at max SP")
	assert_eq(player.health, 100 - TURBO.cost_health, "costs HP")


func test_turbolixr_never_knocks_you_out() -> void:
	player.take_damage(95)
	player.spend_stamina(30)
	inventory.add(TURBO)
	assert_true(inventory.use(TURBO, player))
	assert_eq(player.health, 1, "left at 1 HP")


func test_turbolixr_refused_at_full_sp() -> void:
	inventory.add(TURBO)
	assert_true(not inventory.use(TURBO, player), "no SP to gain, so no HP lost")
	assert_eq(player.health, 100)


func test_drink_not_needed_at_full_stamina() -> void:
	player.take_damage(40)
	inventory.add(SODA)
	assert_true(not inventory.use(SODA, player), "SP is full, so it isn't wasted on HP")


func test_describe_restored() -> void:
	assert_eq(ItemData.describe_restored(30, 0), "HP +30")
	assert_eq(ItemData.describe_restored(0, 10), "SP +10")
	assert_eq(ItemData.describe_restored(5, 10), "HP +5, SP +10")
	assert_eq(ItemData.describe_restored(-15, 30), "SP +30, HP -15")
	assert_eq(SODA.get_use_verb(), "Drank")
	assert_eq(SLICE.get_use_verb(), "Ate")


func test_cannot_use_what_you_dont_have() -> void:
	player.take_damage(40)
	assert_true(not inventory.use(SLICE, player))
	assert_eq(player.health, 60)


func test_healing_does_not_overheal() -> void:
	player.take_damage(10)
	inventory.add(SLICE)
	inventory.use(SLICE, player)
	assert_eq(player.health, 100, "capped at max")


func test_changed_signal() -> void:
	var count: Array[int] = [0]
	inventory.changed.connect(func() -> void: count[0] += 1)
	inventory.add(SLICE)
	inventory.remove(SLICE)
	assert_eq(count[0], 2)


func test_every_item_resource_is_valid() -> void:
	var ids: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ITEM_DIR):
		if not file.ends_with(".tres"):
			continue
		var item: ItemData = load(ITEM_DIR + file) as ItemData
		assert_true(item != null, "%s is an ItemData" % file)
		assert_true(not String(item.id).is_empty(), "%s has an id" % file)
		assert_true(not ids.has(item.id), "%s id is unique" % file)
		ids.append(item.id)
		if item.id in [&"handgun_rounds", &"taser_cartridge"]:
			continue  # ammunition: spent by the Holster command, restores nothing
		if item.fragrance != null:
			assert_true(not item.usable_in_combat, "%s field use only" % file)
			assert_true(item.fragrance.effect != &"" and item.fragrance.amount > 0, "%s grants a bonus" % file)
		else:
			assert_true(item.restore_health > 0 or item.restore_stamina > 0 or item.revive_health > 0, "%s restores something" % file)
		assert_true(item.price >= 0, "%s price" % file)
	assert_true(ids.has(&"pizza_slice"), "the slice exists")


func test_game_state_inventory_resets() -> void:
	var game := GameStateNode.new()
	scratch.add_child(game)
	game.inventory.add(SLICE)
	game.reset()
	assert_true(game.inventory.is_empty())
