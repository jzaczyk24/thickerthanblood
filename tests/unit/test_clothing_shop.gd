extends TestCase
## The clothing and gear shop at the Jumbo 99 Cent spot (James, 2026-12-17):
## buy better clothing, put it on, and the stats in the menu go up.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const SHOP_LEVEL: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
const SHOP: ShopData = preload("res://data/shops/clothing_shop.tres")
const JACKET: EquipmentData = preload("res://data/equipment/leather_jacket.tres")


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _go_to(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


func _await_scene(path: String) -> Level:
	for i: int in 30:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _walk(action: StringName, frames: int) -> void:
	var scene: Node = tree.current_scene
	Input.action_press(action)
	for i: int in frames:
		await tree.physics_frame
		if tree.current_scene != scene:
			break
	Input.action_release(action)


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func test_walking_into_the_east_wall_door_goes_inside() -> void:
	var street: Level = await _go_to(STREET, &"clothing_shop_front")
	var door: Door = street.get_node("World/ClothingShopDoor")
	assert_eq(door.target_level, SHOP_LEVEL)
	await _walk(&"move_up", 12)
	await _walk(&"move_left", 30)
	var inside: Level = await _await_scene(SHOP_LEVEL)
	assert_vec_almost_eq(inside.player.global_position, inside.find_spawn(&"entrance").global_position, 1.0, "at the entrance")


func test_walking_out_returns_to_150th_street() -> void:
	await _go_to(SHOP_LEVEL, &"entrance")
	await _walk(&"move_down", 30)
	var street: Level = await _await_scene(STREET)
	assert_vec_almost_eq(street.player.global_position, street.find_spawn(&"clothing_shop_front").global_position, 1.0, "outside the door")


func test_walking_up_the_sidewalk_past_the_door_does_not_go_inside() -> void:
	var street: Level = await _go_to(STREET, &"clothing_shop_front")
	await _walk(&"move_up", 50)
	assert_true(tree.current_scene == street, "still on the street")
	assert_true(street.player.global_position.y < 16 * 32, "walked past the door")


func test_sells_one_of_each_slot() -> void:
	var slots: Dictionary[int, bool] = {}
	for item: ItemData in SHOP.stock:
		assert_true(item is EquipmentData, "%s is gear" % item.display_name)
		slots[(item as EquipmentData).kind] = true
	assert_eq(slots.size(), 3, "tops, a weapon and an accessory")


func test_buy_better_clothing_put_it_on_and_see_the_stats() -> void:
	var level: Level = await _go_to(SHOP_LEVEL, &"entrance")
	level.dialogue_box.reveal_speed = 0.0
	var defense_before: int = GameState.player.get_stats().defense
	await _walk(&"move_up", 40)
	await _walk(&"move_left", 60)
	await _walk(&"move_up", 10)
	await physics_frames(2)
	for i: int in 4:
		await _press(&"interact")
	await physics_frames(3)
	assert_true(level.shop_menu.is_open(), "shop opened after the conversation")
	# The leather jacket is second on the list.
	await _press(&"move_down")
	await _press(&"interact")
	assert_eq(GameState.inventory.get_count(JACKET), 1, "bought the jacket")
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY - SHOP.price_of(JACKET), "paid")
	await _press(&"cancel")
	await physics_frames(2)
	await _press(&"menu_open")
	assert_true(level.item_menu.is_open(), "item menu")
	var menu: ItemMenu = level.item_menu
	await _open_command(menu, "equipment")
	assert_true(menu.get_options().has("Top: Teal hoodie"), "still in what he arrived in")
	await _press(&"cancel")
	if menu.mode == ItemMenu.Mode.PICK:
		await _press(&"cancel")
	await _open_command(menu, "items")
	await _press(&"interact")  # the jacket
	if menu.mode == ItemMenu.Mode.PICK:
		await _press(&"interact")  # on Sergio
	assert_eq(GameState.player.get_equipped(EquipmentData.Slot.TOP), JACKET, "wearing it")
	assert_eq(GameState.player.get_stats().defense, defense_before + JACKET.modifiers.defense, "defense up")
	await _press(&"cancel")
	await _open_command(menu, "equipment")
	assert_true(menu.get_options().has("Top: Leather jacket"), "menu shows it worn")
	assert_true(menu._footer.text.contains("VIT %d" % (defense_before + JACKET.modifiers.defense)), "menu shows the new stats")


## Picks command [param id]; with company, also Sergio.
func _open_command(menu: ItemMenu, id: String) -> void:
	menu._on_pick((menu._rows as Array).find(id))
	await physics_frames(2)
	if menu.mode == ItemMenu.Mode.PICK:
		await _press(&"interact")
