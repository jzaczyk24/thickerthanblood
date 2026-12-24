extends TestCase
## Task 14 (pizzeria): buying a slice and eating it from the item menu.

const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const PIZZERIA_SHOP: ShopData = preload("res://data/shops/pizzeria.tres")
const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"

var game: GameStateNode


func before_each() -> void:
	game = GameStateNode.new()
	scratch.add_child(game)


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func test_buying_deducts_money_and_adds_the_item() -> void:
	var price: int = PIZZERIA_SHOP.price_of(SLICE)
	assert_true(PIZZERIA_SHOP.buy(SLICE, game), "bought")
	assert_eq(game.money, GameStateNode.STARTING_MONEY - price)
	assert_eq(game.inventory.get_count(SLICE), 1)


func test_cannot_buy_without_enough_money() -> void:
	game.spend_money(game.money - 1)
	assert_true(not PIZZERIA_SHOP.buy(SLICE, game), "refused")
	assert_eq(game.money, 1, "money unchanged")
	assert_eq(game.inventory.get_count(SLICE), 0, "nothing added")


func test_cannot_buy_what_isnt_sold() -> void:
	var other := ItemData.new()
	other.id = &"other"
	other.price = 1
	assert_true(not PIZZERIA_SHOP.buy(other, game))


func test_price_override() -> void:
	var shop := ShopData.new()
	shop.stock = [SLICE]
	shop.price_overrides = {&"pizza_slice": 99}
	assert_eq(shop.price_of(SLICE), 99)


func test_format_money() -> void:
	assert_eq(ShopData.format_money(150), "$1.50")
	assert_eq(ShopData.format_money(2005), "$20.05")


func test_every_shop_resource_is_valid() -> void:
	for file: String in DirAccess.get_files_at("res://data/shops/"):
		if not file.ends_with(".tres"):
			continue
		var shop: ShopData = load("res://data/shops/" + file) as ShopData
		assert_true(shop != null and not shop.stock.is_empty(), "%s sells something" % file)
		for item: ItemData in shop.stock:
			assert_true(item != null, "%s stock loads" % file)


func test_shop_menu_buy_and_leave() -> void:
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	var menu := ShopMenu.new()
	menu.player = player
	scratch.add_child(menu)
	menu.open(PIZZERIA_SHOP)
	await physics_frames(2)
	assert_true(menu.is_open() and not player.controls_enabled, "open, player locked")
	await _press(&"interact")
	assert_eq(GameState.inventory.get_count(SLICE), 1, "bought one")
	await _press(&"interact")
	assert_eq(GameState.inventory.get_count(SLICE), 2, "bought another")
	await _press(&"move_up")  # wraps to Leave, the last row
	await _press(&"interact")
	assert_true(not menu.is_open(), "Leave closes it")
	assert_true(player.controls_enabled, "player free")


func test_shop_menu_says_when_money_runs_out() -> void:
	GameState.spend_money(GameState.money)
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(PIZZERIA_SHOP)
	await physics_frames(2)
	await _press(&"interact")
	assert_eq(menu.get_message(), "Not enough money.")
	assert_eq(GameState.inventory.get_count(SLICE), 0)


func test_cancel_closes_shop() -> void:
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(PIZZERIA_SHOP)
	await physics_frames(2)
	await _press(&"cancel")
	assert_true(not menu.is_open())


func test_item_menu_opens_and_eats() -> void:
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	GameState.inventory.add(SLICE)
	GameState.player.take_damage(40)
	var before: int = GameState.player.health
	await physics_frames(2)
	await _press(&"menu_open")
	assert_true(menu.is_open(), "menu_open opens it")
	await _press(&"interact")  # Items
	assert_eq(menu.mode, ItemMenu.Mode.ITEMS)
	await _press(&"interact")
	assert_eq(GameState.player.health, before + SLICE.restore_health, "healed")
	assert_eq(GameState.inventory.get_count(SLICE), 0, "eaten")
	await _press(&"cancel")
	assert_eq(menu.mode, ItemMenu.Mode.MAIN, "cancel backs out of the items")
	await _press(&"cancel")
	assert_true(not menu.is_open(), "cancel closes")


func test_item_menu_does_not_open_during_dialogue() -> void:
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	player.lock_controls(&"dialogue")
	await _press(&"menu_open")
	assert_true(not menu.is_open())


func test_full_pizzeria_loop_buy_and_eat() -> void:
	GameState.set_location(PIZZERIA, &"entrance")
	tree.change_scene_to_file(PIZZERIA)
	for i: int in 10:
		await tree.process_frame
	var level: Level = tree.current_scene
	level.dialogue_box.reveal_speed = 0.0
	# A new game starts at full HP, so hurt him first: eating has to show.
	GameState.player.take_damage(40)
	var start_health: int = GameState.player.health
	Input.action_press(&"move_up")
	await physics_frames(90)
	Input.action_release(&"move_up")
	await physics_frames(2)
	# Talk, through both lines, pick "buy a slice".
	for i: int in 4:
		await _press(&"interact")
	await physics_frames(3)
	assert_true(level.shop_menu.is_open(), "shop opened after the conversation")
	await _press(&"interact")
	assert_eq(GameState.inventory.get_count(SLICE), 1, "bought a slice")
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY - PIZZERIA_SHOP.price_of(SLICE), "paid")
	await _press(&"cancel")
	await physics_frames(2)
	assert_true(level.player.controls_enabled, "free to move after leaving the shop")
	await _press(&"menu_open")
	assert_true(level.item_menu.is_open(), "item menu")
	await _press(&"interact")  # Items
	await _press(&"interact")  # the slice
	if level.item_menu.mode == ItemMenu.Mode.PICK:
		await _press(&"interact")  # on Sergio
	assert_eq(GameState.player.health, start_health + SLICE.restore_health, "recovered HP")


func test_pizzeria_sells_drinks() -> void:
	var drinks: Array[ItemData] = []
	for item: ItemData in PIZZERIA_SHOP.stock:
		if item.is_drink:
			drinks.append(item)
	var names: Array[String] = []
	for drink: ItemData in drinks:
		names.append(drink.display_name)
	for wanted: String in ["Spark Cola", "Spark Orange", "Diet Spark", "Spark Citrus",
			"Chillsteep Lemon", "Chillsteep Peach", "Chillsteep Raspberry", "Turbolixr"]:
		assert_true(names.has(wanted), "sells %s" % wanted)
