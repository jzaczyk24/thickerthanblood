extends TestCase
## The scenic ride inserts (docs/transit/TRANSIT02.md): what they show, that
## any button skips them, and that the ride is settled and arrived once.

const Transit: GDScript = preload("res://src/dev/transit.gd")
const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const FOUR: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]
var _save: String
var _presents: Callable
var _arrivals: int = 0


func before_each() -> void:
	_save = SaveGame.path
	_presents = TransitInsert.presents
	TransitInsert.presents = func() -> bool: return true
	_arrivals = 0


func after_each() -> void:
	if TransitInsert.running():
		TransitInsert.current.free()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.paused = false
	TransitInsert.presents = _presents
	SaveGame.delete()
	DevBuild.leave()
	SaveGame.path = _save
	BusService.just_arrived = false
	MusicManager.stop(0.0)
	GameState.reset()


func _arrived() -> void:
	_arrivals += 1


func _open(path: String) -> Level:
	tree.change_scene_to_file(path)
	for i: int in 240:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == path \
				and tree.current_scene.is_node_ready():
			break
	await physics_frames(5)
	return tree.current_scene as Level


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


## Waits out an arrival and checks the ground under all four. [param beside]:
## this arrival stands them side by side (the production Q14 home does not).
func _arrive(path: String, what: String, beside: bool = true) -> Level:
	for i: int in 600:
		await tree.physics_frame
		if not TransitInsert.running() and tree.current_scene != null \
				and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			break
	await physics_frames(20)
	var level := tree.current_scene as Level
	assert_eq(level.scene_file_path, path, what)
	assert_true(not tree.paused and level.player.controls_enabled, what + ": controls")
	assert_true(not level.dialogue_box.is_open(), what + ": no box")
	assert_eq(level.field_party.active().size(), 3, what + ": followers")
	var stood: Array[Vector2] = [level.player.global_position]
	for each: Node2D in level.field_party.active() if beside else []:
		for other: Vector2 in stood:
			var gap: Vector2 = (each.global_position - other).abs()
			assert_true(gap.x >= Follower.CROWDED.x or gap.y >= Follower.CROWDED.y, what + ": side by side")
		stood.append(each.global_position)
	# The leader by his own body; the others by the floor a follower takes up
	# ([constant Follower.FEET]).
	assert_true(not level.player.test_move(level.player.global_transform, Vector2.ZERO, null, 0.08, true),
			what + ": leader clear")
	var box := RectangleShape2D.new()
	box.size = Follower.FEET
	for each: Node2D in level.field_party.active():
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = box
		query.transform = Transform2D(0.0, each.global_position + Vector2(0.0, -Follower.FEET_LIFT))
		query.collision_mask = level.player.collision_mask
		query.exclude = [level.player.get_rid()]
		assert_true(level.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(),
				what + ": follower clear at %s" % each.global_position)
	return level


func _choose(level: Level, node: String, index: int) -> void:
	var target := level.get_node("World/" + node) as Interactable
	level.player.global_position = target.global_position + Vector2(0, 26)
	level.player.facing = Vector2.UP
	await physics_frames(2)
	assert_true(level.player.try_interact(), node)
	assert_true(level.dialogue_box.is_choosing(), "boarding " + node)
	level.dialogue_box.call(&"_select", index)
	level.dialogue_box.call(&"_confirm")
	await physics_frames(1)


func test_every_trip_has_its_art_a_line_and_a_place() -> void:
	var table: Dictionary = TransitInsert.data()
	var used: Dictionary = {}
	for trip: String in table["trips"]:
		var plates: Array = table["trips"][trip]
		assert_true(plates.size() >= 1 and plates.size() <= 3, trip + " is short")
		for plate: String in plates:
			used[plate] = true
			assert_true(ResourceLoader.exists(TransitInsert.ART % plate), plate)
			var texture := load(TransitInsert.ART % plate) as Texture2D
			assert_eq(texture.get_size(), Vector2(640, 360), plate)
			if not plate in ["bus", "q44", "whitestone"]:
				assert_true(not TransitInsert.badges(plate, "7").is_empty(), plate + " badge")
		assert_true(table["places"].has(trip.get_slice(">", 1)), trip + " place")
	assert_eq(used.size(), 18, "every plate is shown by some trip")


func test_every_choice_on_the_platforms_has_an_insert() -> void:
	var trips: Dictionary = TransitInsert.data()["trips"]
	var seen: Array[String] = []
	var choices: Dictionary = Transit.TRAINS.duplicate(true)
	# The Q44 poles (Transit.setup) and the Jamaica return.
	choices["flushing_pole"] = {"jamaica": "Q44 to Jamaica", "whitestone": "Q44 to Whitestone"}
	choices["whitestone_pole"] = {"jamaica": "Q44 to Jamaica", "main": "Q44 to Flushing"}
	for from: String in choices:
		for to: String in choices[from]:
			var shown: Dictionary = Transit.presentation(from.trim_suffix("_pole"), to, choices[from][to])
			assert_true(trips.has(shown["trip"]), "%s to %s: %s" % [from, to, shown["trip"]])
			seen.append(shown["trip"])
	assert_true(seen.has("flushing>jamaica") and seen.has("jamaica>flushing"), "Q44 reads as the bus")
	assert_eq(Transit.presentation("jamaica", "jackson", "E to Jackson Heights")["line"], "E")
	assert_eq(Transit.presentation("jackson", "jamaica", "Transfer to E for Jamaica")["line"], "E")


func test_it_holds_the_world_ignores_the_held_press_and_arrives_once() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	TransitInsert.depart(tree, "main>astoria", "7", "astoria", _arrived)
	var insert: TransitInsert = TransitInsert.current
	assert_true(insert != null and tree.paused)
	TransitInsert.depart(tree, "lic>main", "7", "main", _arrived)
	assert_eq(TransitInsert.current, insert, "one ride at a time")
	await physics_frames(10)
	assert_eq(_arrivals, 0, "the held confirm doesn't skip")
	assert_eq(insert.index, 0)
	Input.action_release(&"interact")
	await physics_frames(2)
	for i: int in 400:
		await tree.physics_frame
		if not TransitInsert.running():
			break
	await physics_frames(3)
	assert_eq(_arrivals, 1, "played out")
	assert_true(not tree.paused)


func test_cancel_or_confirm_skips_and_hammering_arrives_once() -> void:
	for action: StringName in [&"interact", &"cancel", &"menu_open"]:
		_arrivals = 0
		TransitInsert.depart(tree, "jackson>jamaica", "E", "jamaica", _arrived)
		await physics_frames(3)
		await _tap(action)
		for i: int in 4:
			await _tap(&"interact")
			await _tap(&"cancel")
		assert_eq(_arrivals, 1, action)
		assert_true(not TransitInsert.running() and not tree.paused, action)


func test_off_or_unknown_trips_arrive_at_once() -> void:
	TransitInsert.depart(tree, "nowhere>else", "7", "main", _arrived)
	assert_true(not TransitInsert.running() and not tree.paused)
	TransitInsert.presents = func() -> bool: return false
	TransitInsert.depart(tree, "main>lic", "7", "lic", _arrived)
	assert_true(not TransitInsert.running() and not tree.paused)
	await tree.process_frame
	assert_eq(_arrivals, 2)


func test_the_q14_is_settled_before_the_insert_and_a_second_boarding_does_nothing() -> void:
	var path: String = Slices.start_custom(&"whitestone", FOUR, &"player")
	var level: Level = await _open(path)
	var bus: BusService = level.get_node(^"BusService")
	var money: int = GameState.money
	var flushing: String = String(BusService.find("flushing")["scene"])
	bus.ride()
	assert_true(TransitInsert.running())
	assert_eq(TransitInsert.current.plates, PackedStringArray(["whitestone", "bus"]))
	assert_eq(GameState.level_path, flushing)
	assert_true(GameState.is_flag_set(BusService.BY_BUS_FLAG))
	bus.ride()
	assert_eq(tree.current_scene, level, "not there yet")
	await physics_frames(2)
	await _tap(&"cancel")
	level = await _arrive(flushing, "Q14 to Flushing")
	assert_eq(GameState.money, money)
	(level.get_node(^"BusService") as BusService).ride()
	await physics_frames(2)
	await _tap(&"interact")
	level = await _arrive(String(BusService.find("whitestone")["scene"]), "Q14 back", false)
	assert_true(not GameState.is_flag_set(BusService.BY_BUS_FLAG))


## Four walking: every Main Street door, both transfers both ways, the Q44,
## "Stay here", then Continue in the far neighborhood.
func test_doors_transfers_and_continue() -> void:
	var path: String = Slices.start_custom(&"flushing", FOUR, &"tina")
	var slot: String = SaveGame.path
	var slice: StringName = DevBuild.slice
	var street: String = path
	var level: Level = await _open(path)
	var money: int = GameState.money
	var line: Array[StringName] = GameState.travel.present()
	var jackson: String = Transit.STOPS["jackson"][1]
	for door: int in range(1, 5):
		await _choose(level, "SubwayDoor%d" % door, 3)
		assert_true(not TransitInsert.running(), "Stay here")
		assert_eq(tree.current_scene, level)
		await _choose(level, "SubwayDoor%d" % door, 0)
		assert_true(TransitInsert.running(), "door %d" % door)
		await _tap(&"interact")
		level = await _arrive(jackson, "door %d to Jackson Heights" % door)
		# 7 back to Flushing.
		await _choose(level, "TransitReturn", 0)
		await _tap(&"cancel")
		level = await _arrive(street, "back to Main St")
		assert_eq(GameState.spawn, &"train")
	# [from stop, node, choice, to stop]: the 7/N change in LIC both ways and
	# the 7/E change in Jackson Heights both ways, then the Q44.
	var legs: Array[Array] = [
		["SubwayDoor1", 2, "astoria"], ["TransitReturn", 1, "main"],
		["SubwayDoor2", 0, "jackson"], ["TransitReturn", 2, "jamaica"],
		["TransitReturn", 0, "jackson"], ["TransitReturn", 1, "lic"],
		["TransitReturn", 2, "astoria"], ["TransitReturn", 0, "lic"],
		["TransitReturn", 1, "jackson"], ["TransitReturn", 2, "jamaica"],
		["TransitReturn", 1, "main"],
		["BusStop2/Interactable", 0, "jamaica"], ["TransitReturn", 2, "whitestone"],
	]
	for leg: Array in legs:
		var to: String = leg[2]
		await _choose(level, leg[0], leg[1])
		assert_true(TransitInsert.running(), "insert to " + to)
		await _tap(&"cancel")
		level = await _arrive(Transit.STOPS[to][1], "%s to %s" % [leg[0], to])
		assert_eq(GameState.travel.present(), line, to)
		assert_eq(GameState.money, money, to)
		assert_eq(DevBuild.slice, slice, to)
		assert_eq(SaveGame.path, slot, to)
	# Out to Jamaica again and Continue there.
	var pole: String = ""
	for node: Node in level.get_node(^"World").get_children():
		if node is BusStop and "Q44" in (node as BusStop).routes:
			pole = String(node.name) + "/Interactable"
	await _choose(level, pole, 0)
	assert_true(TransitInsert.running(), "Q44 from Whitestone")
	await _tap(&"cancel")
	level = await _arrive(Transit.STOPS["jamaica"][1], "Q44 from Whitestone")
	var at: Vector2 = level.player.global_position
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, at, level.player.facing)))
	var scene: String = Slices.resume_custom(&"flushing")
	assert_eq(scene, Transit.STOPS["jamaica"][1])
	level = await _open(scene)
	assert_eq(level.player.global_position, at)
	assert_eq(GameState.travel.present(), line)
	assert_true(not TransitInsert.running(), "Continue has no insert")


func test_the_dev_menu_previews_without_travelling() -> void:
	var select: Control = (load("res://src/dev/dev_select.tscn") as PackedScene).instantiate()
	scratch.add_child(select)
	var rows: Array = select.get(&"rows")
	var row: int = rows.map(func(each: Dictionary) -> String: return each["label"]).find("Transit sequences")
	assert_true(row >= 0)
	select.call(&"choose", row)
	rows = select.get(&"rows")
	assert_eq(rows.size(), 11, "ten routes and Back")
	var before: String = GameState.level_path
	for i: int in rows.size() - 1:
		select.call(&"choose", i)
		assert_true(TransitInsert.running(), rows[i]["label"])
		await physics_frames(2)
		await _tap(&"cancel")
		assert_true(not TransitInsert.running())
	assert_eq(GameState.level_path, before)
