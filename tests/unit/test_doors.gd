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


## Every level with a walk-in door, found by reading the scene files.
func _door_levels() -> Array[String]:
	var found: Array[String] = []
	var queue: Array[String] = ["res://src/levels"]
	while not queue.is_empty():
		var dir: String = queue.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			queue.append(dir + "/" + sub)
		for file: String in DirAccess.get_files_at(dir):
			if file.ends_with(".tscn") and FileAccess.get_file_as_string(dir + "/" + file).contains("src/world/door.gd"):
				found.append(dir + "/" + file)
	found.sort()
	return found


## Every door in the game as [from, target, spawn].
func _door_links() -> Array[Array]:
	var links: Array[Array] = []
	for path: String in _door_levels():
		var level: Node = (load(path) as PackedScene).instantiate()
		for node: Node in level.find_children("*", "Area2D", true, false):
			if node is Door:
				links.append([path, (node as Door).target_level, (node as Door).target_spawn])
		level.free()
	return links


## A held direction that carried the player through a door must never carry
## them straight back: arrive holding each of the eight directions and keep
## holding for five seconds.
func test_held_input_never_bounces_back_through_a_door() -> void:
	var directions: Array[Array] = [[&"move_up"], [&"move_down"], [&"move_left"], [&"move_right"],
		[&"move_up", &"move_left"], [&"move_up", &"move_right"], [&"move_down", &"move_left"], [&"move_down", &"move_right"]]
	var vectors: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
		Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	var bounces := PackedStringArray()
	var arrivals: Dictionary[String, bool] = {}
	for link: Array in _door_links():
		var key: String = "%s@%s<%s" % [link[1], link[2], link[0]]
		if arrivals.has(key):
			continue
		arrivals[key] = true
		var returns: Array[Vector2] = _return_doors(link[0], link[1], link[2])
		for d: int in directions.size():
			# Only headings that can reach a way back are worth walking.
			if not returns.any(func(to: Vector2) -> bool: return to.dot(vectors[d]) > 0.0 and to.length() < 200.0):
				continue
			var held: Array = directions[d]
			for action: StringName in held:
				Input.action_press(action)
			await _go_to(link[1], link[2])
			for i: int in 90:
				await tree.physics_frame
				if tree.current_scene != null and tree.current_scene.scene_file_path == link[0]:
					bounces.append("%s -> %s holding %s" % [(link[1] as String).get_file(), (link[0] as String).get_file(), held])
					break
			for action: StringName in held:
				Input.action_release(action)
			tree.current_scene.free()
			tree.current_scene = null
			GameState.reset()
	assert_eq(bounces.size(), 0, "bounces: %s" % "\n".join(bounces))


## Offsets from the arrival point to each door leading back to [param from].
func _return_doors(from: String, target: String, spawn_id: StringName) -> Array[Vector2]:
	var level: Node = (load(target) as PackedScene).instantiate()
	var spawn: SpawnPoint = _spawns(level)[spawn_id]
	var offsets: Array[Vector2] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is Door and (node as Door).target_level == from:
			var shape: CollisionShape2D = node.get_child(0) as CollisionShape2D
			var rect: Rect2 = (shape.shape as RectangleShape2D).get_rect()
			rect.position += shape.position + (node as Door).position
			offsets.append(spawn.position.clamp(rect.position, rect.end) - spawn.position)
	level.free()
	return offsets


func test_arrival_spawns_keep_the_whole_body_outside_every_door() -> void:
	for link: Array in _door_links():
		var level: Node = (load(link[1]) as PackedScene).instantiate()
		var spawn: SpawnPoint = _spawns(level)[link[2]]
		var center: Vector2 = spawn.position + Vector2(0, -8)
		for node: Node in level.find_children("*", "Area2D", true, false):
			if not node is Door:
				continue
			var shape: CollisionShape2D = node.get_child(0) as CollisionShape2D
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			var rect := Rect2(shape.position + (node as Door).position - size / 2.0, size)
			var nearest: Vector2 = center.clamp(rect.position, rect.end)
			assert_true(center.distance_to(nearest) > 10.0, "%s %s: body clear of %s" % [(link[1] as String).get_file(), link[2], node.name])
		level.free()


## The 1990 bakery's way out is a story zone, not a Door: the same rule, going
## in and coming out.
func test_the_1990_bakery_does_not_ping_pong_with_up_held() -> void:
	GameState.set_flag(&"pro_alex_met")
	GameState.set_flag(PrologueScene.STAGE_FLAG, "street")
	Input.action_press(&"move_up")
	await _go_to(PrologueScene.BAKERY, &"entry")
	await physics_frames(150)
	assert_eq(tree.current_scene.scene_file_path, PrologueScene.BAKERY, "held input stays inside")
	Input.action_release(&"move_up")
	await physics_frames(3)
	Input.action_press(&"move_up")
	for i: int in 240:
		await tree.physics_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == PrologueScene.STREET:
			break
	await _await_scene(PrologueScene.STREET)
	var went_back: bool = false
	for i: int in 300:
		await tree.physics_frame
		went_back = went_back or (tree.current_scene != null and tree.current_scene.scene_file_path != PrologueScene.STREET)
	assert_true(not went_back, "stayed outside")


## Pushing back into a door after letting go goes through at once.
func test_a_fresh_press_walks_back_in() -> void:
	Input.action_press(&"move_down")
	await _go_to("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn", &"bodega_front")
	await physics_frames(20)
	assert_eq(tree.current_scene.scene_file_path, STREET, "held input stays outside")
	Input.action_release(&"move_down")
	await physics_frames(3)
	Input.action_press(&"move_down")
	await _await_scene("res://src/levels/bodega/bodega.tscn")


## Holding a direction into the door and sliding along the wall still works,
## and walking away releases it.
func test_held_input_still_walks_clear_of_the_door() -> void:
	Input.action_press(&"move_down")
	Input.action_press(&"move_left")
	var street: Level = await _go_to(STREET, &"bodega_front")
	var start: Vector2 = street.player.global_position
	await physics_frames(30)
	assert_true(street.player.global_position.x < start.x - 40.0, "slid along")


## An analog stick held through the door is carried input like a key.
func test_held_stick_does_not_bounce() -> void:
	var push := InputEventJoypadMotion.new()
	push.axis = JOY_AXIS_LEFT_Y
	push.axis_value = 0.8
	Input.parse_input_event(push)
	Input.flush_buffered_events()
	await _go_to("res://src/levels/bodega/bodega.tscn", &"entrance")
	await physics_frames(60)
	var stayed: bool = tree.current_scene.scene_file_path == "res://src/levels/bodega/bodega.tscn"
	var rest := InputEventJoypadMotion.new()
	rest.axis = JOY_AXIS_LEFT_Y
	Input.parse_input_event(rest)
	Input.flush_buffered_events()
	assert_true(stayed, "still inside")
