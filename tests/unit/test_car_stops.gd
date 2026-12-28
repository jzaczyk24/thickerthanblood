extends TestCase
## Alex's car around Whitestone (Whitestone 09): a stop on every block, a
## destination menu, and safe places to stand on arrival.

const MAIN: String = CarStops.MAIN


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _open(stop_id: StringName) -> Level:
	GameState.reset()
	CarStops.park(stop_id)
	var stop: Dictionary = CarStops.find(stop_id)
	GameState.set_location(stop["scene"], CarStops.SPAWN)
	var level: Level = (load(stop["scene"]) as PackedScene).instantiate() as Level
	tree.root.add_child(level)
	tree.current_scene = level
	await physics_frames(20)
	return level


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _cars_in(node: Node) -> int:
	var count: int = 0
	for child: Node in node.find_children("*", "Sprite2D", true, false):
		var texture: Texture2D = (child as Sprite2D).texture
		if texture != null and texture.resource_path == CarStops.CAR_ART and (child as Sprite2D).is_visible_in_tree():
			count += 1
	return count


func test_every_whitestone_street_has_a_stop() -> void:
	var hood: Neighborhood = load("res://data/neighborhoods/whitestone.tres")
	for map_id: String in hood.maps:
		assert_true(CarStops.stops_in(hood.maps[map_id]["scene"]), "%s has a stop" % map_id)
	var seen: Dictionary = {}
	for stop: Dictionary in CarStops.STOPS:
		assert_true(not seen.has(stop["id"]), "one id each: %s" % stop["id"])
		seen[stop["id"]] = true


func test_every_stop_arrives_safely_beside_one_car_and_can_get_back_in() -> void:
	for stop: Dictionary in CarStops.STOPS:
		var level: Level = await _open(stop["id"])
		var player: Player = level.player
		var alex: Follower = level.get_node(^"World/Alex") as Follower
		assert_eq(_cars_in(level), 1, "%s: one car" % stop["id"])
		assert_true(player.global_position.distance_to(stop["spawn"]) < 12.0, "%s: at the curb %s" % [stop["id"], player.global_position])
		assert_true(alex._is_free(alex.global_position), "%s: Alex isn't in a wall %s" % [stop["id"], alex.global_position])
		var target: Interactable = player.find_interact_target()
		assert_true(target != null and level.car_stops.car.is_ancestor_of(target), "%s: facing the car" % stop["id"])
		level.free()
		tree.current_scene = null
		await physics_frames(2)


func test_cancel_backs_out_untouched_and_a_held_button_confirms_nothing() -> void:
	var level: Level = await _open(&"14th_west")
	var menu: CarMenu
	# The press that opens it is still held: nothing is chosen by it.
	Input.action_press(&"interact")
	await physics_frames(10)
	menu = level.car_stops.menu
	assert_true(menu.is_open(), "open")
	assert_eq(GameState.level_path, level.scene_file_path, "still here")
	Input.action_release(&"interact")
	await physics_frames(3)
	assert_true(menu.is_open() and menu.get_options()[menu.get_selected()].ends_with(CarMenu.HERE), "starts on where the car is")
	await _press(&"move_down")
	await _press(&"cancel")
	await physics_frames(3)
	assert_true(not menu.is_open(), "closed")
	assert_eq(CarStops.current(), CarStops.WEST_STOP)
	assert_true(level.player.controls_enabled, "control is back")
	assert_eq(tree.current_scene, level)


func test_every_destination_both_ways_keeps_one_car_and_the_quest() -> void:
	var home: StringName = CarStops.WEST_STOP
	for stop: Dictionary in CarStops.STOPS:
		if stop["id"] == home:
			continue
		for leg: Array in [[home, stop["id"]], [stop["id"], home]]:
			var level: Level = await _open(leg[0])
			GameState.set_flag(&"quest_substory_01_pinche_gato", 2)
			GameState.set_flag(CarCallback.SEEN_FLAG)
			level.car_stops.drive_to_stop(leg[1])
			var there: Dictionary = CarStops.find(leg[1])
			var arrived: Level = await _wait_for(there["scene"], level)
			assert_true(arrived != null, "%s to %s" % leg)
			if arrived == null:
				return
			assert_eq(CarStops.current(), leg[1])
			assert_eq(_cars_in(arrived), 1, "%s to %s: one car" % leg)
			assert_eq(int(GameState.get_flag(&"quest_substory_01_pinche_gato", 0)), 2, "the quest is untouched")
			arrived.free()
			tree.current_scene = null
			await physics_frames(2)


func _wait_for(path: String, old: Node) -> Level:
	for i: int in 240:
		await tree.physics_frame
		var scene: Node = tree.current_scene
		if scene != null and scene != old and scene.scene_file_path == path and scene.is_node_ready():
			await physics_frames(10)
			return scene as Level
	return null


func test_the_car_stays_where_it_is_after_saving_and_reloading() -> void:
	var level: Level = await _open(&"clintonville")
	var data: Dictionary = SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)
	level.free()
	tree.current_scene = null
	GameState.reset()
	assert_eq(CarStops.current(), CarStops.WEST_STOP, "a new game's car")
	assert_true(SaveGame.restore(GameState, data), "the save loads")
	assert_eq(CarStops.current(), &"clintonville")


func test_an_old_save_finds_the_car_on_the_right_end_of_14th() -> void:
	GameState.reset()
	GameState.set_flag(&"whitestone_car_parked_east")
	assert_eq(CarStops.current(), CarStops.EAST_STOP)
	GameState.clear_flag(&"whitestone_car_parked_east")
	assert_eq(CarStops.current(), CarStops.WEST_STOP)
