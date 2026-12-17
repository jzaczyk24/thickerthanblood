extends TestCase
## Task 6: walk-in doors, spawn points and the placeholder pizzeria.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const LEVELS: Array[String] = [STREET, PIZZERIA, "res://src/levels/bodega/bodega.tscn", "res://src/levels/clothing_shop/clothing_shop.tscn"]


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


## Loads a level the way the game does and waits for it to settle.
func _go_to(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


## Waits until [param path] is the current scene, up to half a second.
func _await_scene(path: String) -> Level:
	for i: int in 30:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _spawns(level: Node) -> Dictionary[StringName, SpawnPoint]:
	var found: Dictionary[StringName, SpawnPoint] = {}
	for node: Node in level.find_children("*", "Marker2D", true, false):
		if node is SpawnPoint:
			found[(node as SpawnPoint).id] = node
	return found


## Holds [param action] for up to [param frames], letting go as soon as the
## scene changes, like a player would after walking through a door.
func _walk(action: StringName, frames: int) -> void:
	var scene: Node = tree.current_scene
	Input.action_press(action)
	for i: int in frames:
		await tree.physics_frame
		if tree.current_scene != scene:
			break
	Input.action_release(action)


func test_every_door_leads_to_an_existing_spawn() -> void:
	for path: String in LEVELS:
		var level: Node = (load(path) as PackedScene).instantiate()
		for node: Node in level.find_children("*", "Area2D", true, false):
			if not node is Door:
				continue
			var door: Door = node
			assert_true(ResourceLoader.exists(door.target_level), "%s: %s target exists" % [path, door.name])
			var target: Node = (load(door.target_level) as PackedScene).instantiate()
			assert_true(_spawns(target).has(door.target_spawn), "%s: spawn %s exists" % [door.name, door.target_spawn])
			target.free()
		level.free()


func test_spawn_ids_are_unique_per_level() -> void:
	for path: String in LEVELS:
		var level: Node = (load(path) as PackedScene).instantiate()
		var count: int = level.find_children("*", "Marker2D", true, false).filter(func(n: Node) -> bool: return n is SpawnPoint).size()
		assert_eq(_spawns(level).size(), count, "%s spawn ids unique" % path)
		level.free()


func test_new_game_keeps_level_start_position() -> void:
	var fresh: Node = (load(STREET) as PackedScene).instantiate()
	var start: Vector2 = (fresh.get_node("%Player") as Player).position
	fresh.free()
	var level: Level = await _go_to(STREET)
	assert_eq(level.player.global_position, start, "no spawn, no move")
	assert_eq(GameState.level_path, STREET, "location recorded")


func test_arriving_places_player_and_camera_at_spawn() -> void:
	var level: Level = await _go_to(PIZZERIA, &"entrance")
	var spawn: SpawnPoint = level.find_spawn(&"entrance")
	assert_vec_almost_eq(level.player.global_position, spawn.global_position, 0.01, "at spawn")
	assert_eq(level.player.facing, spawn.facing, "facing")
	assert_true(level.camera.global_position.distance_to(level.player.global_position) < 1.0, "camera snapped")


func test_walking_into_the_pizzeria_door_goes_inside() -> void:
	var street: Level = await _go_to(STREET, &"pizzeria_front")
	var door: Door = street.get_node("World/PizzeriaDoor")
	assert_eq(door.target_level, PIZZERIA)
	# Freddy's door faces 150th Street: up the sidewalk, then into the wall.
	await _walk(&"move_up", 12)
	await _walk(&"move_left", 30)
	var inside: Level = await _await_scene(PIZZERIA)
	assert_eq(GameState.spawn, &"entrance")
	assert_vec_almost_eq(inside.player.global_position, inside.find_spawn(&"entrance").global_position, 1.0, "at the entrance")


func test_walking_out_returns_outside_the_pizzeria() -> void:
	await _go_to(PIZZERIA, &"entrance")
	await _walk(&"move_down", 30)
	var street: Level = await _await_scene(STREET)
	var front: SpawnPoint = street.find_spawn(&"pizzeria_front")
	assert_vec_almost_eq(street.player.global_position, front.global_position, 1.0, "outside the door")


func test_arrival_spawns_do_not_retrigger_doors() -> void:
	var street: Level = await _go_to(STREET, &"pizzeria_front")
	await physics_frames(20)
	assert_true(tree.current_scene == street, "still on the street")
	var inside: Level = await _go_to(PIZZERIA, &"entrance")
	await physics_frames(20)
	assert_true(tree.current_scene == inside, "still inside")


func test_pizzeria_walls_hold_the_player_in() -> void:
	var inside: Level = await _go_to(PIZZERIA, &"entrance")
	inside.player.global_position = Vector2(64, 300)
	inside.player.reset_physics_interpolation()
	await _walk(&"move_left", 60)
	assert_true(inside.player.global_position.x >= 32.0 + 10.0 - 0.5, "side wall (x=%f)" % inside.player.global_position.x)
	await _walk(&"move_up", 120)
	assert_true(inside.player.global_position.y >= 3 * 32.0 + 18.0 - 0.5, "back wall (y=%f)" % inside.player.global_position.y)
