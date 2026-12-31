extends TestCase
## The neighborhoods outside Whitestone (ADR 0038): each approved area is
## built, keeps its street order, holds the places the docs name, can be
## walked, and the brothers' car gets there and back.

const AREAS: Array[String] = ["astoria", "flushing", "jackson_heights", "jamaica",
		"long_island_city", "malba"]
const PLACES: Dictionary = {
	"astoria": ["astoria_cafe", "astoria_stoops", "astoria_gym", "taverna_athena", "jupiter_diner", "prague_hall"],
	"flushing": ["closed_palace", "flushing_dumplings", "flushing_electronics", "flushing_club",
			"shanghai_johnnys", "kowloon_bakery", "wushu_tea", "arcade", "arcade_main", "modells", "marlowes",
			"main_street_deli", "golden_dragon_bbq", "loading_court", "lirr_crossing"],
	"jackson_heights": ["jackson_saris", "jackson_bakery", "jackson_heights_restaurant", "spice_lotus", "abuelas", "roosevelt_grocery"],
	"jamaica": ["jamaica_sneakers", "jamaica_records", "indoor_mall", "jamaica_storefront", "kingston_flame", "jamaica_grocery"],
	"long_island_city": ["gantry_plaza", "lic_warehouse", "lic_works", "vernon_jackson_diner", "tio_pepes", "distefano_office"],
	"malba": ["distefano_house"],
}


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _built() -> Array[Neighborhood]:
	var out: Array[Neighborhood] = []
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id != &"whitestone":
			out.append(hood)
	return out


func _hood(id: String) -> Neighborhood:
	for hood: Neighborhood in _built():
		if String(hood.id) == id:
			return hood
	return null


func _wait_for(path: String) -> Node:
	for i: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _street(id: String) -> String:
	return WhitestoneStreet.HOOD_DIR + id + ".tscn"


func test_every_approved_area_is_built_with_its_named_places() -> void:
	var ids: Array[String] = []
	for hood: Neighborhood in _built():
		var id := String(hood.id)
		ids.append(id)
		var places: Array[String] = []
		for place: Dictionary in hood.places:
			places.append(place["id"])
		places.sort()
		var expected: Array = PLACES.get(id, []).duplicate()
		expected.sort()
		assert_eq(places, Array(expected, TYPE_STRING, &"", null), id)
		assert_true(hood.stories.is_empty(), "%s adds no story" % id)
		assert_true(hood.music_cue != &"", "%s has its own music" % id)
	ids.sort()
	assert_eq(ids, AREAS)


func test_the_streets_keep_the_order_in_the_story_bible() -> void:
	var expected: Dictionary[String, Array] = {
		"astoria": ["29th St", "Steinway St", "30th Ave", "Broadway"],
		"flushing": ["College Point Blvd", "Union St", "Northern Blvd", "41st Ave"],
		"jackson_heights": ["74th St", "82nd St", "37th Ave", "Roosevelt Ave"],
		"jamaica": ["Van Wyck Expy", "Merrick Blvd", "Hillside Ave", "Archer Ave"],
		"long_island_city": ["5th St", "11th St", "46th Ave", "Borden Ave"],
	}
	for id: String in expected:
		var hood: Neighborhood = _hood(id)
		var edges: Array = expected[id]
		var at: Array[Vector2] = []
		for name_: String in edges:
			at.append(hood.find_street(name_.to_snake_case())["points"][0])
		for street: Dictionary in hood.streets:
			var point: Vector2 = street["points"][0]
			if Neighborhood.runs_north_south(street):
				assert_true(point.x >= at[0].x and point.x <= at[1].x, "%s %s" % [id, street["name"]])
			else:
				assert_true(point.y >= at[2].y and point.y <= at[3].y, "%s %s" % [id, street["name"]])


func test_every_neighborhood_passes_the_world_checker() -> void:
	for hood: Neighborhood in _built():
		var problems: PackedStringArray = await WorldValidator.new(tree).validate(hood)
		assert_eq(problems, PackedStringArray(), String(hood.id))


func test_the_car_drives_to_each_venue_and_its_door_lets_out_there() -> void:
	for venue: StringName in [&"astoria_gym", &"flushing_club", &"jackson_heights_restaurant",
			&"jamaica_storefront", &"lic_warehouse"]:
		var street: String = _street(WhitestoneStreet.HOODS[venue])
		tree.change_scene_to_file(WhitestoneStreet.WEST_LEVEL)
		var home: WhitestoneStreet = await _wait_for(WhitestoneStreet.WEST_LEVEL) as WhitestoneStreet
		home.car_stops.drive_to_queens(venue)
		var level: QueensStreet = await _wait_for(street) as QueensStreet
		assert_true(level.find_spawn(&"car") != null and level.find_spawn(venue) != null, String(venue))
		var door: Door = level.get_node("World/Door_" + String(venue))
		assert_eq(door.target_level, WhitestoneStreet.venue_path(venue))
		var inside: Node = (load(door.target_level) as PackedScene).instantiate()
		var exit: Door = inside.get_node("World/ExitDoor")
		assert_eq(exit.target_level, street)
		assert_eq(exit.target_spawn, venue)
		inside.free()


func test_the_parked_car_drives_home_and_malbas_gate_opens() -> void:
	tree.change_scene_to_file(WhitestoneStreet.WEST_LEVEL)
	var home: WhitestoneStreet = await _wait_for(WhitestoneStreet.WEST_LEVEL) as WhitestoneStreet
	assert_true(home.car_stops != null)
	# The drive leads to the estate now (test_malba_estate.gd); the grounds
	# blockout stays for saves made in it.
	tree.change_scene_to_file(_street("malba"))
	var level: QueensStreet = await _wait_for(_street("malba")) as QueensStreet
	var shut: CollisionShape2D = level.get_node("World/Gate/Body/Base1")
	assert_true(not shut.disabled, "the gate starts closed")
	level.open_gate()
	await physics_frames(2)
	assert_true(shut.disabled, "and opens when asked")
	level.drive_home()
	await _wait_for(WhitestoneStreet.WEST_LEVEL)
	assert_eq(GameState.spawn, &"car_west")


func test_the_map_button_on_the_title_opens_the_picker() -> void:
	tree.change_scene_to_file("res://src/ui/title_screen.tscn")
	await _wait_for("res://src/ui/title_screen.tscn")
	var press := InputEventAction.new()
	press.action = &"map_open"
	press.pressed = true
	Input.parse_input_event(press)
	var picker: QueensPicker = await _wait_for(QueensPicker.PATH) as QueensPicker
	assert_eq(picker.buttons.size(), AREAS.size())
	assert_true(picker.buttons[0].has_focus(), "a pad can choose without a mouse")


func test_astoria_shop_round_trips() -> void:
	await _round_trips("astoria", ["jupiter_diner", "taverna_athena", "prague_hall", "astoria_cafe"])


func test_jackson_heights_shop_round_trips() -> void:
	await _round_trips("jackson_heights", ["jackson_saris", "jackson_bakery", "spice_lotus", "abuelas", "roosevelt_grocery"])


func test_jamaica_shop_round_trips() -> void:
	await _round_trips("jamaica", ["jamaica_sneakers", "jamaica_records", "indoor_mall", "kingston_flame", "jamaica_grocery"])


func test_lic_shop_round_trips() -> void:
	await _round_trips("long_island_city", ["lic_works", "vernon_jackson_diner", "tio_pepes", "distefano_office"])


func _round_trips(area: String, shops: Array[String]) -> void:
	var street: String = _street(area)
	tree.change_scene_to_file(street)
	var outside: QueensStreet = await _wait_for(street) as QueensStreet
	for shop: String in shops:
		var door: Door = outside.get_node("World/Door_" + shop)
		var path: String = door.target_level
		var at: Vector2 = door.position
		var player: Player = outside.get_node("World/Player")
		player.position = at + Vector2(0, 34)
		await physics_frames(4)
		Input.action_press(&"move_up")
		var room: Node = await _wait_for(path)
		Input.action_release(&"move_up")
		if room == null:
			return
		player = room.get_node("World/Player")
		# Probe from the entrance itself: how far the held stick carried them
		# in while the room loaded depends on frame pacing.
		player.position = room.find_spawn(&"entrance").position
		await physics_frames(2)
		assert_true(not player.test_move(player.global_transform, Vector2(0, -100 if area == "astoria" else -60)), shop + " aisle")
		assert_true(player.test_move(player.global_transform, Vector2(0, -180)), shop + " counter")
		var edge: float = player.position.x - 12.0
		assert_true(player.test_move(player.global_transform, Vector2(-edge, 0)), shop + " left")
		assert_true(player.test_move(player.global_transform, Vector2(edge, 0)), shop + " right")
		# Let go as the door takes them: holding on walks away from the return spot.
		var room_id: int = room.get_instance_id()
		Input.action_press(&"move_down")
		for i: int in 240:
			if tree.current_scene == null or tree.current_scene.get_instance_id() != room_id:
				break
			await tree.physics_frame
		Input.action_release(&"move_down")
		outside = await _wait_for(street) as QueensStreet
		if outside == null:
			return
		await physics_frames(5)
		assert_eq(tree.current_scene, outside, shop)
		player = outside.get_node("World/Player")
		assert_true(player.position.distance_to(at + Vector2(0, 34)) < 14.0, shop)


func test_jackson_teacher_is_reachable_between_tables() -> void:
	var path := "res://src/levels/queens/jackson_heights_restaurant.tscn"
	GameState.set_location(path, &"entrance")
	tree.change_scene_to_file(path)
	var room: Node = await _wait_for(path)
	if room == null:
		return
	var player: Player = room.get_node("World/Player")
	Input.action_press(&"move_right")
	await physics_frames(24)
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	await physics_frames(62)
	Input.action_release(&"move_up")
	Input.action_press(&"move_right")
	await physics_frames(12)
	Input.action_release(&"move_right")
	await physics_frames(2)
	player.facing = Vector2.UP
	assert_true(player.try_interact(), "owner reachable from entrance at %s" % player.position)
	await physics_frames(2)
	assert_true(room.get_node("DialogueBox").is_open(), "teacher dialogue opens")


func test_jamaica_storefront_reaches_darius_from_the_door() -> void:
	var street: String = _street("jamaica")
	GameState.set_location(street, &"jamaica_storefront")
	tree.change_scene_to_file(street)
	var outside: QueensStreet = await _wait_for(street) as QueensStreet
	var door: Door = outside.get_node("World/Door_jamaica_storefront")
	Input.action_press(&"move_up")
	var room: Node = await _wait_for(door.target_level)
	Input.action_release(&"move_up")
	if room == null:
		return
	var player: Player = room.get_node("World/Player")
	Input.action_press(&"move_left")
	await physics_frames(24)
	Input.action_release(&"move_left")
	Input.action_press(&"move_up")
	await physics_frames(72)
	Input.action_release(&"move_up")
	await physics_frames(2)
	assert_true(player.try_interact(), "reach Darius from the entrance")
	await physics_frames(2)
	assert_true(room.get_node("DialogueBox").is_open(), "storefront dialogue opens")


func test_jamaica_stages_only_one_darius() -> void:
	GameState.join_party(&"darius")
	GameState.travel.set_order([&"player", &"darius"])
	var path := "res://src/levels/queens/jamaica_storefront.tscn"
	GameState.set_location(path, &"entrance")
	tree.change_scene_to_file(path)
	var room: Level = await _wait_for(path) as Level
	if room == null:
		return
	var actor: Npc = room.get_node("World/Darius")
	assert_true(actor.visible)
	for follower: Follower in room.field_party.active():
		if follower.get_meta(&"member") == &"darius":
			assert_true(not follower.visible)
	GameState.travel.set_order([&"darius", &"player"])
	assert_true(not actor.visible and actor.collision_layer == 0)
	GameState.travel.set_order([&"player", &"darius"])
	assert_true(actor.visible and actor.collision_layer != 0)


func test_lic_overlook_walk_and_return() -> void:
	var street: String = _street("long_island_city")
	GameState.set_location(street, &"gantry_plaza")
	tree.change_scene_to_file(street)
	var outside: QueensStreet = await _wait_for(street) as QueensStreet
	var door: Door = outside.get_node("World/Door_gantry_plaza")
	Input.action_press(&"move_up")
	var deck: Node = await _wait_for(door.target_level)
	Input.action_release(&"move_up")
	if deck == null:
		return
	var player: Player = deck.get_node("World/Player")
	# GP01: the single overlook is now the park's approach on 49th Avenue.
	assert_true(player.test_move(player.global_transform, Vector2(0, -150)), "buildings and curb stop the party")
	for distance: int in [-200, 200]:
		assert_true(not player.test_move(player.global_transform, Vector2(distance, 0)), "open street")
	for distance: int in [-400, 400]:
		assert_true(player.test_move(player.global_transform, Vector2(distance, 0)), "walls at the sides")
	assert_true(GameState.encounter == null)
	Input.action_press(&"move_down")
	outside = await _wait_for(street) as QueensStreet
	Input.action_release(&"move_down")
	await physics_frames(6)
	assert_eq(tree.current_scene, outside, "no bounce on 49th Ave")


func test_lic_warehouse_stock_and_relocation_board() -> void:
	var path := "res://src/levels/queens/lic_warehouse.tscn"
	GameState.set_location(path, &"entrance")
	tree.change_scene_to_file(path)
	var room: Node = await _wait_for(path)
	if room == null:
		return
	var stock: LootContainer = room.get_node("World/DariusStock")
	assert_true(stock.art != null and not stock.visible)
	assert_true(room.get_node("World/RelocationPlan").art != null)
	GameState.set_flag(&"quest_paid_in_full", 2)
	await physics_frames(2)
	assert_true(stock.visible and stock.interactable.enabled)
	GameState.set_flag(&"quest_paid_in_full", 3)
	await physics_frames(2)
	assert_true(not stock.visible and not stock.interactable.enabled)


func test_painted_venue_walls_never_cover_the_art() -> void:
	# The tile walls once drew over the painted back wall, hiding Darius's gloves.
	for id: String in ["astoria_gym", "jackson_heights_restaurant", "jamaica_storefront", "lic_warehouse"]:
		var room: Node = (load("res://src/levels/queens/%s.tscn" % id) as PackedScene).instantiate()
		var walls := room.get_node(^"World/Buildings") as TileMapLayer
		var painted: int = 0
		for child: Node in room.get_children():
			if child is Sprite2D:
				painted += 1
				assert_true((child as Sprite2D).z_index > walls.z_index, "%s: %s is behind the walls" % [id, child.name])
		assert_true(painted > 0, id)
		room.free()
