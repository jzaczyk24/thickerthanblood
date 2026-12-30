extends TestCase
## Downtown Flushing (brief FL01): the arcade's ways in and out, the Q14 both
## ways, the crowd, the map and the walk.

const Density: GDScript = preload("res://src/world/pedestrians/pedestrian_density.gd")
const STREET: String = "res://src/levels/queens/streets/flushing.tscn"
const ARCADE: String = "res://src/levels/queens/arcade/"
const SHOPS: String = "res://src/levels/queens/shops/"
const STORES: Array[String] = [
	"modells", "marlowes", "shanghai_johnnys", "flushing_electronics", "wushu_tea",
	"kowloon_bakery", "main_street_deli", "flushing_dumplings", "golden_dragon_bbq",
]
const WHITESTONE: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"


func before_each() -> void:
	GameState.reset()
	Density.call(&"reset")


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	tree.paused = false
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	Density.call(&"reset")
	GameState.reset()


func _wait_for(path: String) -> Level:
	for i: int in 300:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _open(path: String, spawn: StringName) -> Level:
	GameState.join_party(&"alex")
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _wait_for(path)


## Stands the player in [param door] and waits for where it leads.
func _through(level: Level, door_name: String) -> Level:
	var door: Door = level.get_node("World/" + door_name)
	var shape: CollisionShape2D = door.get_child(0)
	var target: String = door.target_level
	var spawn: StringName = door.target_spawn
	level.player.global_position = shape.global_position + Vector2(0, 8)
	return await _arrival(target, spawn, door_name)


func _arrival(target: String, spawn: StringName, door_name: String) -> Level:
	var next: Level = await _wait_for(target)
	if next != null:
		assert_true(next.player.global_position.distance_to(next.find_spawn(spawn).global_position) < 2.0,
				"%s lands on %s" % [door_name, spawn])
		await physics_frames(20)
		assert_eq(tree.current_scene, next, "%s doesn't bounce back" % door_name)
		var alex: Node2D = next.get_node_or_null(^"World/Alex") as Node2D
		assert_true(alex != null and alex.global_position.distance_to(next.player.global_position) < 80.0,
				"%s keeps Alex along" % door_name)
	return next


func test_the_arcade_is_a_way_from_one_street_to_another_and_every_floor() -> void:
	var level: Level = await _open(STREET, &"arcade_front")
	level = await _through(level, "Door_arcade")
	for door: String in ["StairsUp"]:
		level = await _through(level, door)
	level = await _through(level, "StairsDown")
	level = await _through(level, "StairsDown")
	level = await _through(level, "StairsUp")
	level = await _through(level, "DoorMain")
	assert_eq(level.scene_file_path, STREET)
	level = await _through(level, "Door_arcade_main")
	level = await _through(level, "DoorRear")
	level = await _through(level, "DoorNorth")
	level = await _through(level, "Door_arcade_service")
	level = await _through(level, "DoorSouth")
	level = await _through(level, "DoorFront")


## On foot, not teleported: every way in and out can be walked into.
func test_every_arcade_door_can_be_walked_into() -> void:
	var ways: Array[Array] = [
		[ARCADE + "arcade_ground.tscn", "DoorFront", Vector2.DOWN], [ARCADE + "arcade_ground.tscn", "DoorMain", Vector2.RIGHT],
		[ARCADE + "arcade_ground.tscn", "StairsUp", Vector2.UP], [ARCADE + "arcade_ground.tscn", "StairsDown", Vector2.UP],
		[ARCADE + "arcade_ground.tscn", "DoorRear", Vector2.UP], [ARCADE + "arcade_second.tscn", "StairsDown", Vector2.UP],
		[ARCADE + "arcade_basement.tscn", "StairsUp", Vector2.UP], [ARCADE + "arcade_service.tscn", "DoorSouth", Vector2.DOWN],
		[ARCADE + "arcade_service.tscn", "DoorNorth", Vector2.UP], [STREET, "Door_arcade", Vector2.UP],
		[STREET, "Door_arcade_main", Vector2.UP], [STREET, "Door_arcade_service", Vector2.UP],
		[STREET, "Door_flushing_club", Vector2.UP]]
	for way: Array in ways:
		var level: Level = await _open(way[0], &"")
		var door: Door = level.get_node("World/" + String(way[1]))
		var toward: Vector2 = way[2]
		level.player.global_position = (door.get_child(0) as CollisionShape2D).global_position - toward * 52.0 + Vector2(0, 8)
		var action: StringName = {Vector2.UP: &"move_up", Vector2.DOWN: &"move_down", Vector2.RIGHT: &"move_right"}[toward]
		var target: String = door.target_level
		var went: bool = false
		Input.action_press(action)
		for i: int in 90:
			await tree.physics_frame
			if tree.current_scene != null and tree.current_scene.scene_file_path == target:
				went = true
				break
		Input.action_release(action)
		assert_true(went, "%s %s can't be walked into" % [String(way[0]).get_file(), way[1]])
		await physics_frames(30)


func test_the_nightclub_still_opens_and_lets_out_outside() -> void:
	var level: Level = await _open(STREET, &"flushing_club")
	level = await _through(level, "Door_flushing_club")
	level = await _through(level, "ExitDoor")


func test_flushing_shops_can_be_entered_used_and_left_at_the_same_door() -> void:
	var hood: Neighborhood = Neighborhood.for_level(STREET)
	var level: Level = await _open(STREET, &"q14")
	var cash: int = GameState.money
	for id: String in STORES:
		var path: String = SHOPS + id + ".tscn"
		assert_eq(Neighborhood.for_level(path), hood, id)
		var place: Dictionary = hood.place_inside(path)
		assert_eq(place.get("id"), id, path)
		var door: Door = level.get_node("World/Door_" + id)
		assert_eq(door.target_level, path, id)
		assert_eq(door.target_spawn, &"entrance", id)
		level.player.global_position = level.find_spawn(StringName(id)).global_position
		level.player.facing = Vector2.UP
		await physics_frames(2)
		var prompt: Interactable = door.get_node(^"Prompt")
		assert_eq(door.find_children("*", "Area2D", false, false).size(), 1, "%s has one prompt" % id)
		assert_eq(prompt.prompt_verb, "Enter %s" % place.get("name"), id)
		assert_eq(level.player.find_interact_target(), prompt, id)
		assert_true(level.player.try_interact(), id)
		level = await _arrival(path, &"entrance", id)
		if level == null:
			return
		var counter: Interactable = level.get_node(^"World/Counter")
		level.player.global_position = counter.global_position + Vector2(0, 26)
		level.player.facing = Vector2.UP
		await physics_frames(2)
		assert_eq(level.player.find_interact_target(), counter, id)
		assert_true(level.player.try_interact(), id)
		await physics_frames(2)
		assert_true(level.shop_menu.is_open() and not level.player.controls_enabled, id)
		assert_true(level.shop_menu.get_options().size() > 2, "%s has stock before Sell and Leave" % id)
		Input.action_press(&"cancel")
		await tree.physics_frame
		Input.action_release(&"cancel")
		await physics_frames(3)
		assert_true(not level.shop_menu.is_open() and level.player.controls_enabled, id)
		level.player.global_position = level.find_spawn(&"entrance").global_position
		var exit_door: Door = level.get_node(^"World/ExitDoor")
		assert_eq(exit_door.target_level, STREET, id)
		assert_eq(exit_door.target_spawn, StringName(id), id)
		Input.action_press(&"move_down")
		for tick: int in 90:
			await tree.physics_frame
			if tree.current_scene == null or tree.current_scene.scene_file_path == STREET:
				break
		Input.action_release(&"move_down")
		level = await _arrival(STREET, StringName(id), id)
		if level == null:
			return
		assert_eq(GameState.money, cash, "%s browsing is free" % id)


func test_the_q14_goes_to_flushing_and_back_with_everything_kept() -> void:
	var level: Level = await _open(WHITESTONE, &"q14")
	GameState.money = 1234
	GameState.set_flag(&"something_done")
	var bus: BusService = level.get_node(^"BusService")
	bus.ride()
	level = await _wait_for(STREET)
	assert_eq(GameState.money, 1234)
	assert_true(GameState.is_flag_set(&"something_done") and GameState.is_flag_set(BusService.BY_BUS_FLAG))
	assert_true(GameState.party.get_member(&"alex") != null)
	assert_eq(MusicManager.get_current_key(), &"cash_only")
	var car: StoryProp = level.get_node(^"%DiStefanoCar") as StoryProp
	assert_true(not car.visible, "they came by bus")
	await physics_frames(20)
	assert_eq(tree.current_scene, level, "stepping off doesn't ride back")
	assert_true(not level.dialogue_box.is_open())
	(level.get_node(^"BusService") as BusService).ride()
	level = await _wait_for(WHITESTONE)
	assert_eq(GameState.money, 1234)
	assert_true(not GameState.is_flag_set(BusService.BY_BUS_FLAG))


func test_a_saved_game_resumes_where_it_was_in_flushing() -> void:
	var real: String = SaveGame.path
	SaveGame.path = "user://test_flushing_save.json"
	var at := Vector2(11500, 17850)
	GameState.join_party(&"alex")
	GameState.set_location(STREET, &"q14")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, at, Vector2.LEFT)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_eq(GameState.level_path, STREET)
	SaveGame.delete()
	SaveGame.path = real


func test_the_crowd_keeps_its_density_and_never_blocks() -> void:
	var level: Level = await _open(STREET, &"arcade_front")
	var crowd: PedestrianDirector = level.get_node(^"World/Pedestrians")
	var limits: Dictionary = {&"low": [6, 10], &"normal": [12, 20], &"high": [20, 35]}
	for id: StringName in limits:
		Density.call(&"set_id", id)
		await physics_frames(90)
		var near: int = crowd.near_count()
		assert_true(near >= limits[id][0] and near <= limits[id][1], "%s: %d nearby" % [id, near])
	for person: Node in crowd.people():
		assert_true(person.find_children("*", "CollisionObject2D", true, false).is_empty())
		assert_true(not person is Interactable, "ambient people aren't interactive")
	Density.call(&"set_id", &"off")
	await physics_frames(10)


func test_the_street_has_its_zones_marks_and_map() -> void:
	var level: Level = await _open(STREET, &"q14")
	var zones: Array[String] = []
	for zone: Node in tree.get_nodes_in_group(&"audio_zones"):
		zones.append(String(zone.get(&"zone_id")))
	for id: String in ["subway_entrance", "bus_stop", "main_and_roosevelt", "restaurant_exhaust",
			"loading_court", "lirr_crossing"]:
		assert_true(zones.has(id), id)
	var hood: Neighborhood = Neighborhood.for_level(ARCADE + "arcade_second.tscn")
	assert_true(hood != null and hood.id == &"flushing")
	assert_eq(hood.place_of_room(ARCADE + "arcade_second.tscn")["id"], "arcade")
	assert_eq(hood.marks.size(), 4)
	var map: NeighborhoodMap = null
	for child: Node in level.get_children():
		if child is NeighborhoodMap:
			map = child
	assert_true(map != null)
	map.open()
	await physics_frames(3)
	assert_true(map.is_open())
	map.close()


func test_the_walk_from_northern_to_kissena_takes_two_to_three_minutes() -> void:
	var hood: Neighborhood = Neighborhood.for_level(STREET)
	var north: float = hood.find_street("Northern Blvd".to_snake_case())["points"][0].y
	var south: float = hood.find_street("41st Ave".to_snake_case())["points"][0].y
	var player: Player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate()
	var seconds: float = (south - north) * Neighborhood.TILE / player.move_speed
	player.free()
	assert_true(seconds > 120.0 and seconds < 180.0, "%.0f s" % seconds)


func test_a_test_fight_comes_back_to_the_same_spot_and_the_music_returns() -> void:
	var level: Level = await _open(STREET, &"q14")
	var at: Vector2 = level.player.global_position
	GameState.start_encounter(load("res://data/dev/flushing/two.tres") as EncounterData, at, Vector2.LEFT)
	var back: String = GameState.finish_encounter(true)
	assert_eq(back, STREET)
	tree.change_scene_to_file(back)
	level = await _wait_for(back)
	assert_vec_almost_eq(level.player.global_position, at, 2.0)
	assert_eq(MusicManager.get_current_key(), &"cash_only")


func test_flushing_storefronts_have_art_and_overtime_keeps_its_map_key() -> void:
	var level := await _open(STREET, &"q14")
	var fronts: Dictionary = load("res://src/world/neighborhood/flushing_front.gd").FRONTS
	for key: String in fronts:
		var front := level.get_node("World/"+key) as QueensFront
		assert_true(front != null and front.get_script() == load("res://src/world/neighborhood/flushing_front.gd"),key)
		assert_true(absf(front.width - fronts[key].get_width()) <= 8.0,key)
	assert_eq(level.get_node(^"World/Door_modells/Prompt").get(&"prompt_verb"), "Enter Overtime Sports")
	assert_eq(level.get_node(^"World/Modells").get(&"sign_text"),"OVERTIME SPORTS")
	var hood: Neighborhood = load("res://data/neighborhoods/flushing.tres")
	var sports := hood.places.filter(func(place: Dictionary) -> bool: return place["id"] == "modells")
	assert_eq(sports.size(), 1)
	assert_eq(sports[0]["name"], "Overtime Sports")


func _feet_apart(level: Level) -> Vector2:
	return (level.get_node(^"World/Alex") as Node2D).global_position - level.player.global_position


func test_stepping_off_the_q14_shows_both_brothers_clear_of_the_pole() -> void:
	var level: Level = await _open(STREET, &"q14")
	await physics_frames(40)
	assert_true(_feet_apart(level).x >= 48.0 and absf(_feet_apart(level).y) < 8.0, "side by side, Sergio west")
	var alex: Vector2 = (level.get_node(^"World/Alex") as Node2D).global_position
	var pole: Vector2 = (level.get_node(^"World/BusStop1") as Node2D).global_position
	assert_true(alex.x + 30.0 <= pole.x - 12.0, "Alex clear of the pole")
	var traffic: TrafficDirector = level.get_node(^"World/Traffic")
	assert_true(traffic.vehicle_count() > 0, "the street is already busy")
	assert_true(level.get_node(^"World/Pedestrians").call(&"near_count") > 4)


func test_only_a_real_ride_stages_a_departing_bus_and_nothing_is_saved() -> void:
	BusService.just_arrived = false
	var level: Level = await _open(STREET, &"q14")
	assert_true(not _has_bus(level), "a fresh arrival without a ride has none")
	BusService.just_arrived = true
	level = await _open(WHITESTONE, &"q14")
	BusService.just_arrived = true
	level = await _open(STREET, &"q14")
	assert_true(_has_bus(level))
	assert_true(not BusService.just_arrived, "spent")
	var saved: String = JSON.stringify(SaveGame.snapshot(GameState, level.player.global_position, level.player.facing))
	for word: String in ["traffic", "vehicle", "vendor", "browser"]:
		assert_true(not saved.to_lower().contains(word), word)


func _has_bus(level: Level) -> bool:
	var traffic: TrafficDirector = level.get_node(^"World/Traffic")
	for vehicle: Node2D in traffic.lanes["roosevelt_eb"]:
		if vehicle.id == "q14":
			return true
	return false


func test_a_saved_spot_by_the_stop_is_left_where_it_was() -> void:
	GameState.join_party(&"alex")
	GameState.set_location(STREET, &"q14")
	GameState.has_return_point = true
	GameState.return_position = Vector2(19000, 17920)
	GameState.return_facing = Vector2.LEFT
	tree.change_scene_to_file(STREET)
	var level: Level = await _wait_for(STREET)
	assert_eq(level.player.global_position, Vector2(19000, 17920))


func test_the_arcade_counters_are_staffed_whatever_the_crowd() -> void:
	for row: Array in [[&"off", 0], [&"low", 1], [&"normal", 2], [&"high", 3]]:
		Density.call(&"set_id", row[0])
		var level: Level = await _open(ARCADE + "arcade_ground.tscn", &"front")
		var world: Node = level.get_node(^"World")
		for id: String in ["watches", "music", "phones", "bags"]:
			var staff: Node2D = world.get_node("Staff_" + id)
			var counter: Node2D = world.get_node("Counter_" + id)
			assert_true(staff.position.y < counter.position.y, "behind the counter")
		var browsers: Array = world.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Browser"))
		assert_eq(browsers.size(), row[1], String(row[0]))
		for i: int in 600:
			for person: Node2D in browsers:
				assert_true(person.position.x <= 336.0 or person.position.x >= 528.0, "the aisle stays clear")
			if i % 100 == 0:
				await physics_frames(1)
			level._physics_process(0.1)


func test_overlapping_sound_beds_keep_one_lead_and_one_quiet() -> void:
	var zones: Array[AudioZone] = []
	for id: StringName in [&"main_and_roosevelt", &"subway_entrance", &"subway_entrance", &"bus_stop"]:
		var zone := AudioZone.new()
		zone.zone_id = id
		tree.root.add_child(zone)
		zone.enter()
		zones.append(zone)
	var levels: Dictionary = AudioZone.levels()
	assert_eq(levels[zones[1]], 0.0)
	assert_eq(levels[zones[2]], AudioZone.SILENT_DB, "never the same bed twice")
	assert_eq(levels[zones[3]], AudioZone.SECOND_DB)
	assert_eq(levels[zones[0]], AudioZone.SILENT_DB)
	for zone: AudioZone in zones:
		zone.free()
	assert_true(AudioZone.levels().is_empty(), "leaving the scene lets go")


func test_passers_by_do_not_stand_over_the_brothers_at_the_stop() -> void:
	TrafficDirector.qa_seed = 2002
	var level: Level = await _open(STREET, &"q14")
	var party: Array[Node2D] = [level.player, level.get_node(^"World/Alex") as Node2D]
	var crowd: Node = level.get_node(^"World/Pedestrians")
	var run: Dictionary = {}
	var longest: int = 0
	for i: int in 600:
		await tree.physics_frame
		for person: Node2D in crowd.get_children():
			var covering: bool = party.any(func(who: Node2D) -> bool:
				var gap: Vector2 = person.global_position - who.global_position
				return absf(gap.x) < 30.0 and gap.y > 0.0 and gap.y < 56.0)
			run[person] = int(run.get(person, 0)) + 1 if covering else 0
			longest = maxi(longest, run[person])
	assert_true(longest <= 30, "nobody hides a brother for over half a second: %d ticks" % longest)
	TrafficDirector.qa_seed = 0


func test_the_arcade_wears_its_art_and_the_vendors_reach() -> void:
	Density.call(&"set_id", &"normal")
	var level: Level = await _open(ARCADE + "arcade_ground.tscn", &"front")
	assert_true(level.get(&"_floor_wear") != null, "the floor texture is held, not loaded while drawing")
	var world: Node = level.get_node(^"World")
	for id: String in ["watches", "music", "phones", "bags"]:
		assert_true(world.has_node("Counter_" + id + "_props"), id)
		var sprite := world.get_node("Staff_" + id).get_child(0) as AnimatedSprite2D
		assert_eq(sprite.sprite_frames.get_frame_count(&"reach_s"), 4, id)
		assert_eq(sprite.sprite_frames.get_frame_count(&"idle_s"), 4, id)
	var vendor := world.get_node("Staff_watches").get_child(0) as AnimatedSprite2D
	level._physics_process(3.0)
	assert_eq(vendor.animation, &"reach_s")


func test_a_counter_purchase_and_position_survive_continue() -> void:
	var path: String = SHOPS + "wushu_tea.tscn"
	var room: Level = await _open(path, &"entrance")
	var at := Vector2(320, 194)
	room.player.global_position = at
	room.player.facing = Vector2.UP
	await physics_frames(3)
	var tea: ItemData = load("res://data/items/chillsteep_peach.tres")
	var count: int = GameState.inventory.get_count(tea)
	GameState.add_money(tea.price)
	var cash: int = GameState.money
	assert_true(room.player.try_interact())
	await physics_frames(3)
	Input.action_press(&"interact")
	await tree.physics_frame
	Input.action_release(&"interact")
	await physics_frames(3)
	assert_eq(GameState.money, cash - tea.price)
	assert_eq(GameState.inventory.get_count(tea), count + 1)
	room.shop_menu.close()
	var real: String = SaveGame.path
	SaveGame.path = "user://test_flushing_shop.json"
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, room.player.global_position, room.player.facing)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	SaveGame.delete()
	SaveGame.path = real
	assert_eq(GameState.level_path, path)
	tree.change_scene_to_file(GameState.level_path)
	await tree.scene_changed
	room = await _wait_for(path)
	assert_eq(room.player.global_position, at)
	assert_eq(GameState.money, cash - tea.price)
	assert_eq(GameState.inventory.get_count(tea), count + 1)
	assert_true(room.player.controls_enabled and not room.shop_menu.is_open())


func test_marlowes_has_two_walkable_departments_and_a_clear_aisle() -> void:
	var room: Level = await _open(SHOPS + "marlowes.tscn", &"entrance")
	var player: Player = room.player
	var origin: Vector2 = player.position
	await _hold_action(&"move_up", 90)
	assert_true(player.position.y < 215, "clear from the mat to the counters")
	for side: int in [-1, 1]:
		var left: bool = side == -1
		await _hold_action(&"move_left" if left else &"move_right", 84)
		await _hold_action(&"move_up", 16)
		var counter: Node = room.get_node("World/Counter" if left else "World/Counter2")
		assert_eq(player.find_interact_target(), counter)
		assert_true(player.position.y >= 184, "the desk stops the player")
		assert_true(player.try_interact())
		await physics_frames(3)
		var stock: PackedStringArray = room.shop_menu.get_options()
		assert_true(stock[0].begins_with("Heavyweight hoodie" if left else "Lucky chain"))
		var cash: int = GameState.money
		var item: ItemData = load("res://data/equipment/clothing/heavyweight_hoodie.tres" if left
				else "res://data/equipment/lucky_chain.tres")
		GameState.add_money(item.price)
		await _hold_action(&"interact", 1)
		assert_eq(GameState.money, cash)
		assert_true(GameState.party.owns(item))
		room.shop_menu.close()
		await _hold_action(&"move_down", 6)
		await _hold_action(&"move_right" if left else &"move_left", 84)
		assert_true(absf(player.position.x - origin.x) < 6)
	await _hold_action(&"move_down", 86)
	assert_true(player.position.distance_to(origin) < 12, "back at the entrance")


func _hold_action(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await physics_frames(ticks)
	Input.action_release(action)
	await physics_frames(3)


func test_marlowes_music_and_banter_rotate_only_on_completed_visits() -> void:
	var path: String = SHOPS + "marlowes.tscn"
	var old_mute: bool = MusicManager.muted
	var old_volume: float = MusicManager.music_volume
	MusicManager.muted = false
	MusicManager.music_volume = 1.0
	var room: Level = await _open(path, &"entrance")
	assert_eq(MusicManager.get_current_key(), &"hold_the_door")
	await physics_frames(192)
	var aside: CanvasLayer = room.get_node("MarlowesBanter")
	assert_eq(aside.get(&"_speaker").text, "Sergio")
	assert_true(GameState.party.get_member(&"darius") == null)
	assert_eq(GameState.get_flag(&"marlowes_next_exchange", 0), 0)
	GameState.join_party(&"darius")
	assert_true(not GameState.travel.is_present(&"darius"), "joined, not walking here")
	GameState.travel.join(&"darius")
	for visit: int in 4:
		room = await _open(path, &"entrance")
		await physics_frames(192)
		aside = room.get_node("MarlowesBanter")
		assert_true(aside.visible and room.player.controls_enabled)
		assert_eq(aside.get(&"_speaker").text, "Sergio" if visit == 1 else "Darius")
		assert_eq(GameState.get_flag(&"marlowes_next_exchange", 0), visit % 3)
		await physics_frames(176)
		assert_eq(aside.get(&"_speaker").text, "Darius" if visit == 1 else "Sergio")
		assert_eq(GameState.get_flag(&"marlowes_next_exchange"), (visit + 1) % 3)
		if visit == 0 or visit == 3:
			assert_eq(aside.get(&"_line").text, "Hold the door.")
		await physics_frames(180)
		assert_true(not room.has_node("MarlowesBanter"))
	var snap: Dictionary = SaveGame.snapshot(GameState, room.player.position, Vector2.UP)
	GameState.reset()
	assert_true(SaveGame.restore(GameState, snap))
	tree.change_scene_to_file(path)
	await tree.scene_changed
	room = await _wait_for(path)
	assert_true(not room.has_node("MarlowesBanter"))
	assert_eq(GameState.get_flag(&"marlowes_next_exchange"), 1)
	assert_eq(MusicManager.get_current_key(), &"hold_the_door")
	room = await _through(room, "ExitDoor")
	assert_eq(MusicManager.get_current_key(), &"cash_only")
	MusicManager.muted = true
	room = await _open(path, &"entrance")
	assert_true(not room.has_node("MarlowesBanter"))
	assert_eq(GameState.get_flag(&"marlowes_next_exchange"), 1)
	MusicManager.muted = old_mute
	MusicManager.music_volume = old_volume
