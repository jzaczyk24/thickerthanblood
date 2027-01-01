extends TestCase
## QNS02: the four neighborhoods' casting, entrances, poles, sounds and the
## elevated columns' clearance, checked on the built scenes.

const STREETS: String = "res://src/levels/queens/streets/%s.tscn"
const ROOMS: String = "res://src/levels/queens/%s.tscn"


func _open(path: String) -> Node:
	var scene: Node = (load(path) as PackedScene).instantiate()
	scratch.add_child(scene)
	return scene


func test_every_counter_has_its_own_attendant() -> void:
	var shops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/queens_shops.json"))
	assert_eq(shops.size(), 13)
	for id: String in shops:
		var room: Node = (load(ROOMS % id) as PackedScene).instantiate()
		var frames: SpriteFrames = room.get(&"staff_frames")
		assert_eq(frames.resource_path, "res://assets/characters/queens/%s_frames.tres" % id, id)
		room.free()


func test_the_tenant_gives_up_the_cane_only_while_alex_has_it() -> void:
	for stage: int in [0, 1, 2, 3]:
		GameState.reset()
		if stage > 0:
			GameState.set_flag(&"quest_the_walking_stick", stage)
		var room: Node = _open(ROOMS % "lic_warehouse")
		await tree.process_frame
		var tenant: Npc = room.get_node(^"World/OlderTenant")
		var sprite: AnimatedSprite2D = tenant.get_node(^"%Sprite")
		var empty: bool = sprite.sprite_frames.resource_path.ends_with("older_tenant_empty_frames.tres")
		assert_eq(empty, stage == 2, "stage %d" % stage)
		# It follows the quest without leaving the room.
		GameState.set_flag(&"quest_the_walking_stick", 2 if stage != 2 else 3)
		var after: bool = sprite.sprite_frames.resource_path.ends_with("older_tenant_empty_frames.tres")
		assert_eq(after, stage != 2, "live from stage %d" % stage)
		room.free()
	GameState.reset()


func test_the_cane_look_survives_a_save() -> void:
	GameState.reset()
	GameState.set_location(ROOMS % "lic_warehouse", &"entrance")
	GameState.set_flag(&"quest_the_walking_stick", 2)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, data))
	var room: Node = _open(ROOMS % "lic_warehouse")
	await tree.process_frame
	var sprite: AnimatedSprite2D = room.get_node(^"World/OlderTenant").get_node(^"%Sprite")
	assert_true(sprite.sprite_frames.resource_path.ends_with("older_tenant_empty_frames.tres"))
	room.free()
	GameState.reset()


func test_streets_have_their_poles_entrances_and_sounds() -> void:
	var expected: Dictionary = {
		"astoria": ["blue", "AstoriaNPass"], "jackson_heights": ["blue", "Roosevelt7Pass"],
		"jamaica": ["green", "JamaicaAirBrakes"], "long_island_city": ["steel", "LicRiver"],
	}
	for hood: String in expected:
		var street: Node = (load(STREETS % hood) as PackedScene).instantiate()
		var world: Node = street.get_node(^"World")
		var poles: int = 0
		for node: Node in world.get_children():
			if node is BusStop:
				poles += 1
				assert_true((node as BusStop).texture.resource_path.ends_with("stop_%s.png" % expected[hood][0]), hood)
				assert_eq((node as BusStop).routes.size(), 0, "no unconfirmed routes in " + hood)
			elif node is SubwayStair and hood != "long_island_city":
				assert_true((node as SubwayStair).art != null, "%s %s" % [hood, node.name])
		assert_true(poles > 0, hood)
		assert_true(world.get_node_or_null(NodePath(String(expected[hood][1]))) is LocalSound,
				"%s: %s" % [hood, world.get_children().filter(func(n: Node) -> bool: return n is LocalSound)])
		street.free()
	for room: Array in [["astoria_gym", "GymBag"], ["lic_warehouse", "WarehouseFan"]]:
		var scene: Node = (load(ROOMS % room[0]) as PackedScene).instantiate()
		assert_true(scene.get_node_or_null("World/" + String(room[1])) is LocalSound, String(room[1]))
		scene.free()


func test_no_elevated_column_stands_in_front_of_a_shop() -> void:
	var street: Node = _open(STREETS % "jackson_heights")
	var world: Node = street.get_node(^"World")
	var bays: Array[Node2D] = []
	for node: Node in world.get_children():
		if node.is_in_group(&"overhead"):
			bays.append(node)
	assert_true(bays.size() > 0)
	for shop: String in ["JacksonBakery", "Abuelas", "RooseveltGrocery"]:
		var front: Node2D = world.get_node(shop)
		for bay: Node2D in bays:
			if absf(bay.position.y - front.position.y) > 96.0:
				continue
			for x: float in [-142.0, 142.0]:
				assert_true(absf(bay.position.x + x - front.position.x) > 112.0, "%s / %s" % [shop, bay.name])
	street.free()


func test_the_new_cues_load_and_loops_loop() -> void:
	for id: String in ["astoria_n_pass", "roosevelt_7_pass", "jamaica_air_brakes", "lic_river", "gym_bag", "warehouse_fan"]:
		assert_true(load(LocalSound.FOLDER % id) is AudioStreamOggVorbis, id)
	GameState.reset()
	var room: Node = _open(ROOMS % "lic_warehouse")
	await tree.process_frame
	var fan: LocalSound = room.get_node(^"World/WarehouseFan")
	assert_true((fan.player.stream as AudioStreamOggVorbis).loop)
	assert_true(fan.player.playing)
	room.free()


func test_the_air_brakes_only_answer_a_bus_arrival() -> void:
	GameState.reset()
	LocalSound.arrived_by_bus = false
	var street: Node = _open(STREETS % "jamaica")
	await tree.process_frame
	var quiet: LocalSound = street.get_node(^"World/JamaicaAirBrakes")
	assert_true(not quiet.player.playing)
	street.free()
	LocalSound.arrived_by_bus = true
	street = _open(STREETS % "jamaica")
	await tree.process_frame
	var heard: LocalSound = street.get_node(^"World/JamaicaAirBrakes")
	assert_true(heard.player.playing)
	assert_true(not LocalSound.arrived_by_bus)
	street.free()
