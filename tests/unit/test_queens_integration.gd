extends TestCase
## Queens Environment Integration 01: every street door goes in and comes back
## out without bouncing, with each of the four leading; rooms keep the map; a
## save made anywhere loads back there; the Gantry overlook touches no story.

const HOODS: Array[String] = ["astoria", "jackson_heights", "jamaica", "long_island_city"]
const FOUR: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]
const SAVE: String = "user://test_queens_integration.json"

var _real_save: String


func before_each() -> void:
	_real_save = SaveGame.path
	SaveGame.path = SAVE
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	SaveGame.delete()
	SaveGame.path = _real_save
	MusicManager.stop(0.0)
	GameState.reset()


func _wait_for(path: String) -> Level:
	for i: int in 300:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _four(leader: StringName) -> void:
	for id: StringName in FOUR:
		GameState.join_party(id)
	var order: Array[StringName] = FOUR.duplicate()
	order.erase(leader)
	order.push_front(leader)
	GameState.travel.custom = true
	GameState.travel.set_order(order)


func _doors(area: String) -> void:
	var street: String = WhitestoneStreet.HOOD_DIR + area + ".tscn"
	var turn: int = 0
	var names: Array[String] = []
	GameState.set_location(street, &"car")
	tree.change_scene_to_file(street)
	var outside: Level = await _wait_for(street)
	for node: Node in outside.get_node("World").get_children():
		if node is Door:
			names.append(node.name)
	assert_true(names.size() >= 5, "%s has its doors: %s" % [area, names])
	for door_name: String in names:
		var leader: StringName = FOUR[turn % FOUR.size()]
		turn += 1
		var what: String = "%s %s led by %s" % [area, door_name, leader]
		_four(leader)
		outside = await _wait_for(street)
		var door: Door = outside.get_node("World/" + door_name)
		var at: Vector2 = door.position
		var target: String = door.target_level
		outside.player.global_position = at + Vector2(0, 34)
		outside.player.reset_physics_interpolation()
		await physics_frames(4)
		Input.action_press(&"move_up")
		var room: Level = await _wait_for(target)
		Input.action_release(&"move_up")
		if room == null:
			return
		assert_eq(room.field_party.active().size(), 3, what + ": three follow in")
		assert_true(room.neighborhood_map != null or room.area_map != null, what + ": a map inside")
		# A save made inside loads back inside, on the same spot.
		var spot: Vector2 = room.player.global_position
		assert_true(SaveGame.write(SaveGame.snapshot(GameState, spot, Vector2.UP)), what)
		GameState.reset()
		assert_true(SaveGame.restore(GameState, SaveGame.read()), what + ": restores")
		tree.change_scene_to_file(GameState.level_path)
		await physics_frames(2)
		room = await _wait_for(target)
		if room == null:
			return
		assert_true(room.player.global_position.distance_to(spot) < 16.0, what + ": same spot")
		assert_eq(GameState.travel.leader(), leader, what + ": same leader")
		var room_id: int = room.get_instance_id()
		Input.action_press(&"move_down")
		for i: int in 300:
			if tree.current_scene == null or tree.current_scene.get_instance_id() != room_id:
				break
			await tree.physics_frame
		Input.action_release(&"move_down")
		outside = await _wait_for(street)
		if outside == null:
			return
		await physics_frames(20)
		assert_eq(tree.current_scene, outside, what + ": no bounce back in")
		assert_true(outside.player.global_position.distance_to(at + Vector2(0, 34)) < 24.0, what + ": out at its door")


func test_astoria_doors() -> void:
	await _doors("astoria")


func test_jackson_heights_doors() -> void:
	await _doors("jackson_heights")


func test_jamaica_doors() -> void:
	await _doors("jamaica")


func test_long_island_city_doors() -> void:
	await _doors("long_island_city")


func test_gantry_overlook_leaves_the_story_alone() -> void:
	var path := "res://src/levels/queens/gantry_plaza.tscn"
	_four(&"player")
	GameState.ensure_starting_outfits()
	var before: Dictionary = GameState.get(&"_flags").duplicate()
	GameState.set_location(path, &"entrance")
	tree.change_scene_to_file(path)
	var deck: Level = await _wait_for(path)
	if deck == null:
		return
	Input.action_press(&"move_up")
	await physics_frames(90)
	Input.action_release(&"move_up")
	assert_true(GameState.encounter == null)
	assert_eq(MusicManager.get_current_key(), &"eminent_domain")
	for flag: Variant in GameState.get(&"_flags"):
		if not before.has(flag):
			assert_true(String(flag).begins_with("hood_") or String(flag).begins_with("map_found_"),
					"story flag set: %s" % flag)


func test_every_counter_sells_from_the_floor() -> void:
	var shops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/queens_shops.json"))
	for id: String in shops:
		var path: String = "res://src/levels/queens/%s.tscn" % id
		_four(&"tina")
		GameState.set_location(path, &"entrance")
		tree.change_scene_to_file(path)
		var room: Level = await _wait_for(path)
		if room == null:
			return
		var spec: Dictionary = shops[id]
		# The counter is straight up from the floor in front of the clerk.
		room.player.global_position = Vector2(float(spec["x"]), room.player.global_position.y)
		room.player.reset_physics_interpolation()
		Input.action_press(&"move_up")
		await physics_frames(100)
		Input.action_release(&"move_up")
		await physics_frames(3)
		assert_true(room.player.try_interact(), "%s: the counter answers at %s" % [id, room.player.global_position])
		await physics_frames(3)
		assert_true(room.shop_menu.is_open(), id + ": the shop opens")
		var stock: ShopData = room.get(&"shop")
		assert_true(stock.stock.size() >= 3, id)
		for item: Resource in stock.stock:
			assert_true(item is ItemData and item.resource_path.begins_with("res://data/items/"), id + ": existing items only")
		room.shop_menu.close()
		await physics_frames(3)


## Stands the leader just under [param target] and presses Interact.
func _use(room: Level, at: Vector2) -> void:
	room.player.global_position = at + Vector2(0, 34)
	room.player.reset_physics_interpolation()
	room.player.facing = Vector2.UP
	await physics_frames(3)
	assert_true(room.player.try_interact(), "something answers at %s" % at)
	await physics_frames(2)


## Reads a conversation through, taking the first choice.
func _read(room: Level) -> void:
	for i: int in 60:
		if not room.dialogue_box.is_open():
			return
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
		await physics_frames(8)
	fail("the conversation never ended")


func _enter(path: String) -> Level:
	GameState.set_location(path, &"entrance")
	tree.change_scene_to_file(path)
	await physics_frames(2)
	return await _wait_for(path)


func test_paid_in_full_can_be_played_leading_as_darius() -> void:
	var storefront := "res://src/levels/queens/jamaica_storefront.tscn"
	var warehouse := "res://src/levels/queens/lic_warehouse.tscn"
	_four(&"darius")
	var room: Level = await _enter(storefront)
	if room == null:
		return
	var spot: Vector2 = (room.get_node("World/Darius") as Node2D).position
	assert_true(not (room.get_node("World/Darius") as Npc).visible, "only one Darius")
	await _use(room, spot)
	await _read(room)
	assert_eq(Quests.stage(&"paid_in_full"), 2, "secured")
	room = await _enter(warehouse)
	# With Darius along, a first look previews and a second takes it.
	for look: int in 2:
		await _use(room, (room.get_node("World/DariusStock") as Node2D).position)
		await _read(room)
	room = await _enter(storefront)
	await _use(room, spot)
	await _read(room)
	assert_eq(Quests.stage(&"paid_in_full"), 3, "stock handed over")
	room = await _enter(storefront)
	assert_eq(Quests.stage(&"paid_in_full"), 4, "the next morning")
	for box: StoryProp in (room.get_node("World/BoxHaul") as BoxHaul).boxes():
		await _use(room, box.position)
		await _read(room)
		await _use(room, (room.get_node("World/BoxHaul/Truck") as Node2D).position)
		await _read(room)
	assert_eq(Quests.stage(&"paid_in_full"), 5, "truck loaded")
	await _use(room, spot)
	await _read(room)
	assert_true(Quests.is_done(&"paid_in_full"), "invoice")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, room.player.global_position, Vector2.UP)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	room = await _enter(storefront)
	assert_true((room.get_node("World/ShelfGloves") as CanvasItem).is_visible_in_tree(), "gloves stay on the shelf")
