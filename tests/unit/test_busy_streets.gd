extends TestCase
## Playtest 06, "make Whitestone feel occupied": Juniper Valley on its corner,
## Corpodega's name where people can read it, the Q14 regular at her pole and
## the small loops that are different the second time past.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const JUNIPER: String = "res://src/levels/whitestone/juniper_valley.tscn"
const WHITESTONE: String = "res://src/levels/whitestone/"
const TILE: int = 32
const SWEEPER: StringName = &"amb_loop_sweeper"

var hood: Neighborhood


func before_each() -> void:
	GameState.reset()
	hood = load("res://data/neighborhoods/whitestone.tres")


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	_leave()
	MusicManager.stop(0.0)
	GameState.reset()


func _leave() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null


func _go(path: String, spawn: StringName = &"") -> Level:
	_leave()
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _arrive(path)


func _arrive(path: String) -> Level:
	for i: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _stand(level: Level, at: Vector2) -> void:
	level.player.global_position = at
	level.player.reset_physics_interpolation()
	level.camera.snap_to_target()
	await physics_frames(3)
	await tree.process_frame


# ---- Juniper Valley ----------------------------------------------------------------

func test_juniper_valley_is_on_the_northeast_corner_with_a_working_door() -> void:
	var place: Dictionary = hood.place_inside(JUNIPER)
	assert_eq(place["name"], "Juniper Valley Deli")
	var level: Level = await _go(STREET, &"juniper_front")
	var spawn: Vector2 = level.player.global_position
	assert_eq(level.neighborhood_map.current_street(), "12th Rd")
	# North of 12th Road, east of 150th Street; the clothing shop is southwest.
	assert_true(spawn.x > 36 * TILE and spawn.y < 6 * TILE, "at %s" % spawn)
	assert_true(level.neighborhood_map.is_found(place), "on the map once seen")
	assert_true(not level.player.test_move(level.player.global_transform, Vector2.ZERO), "room to stand")
	Input.action_press(&"move_up")
	var inside: Level = await _arrive(JUNIPER)
	Input.action_release(&"move_up")
	assert_eq(inside.neighborhood_map.inside["id"], "juniper")
	await _stand(inside, Vector2(224, 280))
	Input.action_press(&"move_down")
	var out: Level = await _arrive(STREET)
	Input.action_release(&"move_down")
	assert_true(absf(out.player.global_position.x - spawn.x) < 1.0 and out.player.global_position.y - spawn.y < 40.0, "back out in front of it")


func test_juniper_sells_the_approved_deli_stock_and_leaves_the_western_deli_alone() -> void:
	var juniper: ShopData = load("res://data/shops/juniper_valley.tres")
	var western: ShopData = load("res://data/shops/whitestone_deli.tres")
	assert_eq(juniper.stock, western.stock)
	assert_true(juniper.id != western.id)
	assert_eq(western.id, &"whitestone_deli")
	assert_eq(hood.place_inside(WHITESTONE + "deli.tscn")["id"], "deli")
	var level: Level = await _go(JUNIPER, &"entrance")
	var counter: Npc = level.get_node(^"World/Counter")
	counter.talk_to(level.player)
	var box: DialogueBox = level.dialogue_box
	for i: int in 20:
		if box.is_choosing():
			break
		box._confirm()
	box._select(0)
	for i: int in 5:
		box._confirm()
	assert_true(level.shop_menu.is_open(), "the ordinary shop")


func test_the_new_front_blocks_and_the_kerb_in_front_stays_open() -> void:
	var level: Level = await _go(STREET, &"juniper_front")
	await _stand(level, Vector2(1160, 184))
	Input.action_press(&"move_right")
	await physics_frames(60)
	Input.action_release(&"move_right")
	assert_true(level.player.global_position.x > 1280.0, "past the door along the kerb, at %s" % level.player.global_position)
	Input.action_press(&"move_up")
	await physics_frames(40)
	assert_true(level.player.global_position.y > 160.0, "but not through the window")


# ---- Corpodega -----------------------------------------------------------------------

func test_corpodega_is_found_from_its_sign_and_keeps_its_id() -> void:
	var place: Dictionary = {}
	for entry: Dictionary in hood.places:
		if entry["id"] == "bodega":
			place = entry
	assert_eq(place["name"], "Corpodega")
	var level: Level = await _go(STREET, &"arrival")
	assert_true(not level.neighborhood_map.is_found(place), "not from 12th Road")
	# Along 14th Avenue, too far from the door to see it.
	await _stand(level, Vector2(480, 2120))
	assert_true(level.neighborhood_map.is_found(place), "the sign by the avenue")
	assert_true(level.has_node(^"World/CorpodegaCanopy") and level.has_node(^"World/CorpodegaLotSign"))
	await _stand(level, Vector2(400, 2300))
	Input.action_press(&"move_down")
	var inside: Level = await _arrive("res://src/levels/bodega/bodega.tscn")
	assert_true(inside != null, "between the sign's posts and in")


# ---- the Q14 -------------------------------------------------------------------------

func test_the_q14_regular_is_at_the_pole_looking_up_the_street() -> void:
	var level: Level = await _go(STREET, &"arrival")
	var woman: Npc = level.get_node(^"World/WhitestoneLife/Q14Stop/Q14Woman")
	var pole: Node2D = level.get_node(^"World/BusStop2")
	assert_true(woman.global_position.distance_to(pole.global_position) < 48.0, "by the pole")
	assert_eq(woman.facing, Direction8.NORTH, "the southbound bus comes from the north")
	assert_true(not level.player.test_move(Transform2D(0.0, woman.global_position + Vector2(-28, 0)), Vector2.ZERO), "way round her")


# ---- the loops -------------------------------------------------------------------------

func _loops(level: Node) -> Array[StreetLoop]:
	var out: Array[StreetLoop] = []
	for node: Node in level.find_children("*", "Node2D", true, false):
		if node is StreetLoop:
			out.append(node)
	return out


func test_a_second_pass_finds_something_different_and_never_changes_in_view() -> void:
	var level: Level = await _go(WHITESTONE + "12th_road.tscn")
	var sweeper: StreetLoop = level.get_node(^"World/Sweeper")
	var bags: CanvasItem = level.get_node(^"World/BaggedLeaves")
	assert_true(sweeper.visible and not bags.visible, "first pass: she is at it")
	await _stand(level, Vector2(1500, 400))
	assert_true(sweeper.on_screen() and sweeper.visible, "still there up close")
	await _stand(level, Vector2(2600, 400))
	await _stand(level, Vector2(1500, 400))
	assert_true(not sweeper.visible and bags.visible, "second pass: bagged, and she has moved on")
	var next: Level = await _go(WHITESTONE + "12th_ave_west.tscn")
	assert_eq(int(GameState.get_flag(SWEEPER, 0)), 2)
	assert_true((next.get_node(^"World/Sweeper") as StreetLoop).stages[1] != [], "12th Avenue is hers second")


func test_a_fight_or_continue_comes_back_to_the_same_pass() -> void:
	var path: String = WHITESTONE + "12th_road.tscn"
	var level: Level = await _go(path)
	await _stand(level, Vector2(1500, 400))
	assert_eq(int(GameState.get_flag(SWEEPER, 0)), 1)
	GameState.has_return_point = true
	GameState.return_position = Vector2(1500, 400)
	level = await _go(path)
	assert_true((level.get_node(^"World/Sweeper") as StreetLoop).visible, "she hasn't moved")


## Loops that share an id are one person.
func test_nobody_is_in_two_places_at_once() -> void:
	var spots: Dictionary[StringName, Array] = {}
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		for loop: StreetLoop in _loops(level):
			if loop.id == &"porch":
				continue
			if not spots.has(loop.id):
				spots[loop.id] = []
			spots[loop.id].append(loop.stages.map(func(steps: Array) -> bool: return not steps.is_empty()))
		level.free()
	assert_true(spots.size() >= 5, "people about: %s" % [spots.keys()])
	for id: StringName in spots:
		for stage: int in (spots[id][0] as Array).size():
			var here: int = 0
			for spot: Array in spots[id]:
				assert_eq(spot.size(), (spots[id][0] as Array).size(), "%s: same stages everywhere" % id)
				here += int(spot[stage])
			assert_true(here <= 1, "%s is in %d places in stage %d" % [id, here, stage])


func test_loops_keep_clear_of_doors_spawns_and_quest_people() -> void:
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		scratch.add_child(level)
		var keep: Array[Vector2] = []
		for node: Node in level.find_children("*", "Node2D", true, false):
			if node is Door:
				keep.append((node as Node2D).global_position)
			elif node is QuestMarker:
				keep.append((node as Node2D).global_position)
			elif node is SpawnPoint:
				keep.append((node as Node2D).global_position)
		for loop: StreetLoop in _loops(level):
			for at: Vector2 in keep:
				if loop.solid:
					assert_true(loop.global_position.distance_to(at) > 64.0, "%s: %s stands clear of %s" % [map_id, loop.name, at])
		level.free()


func test_every_step_names_real_frames() -> void:
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		for loop: StreetLoop in _loops(level):
			for steps: Array in loop.stages:
				for step: Dictionary in steps:
					assert_true(float(step["seconds"]) > 0.0)
					for cel: String in step["cels"]:
						var parts: PackedStringArray = cel.split(":")
						assert_true(loop.frames.has_animation(parts[0]) and loop.frames.get_frame_count(parts[0]) > int(parts[1]), "%s: %s" % [loop.name, cel])
					if step.has("sound"):
						assert_true(ResourceLoader.exists(StreetSound.FOLDER % step["sound"]))
		level.free()
