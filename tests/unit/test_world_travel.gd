extends TestCase
## The drive menu read from data/travel/, conditions in data and persistent
## neighborhood state (ADR 0042).

const FIXTURE_DIR: String = "user://travel_fixture/"
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ASTORIA: String = "res://src/levels/queens/streets/astoria.tscn"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	WorldTravel.directory = "res://data/travel/"
	WorldTravel.refresh()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String, spawn: StringName) -> void:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return
		await tree.process_frame
	fail("never reached %s" % path)


func test_every_destination_leads_somewhere_with_its_spawn() -> void:
	assert_eq(Array(WorldTravel.data_problems()), [])
	for entry: TravelDestination in WorldTravel.get_all():
		var target: Dictionary = WorldTravel.target_of(entry)
		var scene: Node = (load(String(target["scene"])) as PackedScene).instantiate()
		var spawns: Array = scene.find_children("*", "", true, false).filter(func(node: Node) -> bool:
			return node is SpawnPoint and (node as SpawnPoint).id == target["spawn"])
		assert_eq(spawns.size(), 1, "%s has its spawn" % entry.id)
		scene.free()


func test_every_neighborhood_but_home_can_be_driven_to() -> void:
	var reached: Array = WorldTravel.get_all().map(func(e: TravelDestination) -> StringName: return e.neighborhood)
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id != &"whitestone":
			assert_true(reached.has(hood.id), "%s is a destination" % hood.id)


func test_a_new_destination_file_is_offered_without_code() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE_DIR)
	var entry := TravelDestination.new()
	entry.id = &"test_spot"
	entry.prompt = "Test spot."
	entry.scene = ASTORIA
	entry.spawn = &"car"
	entry.requires = PackedStringArray(["test_spot_known"])
	assert_eq(ResourceSaver.save(entry, FIXTURE_DIR + "test_spot.tres"), OK)
	WorldTravel.directory = FIXTURE_DIR
	WorldTravel.refresh()
	assert_eq(WorldTravel.open_destinations().size(), 0, "hidden until its flag")
	GameState.set_flag(&"test_spot_known")
	var open: Array[TravelDestination] = WorldTravel.open_destinations()
	assert_eq(open.size(), 1)
	var script := DialogueScript.parse("== start\n-> queens\n" + WorldTravel.menu_sections(open))
	assert_eq(Array(script.errors), [])
	DirAccess.remove_absolute(FIXTURE_DIR + "test_spot.tres")


func test_the_menu_parses_and_pages_every_destination() -> void:
	var script := DialogueScript.parse(WhitestoneStreet.drive_prompt())
	assert_eq(Array(script.errors), [])
	for entry: TravelDestination in WorldTravel.get_all():
		assert_true(WhitestoneStreet.DRIVE_PROMPT.contains("~ do drive_to_%s\n" % entry.id), String(entry.id))


func test_conditions() -> void:
	assert_true(Requirements.met(PackedStringArray()))
	assert_true(not Requirements.met_one("some_flag"))
	assert_true(Requirements.met_one("not_flag:some_flag"))
	GameState.set_flag(&"some_flag")
	assert_true(Requirements.met(PackedStringArray(["some_flag", "flag:some_flag", "level:1"])))
	assert_true(not Requirements.met_one("level:2"))
	assert_true(not Requirements.met_one("party:tina"))
	GameState.join_party(&"tina")
	assert_true(Requirements.met_one("party:tina"))
	assert_true(not Requirements.met_one("nonsense:x"))
	assert_true(Requirements.problem("nonsense:x") != "")
	assert_true(Requirements.problem("party:nobody") != "")
	assert_eq(Requirements.problem("quest_stage:substory_01_pinche_gato:2"), "")


func test_a_door_takes_a_condition() -> void:
	var door := Door.new()
	door.requires_flag = &"party:tina"
	assert_true(not door.is_open())
	GameState.join_party(&"tina")
	assert_true(door.is_open())
	door.free()


func test_neighborhood_visits_are_counted_on_arriving_from_elsewhere() -> void:
	await _go(STREET, &"arrival")
	assert_eq(GameState.get_flag(&"hood_whitestone_visits", 0), 1)
	await _go("res://src/levels/pizzeria/pizzeria.tscn", &"entrance")
	await _go(STREET, &"arrival")
	assert_eq(GameState.get_flag(&"hood_whitestone_visits", 0), 1, "rooms don't count again")
	await _go(ASTORIA, &"car")
	await _go(STREET, &"arrival")
	assert_eq(GameState.get_flag(&"hood_astoria_visits", 0), 1)
	assert_eq(GameState.get_flag(&"hood_whitestone_visits", 0), 2)
