extends TestCase
## The bodega at the 7-Eleven's spot (James, 2026-12-17): its door faces the
## parking lot, the clerk sells food and drink.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"
const BODEGA_SHOP: ShopData = preload("res://data/shops/bodega.tres")
const SANDWICH: ItemData = preload("res://data/items/sandwich.tres")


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


func test_walking_down_into_the_door_from_the_lot_goes_inside() -> void:
	var street: Level = await _go_to(STREET, &"bodega_front")
	var door: Door = street.get_node("World/BodegaDoor")
	assert_eq(door.target_level, BODEGA)
	await _walk(&"move_down", 30)
	var inside: Level = await _await_scene(BODEGA)
	assert_vec_almost_eq(inside.player.global_position, inside.find_spawn(&"entrance").global_position, 1.0, "at the entrance")


func test_walking_out_returns_to_the_lot() -> void:
	await _go_to(BODEGA, &"entrance")
	await _walk(&"move_down", 30)
	var street: Level = await _await_scene(STREET)
	assert_vec_almost_eq(street.player.global_position, street.find_spawn(&"bodega_front").global_position, 1.0, "outside the door")


func test_walking_across_the_lot_past_the_door_does_not_go_inside() -> void:
	var street: Level = await _go_to(STREET, &"bodega_front")
	street.player.global_position = Vector2(9 * 32 + 16, 80 * 32 - 20)
	street.player.reset_physics_interpolation()
	await _walk(&"move_right", 80)
	assert_true(tree.current_scene == street, "still on the street")
	assert_true(street.player.global_position.x > 14 * 32, "walked past the door")


func test_bodega_sells_food_and_drink() -> void:
	var food: int = 0
	var drinks: int = 0
	for item: ItemData in BODEGA_SHOP.stock:
		if item.is_drink:
			drinks += 1
		elif item.restore_health > 0:
			food += 1
	assert_true(food >= 1, "sells food")
	assert_true(drinks >= 1, "sells drinks")


func test_buy_a_sandwich_from_the_clerk_and_eat_it() -> void:
	var level: Level = await _go_to(BODEGA, &"entrance")
	level.dialogue_box.reveal_speed = 0.0
	var start_health: int = GameState.player.health
	# Walk up past the counter's front, then left to stand in front of it.
	await _walk(&"move_up", 40)
	await _walk(&"move_left", 60)
	await _walk(&"move_up", 10)
	await physics_frames(2)
	for i: int in 4:
		await _press(&"interact")
	await physics_frames(3)
	assert_true(level.shop_menu.is_open(), "shop opened after the conversation")
	await _press(&"interact")
	assert_eq(GameState.inventory.get_count(SANDWICH), 1, "bought a sandwich")
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY - BODEGA_SHOP.price_of(SANDWICH), "paid")
	await _press(&"cancel")
	await physics_frames(2)
	await _press(&"menu_open")
	await _press(&"interact")
	assert_eq(GameState.player.health, mini(start_health + SANDWICH.restore_health, GameState.player.get_max_health()), "recovered HP")
