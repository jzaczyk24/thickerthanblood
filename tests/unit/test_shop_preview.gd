extends TestCase
## Buying previews, scrolling and the free fragrance tester in Corpodega.


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func test_shop_preview_follows_the_cursor_and_keeps_passives_and_flavor() -> void:
	var shop := ShopData.new()
	shop.display_name = "Marlowe’s"
	for i: int in 15:
		shop.stock.append(load("res://data/items/sandwich.tres"))
	var phone: EquipmentData = load("res://data/equipment/accessories/spring_110.tres")
	shop.stock.append(phone)
	shop.stock.append(load("res://data/equipment/accessories/swiss_automatic.tres"))
	shop.stock_levels[&"swiss_automatic"] = 10
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(shop)
	menu._select(15)
	await tree.process_frame
	await tree.process_frame
	assert_true(menu.get_visible_rows().has(15))
	assert_true(menu._title.text.contains(ShopData.format_money(GameState.money)))
	assert_true(menu._title.text.contains("Next stock Lv 10"))
	assert_eq(menu.get_options()[16], "Sell")
	assert_true(menu.get_options()[15].contains(ShopData.format_money(phone.price)))
	var preview: String = menu.get_breakdown()
	assert_true(preview.contains(phone.description))
	assert_true(preview.contains("Only Darius"))
	for passive: PassiveData in phone.passives:
		assert_true(preview.contains(passive.description))
	var panel: Control = menu.get_node("Panel")
	assert_true(Rect2(Vector2.ZERO, ListMenu.SCREEN).encloses(panel.get_global_rect()))
	assert_eq(menu._footer.max_lines_visible, -1)
	await _press(&"move_down")
	assert_eq(menu.get_breakdown(), "")
	await _press(&"interact")
	assert_eq(menu.get_options()[-1], "Back")
	assert_true(not menu.get_breakdown().contains(phone.description))


func test_test_spray_gets_a_glare_without_spending_or_buying() -> void:
	var scent := ItemData.new()
	scent.id = &"tester"
	scent.fragrance = PassiveData.new()
	scent.price = 100
	var shop := ShopData.new()
	shop.id = &"bodega"
	shop.stock = [scent]
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(shop)
	await physics_frames(2)
	var cash: int = GameState.money
	var cat: TextureRect = menu.get_node("BodegaCat")
	assert_true(cat.visible and menu.get_breakdown().contains("Test spray"))
	await _press(&"menu_prev")
	assert_eq(cat.texture, ShopMenu.CAT_GLARE)
	assert_eq(GameState.money, cash)
	assert_eq(GameState.inventory.get_count(scent), 0)
	assert_true(GameState.player.scent == null)
	await _press(&"interact")
	assert_eq(GameState.money, cash - scent.price)
	assert_eq(GameState.inventory.get_count(scent), 1)
	await _press(&"move_down")
	assert_true(not cat.visible)
