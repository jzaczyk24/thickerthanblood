extends TestCase
## The DiStefano estate in Malba (ADR 0051): every way walked both ways on a
## pad's left stick, the whole floor reachable, the three years, the car,
## saves and the development switches.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const MalbaDev: GDScript = preload("res://src/dev/malba_dev.gd")
const Page: GDScript = preload("res://src/dev/dev_pause.gd")
const ERAS: Array[StringName] = [&"1990", &"2002", &"after"]
## Grid step for the reachability walk, in pixels.
const STEP: float = 6.0

var _save: String


func before_each() -> void:
	_save = SaveGame.path
	SaveGame.path = "user://test_malba.json"
	GameState.reset()


func after_each() -> void:
	_stick(Vector2.ZERO)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.paused = false
	DevBuild.leave()
	MalbaDev.call(&"reset")
	MusicManager.stop(0.0)
	SaveGame.delete()
	SaveGame.path = _save
	GameState.reset()


## Puts the story in [param era].
func _story(era: StringName) -> void:
	GameState.reset()
	match era:
		&"1990":
			GameState.set_flag(PrologueScene.STAGE_FLAG, "evening")
		&"2002":
			GameState.set_flag(PrologueScene.STAGE_FLAG, "done")
			GameState.set_flag(&"pro_complete")
		&"after":
			GameState.set_flag(&"pro_complete")
			GameState.set_flag(EstateRoom.ETTORE_DEAD_FLAG)


func _stick(way: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_LEFT_X, way.x], [JOY_AXIS_LEFT_Y, way.y]]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis[0]
		event.axis_value = axis[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _arrive(path: String, not_id: int = 0) -> Level:
	for tick: int in 300:
		await tree.process_frame
		var now: Node = tree.current_scene
		if now != null and now.scene_file_path == path and now.get_instance_id() != not_id:
			await physics_frames(3)
			return now as Level
	fail("did not arrive at " + path)
	return null


func _open(id: String, spawn: StringName = &"") -> EstateRoom:
	GameState.set_location(EstatePlan.scene(id), spawn)
	var before: int = 0 if tree.current_scene == null else tree.current_scene.get_instance_id()
	tree.change_scene_to_file(EstatePlan.scene(id))
	return await _arrive(EstatePlan.scene(id), before) as EstateRoom


func _clear_of_walls(level: Level, label: String) -> void:
	assert_true(not level.player.test_move(level.player.global_transform, Vector2.ZERO, null, 0.08, true),
			"%s: the player stands clear" % label)


func test_the_plan_joins_thirteen_places_with_fourteen_ways() -> void:
	assert_eq(EstatePlan.ROOMS.size(), 13)
	assert_eq(EstatePlan.LINKS.size(), 14)
	var seen: Array[String] = ["gate"]
	for id: String in seen:
		for way: Dictionary in EstatePlan.ways(id):
			if not seen.has(way["to"]):
				seen.append(way["to"])
	assert_eq(seen.size(), 13, "all reachable from the gate")
	for entry: Dictionary in EstatePlan.ROOMS:
		assert_true(ResourceLoader.exists(EstatePlan.scene(entry["id"])), entry["id"])


## Each link, both directions, walked on the stick: 28 transitions.
func test_every_door_walks_there_and_back_on_the_stick() -> void:
	_story(&"2002")
	for link: Array in EstatePlan.LINKS:
		for end: int in [0, 3]:
			var from: String = link[end]
			var to: String = link[3 - end]
			var label: String = from + " to " + to
			var level: EstateRoom = await _open(from, StringName("from_" + to))
			if level == null:
				return
			_clear_of_walls(level, label)
			await physics_frames(30)
			assert_eq(tree.current_scene, level, label + ": arriving doesn't bounce back")
			var old: int = level.get_instance_id()
			_stick(link[end + 2])
			var next: EstateRoom = await _arrive(EstatePlan.scene(to), old) as EstateRoom
			_stick(Vector2.ZERO)
			if next == null:
				return
			assert_eq(GameState.spawn, StringName("from_" + from), label)
			_clear_of_walls(next, label)
			assert_true(next.player.controls_enabled, label)
			var alex: Follower = next.get_node(^"World/Alex")
			await physics_frames(40)
			assert_true(alex.visible and alex.leader == next.player, label + ": Alex follows")
			assert_true(alex.global_position.distance_to(next.player.global_position) < 90.0, label + ": Alex is close")
			assert_eq(tree.current_scene, next, label + ": stays")


## Walking the collision itself: from any door of a place to every other.
func test_every_door_can_be_reached_from_every_other() -> void:
	_story(&"2002")
	for entry: Dictionary in EstatePlan.ROOMS:
		var id: String = entry["id"]
		var ways: Array[Dictionary] = EstatePlan.ways(id)
		var level: EstateRoom = await _open(id, StringName("from_" + String(ways[0]["to"])))
		if level == null:
			return
		var player: Player = level.player
		var start: Vector2 = player.global_position
		var seen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
		var queue: Array[Vector2i] = [Vector2i.ZERO]
		var next: int = 0
		while next < queue.size():
			var cell: Vector2i = queue[next]
			next += 1
			var from := Transform2D(0.0, start + Vector2(cell) * STEP)
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var there: Vector2i = cell + way
				var at: Vector2 = start + Vector2(there) * STEP
				if seen.has(there) or at.x < 0.0 or at.x > 640.0 or at.y < 0.0 or at.y > 360.0:
					continue
				if not player.test_move(from, Vector2(way) * STEP):
					seen[there] = true
					queue.append(there)
		for way: Dictionary in ways:
			var reached: bool = seen.keys().any(func(cell: Vector2i) -> bool:
				return (start + Vector2(cell) * STEP).distance_to(way["spot"]) <= STEP * 1.5)
			assert_true(reached, "%s: the way to %s" % [id, way["to"]])


func test_the_story_picks_the_year() -> void:
	for era: StringName in ERAS:
		_story(era)
		assert_eq(EstateRoom.story_era(), era)
	GameState.reset()
	assert_eq(EstateRoom.story_era(), &"2002", "a save with no prologue flags is 2002")
	GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
	assert_eq(EstateRoom.story_era(), &"2002")


func test_each_year_paints_every_place_and_parks_the_cars_right() -> void:
	for era: StringName in ERAS:
		_story(era)
		for entry: Dictionary in EstatePlan.ROOMS:
			var id: String = entry["id"]
			var level: EstateRoom = await _open(id)
			if level == null:
				return
			assert_eq(level.era, era, id)
			var backdrop: Sprite2D = level.get_node(^"Ground/Backdrop")
			if entry["atlas"] == "":
				assert_eq(backdrop.texture.resource_path, EstatePlan.KITCHEN_ART)
				assert_eq(level.get_node_or_null(^"World/Keys") != null, era != &"after", "keys, %s" % era)
				assert_eq(level.get_node_or_null(^"Ground/Dusk") != null, era == &"after")
			else:
				assert_true(backdrop.texture.resource_path.ends_with(
						String(entry["atlas"]) + String(EstateRoom.ATLAS_SUFFIX[era]) + ".png"), id)
			var car: StoryProp = level.get_node_or_null(^"World/DiStefanoCar") as StoryProp
			assert_eq(car != null, id == "driveway" and era != &"1990", "the coupe, %s %s" % [id, era])
			if car != null:
				assert_eq(car.art.resource_path, EstateRoom.COUPE_ART)
			assert_eq(GameState.party.get_member(&"alex") != null, era != &"1990", "Alex joins only as an adult")
			var frames: String = (level.player.get_node(^"%Sprite") as AnimatedSprite2D).sprite_frames.resource_path
			assert_eq(frames.ends_with("sergio_1990_frames.tres"), era == &"1990", id)


func test_save_and_continue_in_each_year() -> void:
	for era: StringName in ERAS:
		_story(era)
		var level: EstateRoom = await _open("sergio_room", &"from_landing")
		if level == null:
			return
		level.player.global_position = Vector2(400, 320)
		assert_true(SaveGame.write(SaveGame.snapshot(GameState, level.player.global_position, Vector2.LEFT)))
		GameState.reset()
		assert_true(SaveGame.restore(GameState, SaveGame.read()))
		assert_eq(GameState.level_path, EstatePlan.scene("sergio_room"))
		var old: int = level.get_instance_id()
		tree.change_scene_to_file(GameState.level_path)
		level = await _arrive(GameState.level_path, old) as EstateRoom
		if level == null:
			return
		assert_eq(level.era, era, "the year comes back with the save")
		assert_eq(level.player.global_position, Vector2(400, 320))
		_clear_of_walls(level, String(era))


func test_the_drive_over_and_back() -> void:
	_story(&"2002")
	tree.change_scene_to_file(WhitestoneStreet.WEST_LEVEL)
	var home: WhitestoneStreet = await _arrive(WhitestoneStreet.WEST_LEVEL) as WhitestoneStreet
	home.car_stops.drive_to_queens(&"malba")
	var gate: EstateRoom = await _arrive(EstatePlan.scene("gate")) as EstateRoom
	if gate == null:
		return
	assert_eq(GameState.spawn, &"car")
	_clear_of_walls(gate, "the gate")
	assert_eq(Neighborhood.for_level(EstatePlan.scene("kitchen")).id, &"malba")
	var driveway: EstateRoom = await _open("driveway", &"from_gate")
	driveway.player.global_position = Vector2(520, 302)
	driveway.player.facing = Vector2.UP
	await physics_frames(2)
	assert_true(driveway.player.try_interact(), "the car can be used")
	assert_true(driveway.dialogue_box.is_choosing())
	driveway.dialogue_box.call(&"_select", 0)
	driveway.dialogue_box.call(&"_confirm")
	await _arrive(WhitestoneStreet.WEST_LEVEL)
	assert_eq(GameState.spawn, &"car_west")


func test_the_development_slice_and_year_switch() -> void:
	var scene: String = Slices.call(&"start", &"malba_grounds")
	assert_eq(scene, EstatePlan.scene("gate"))
	var gate: EstateRoom = await _open("gate", &"car")
	assert_eq(gate.era, &"2002")
	assert_true(not (gate.get_node(^"DevMarkers") as Node2D).visible, "markers start off")
	var menu: RefCounted = Page.new()
	var rows: PackedStringArray = menu.call(&"rows", tree)
	menu.call(&"pick", rows.find("Malba door markers: off"), tree)
	assert_true((gate.get_node(^"DevMarkers") as Node2D).visible)
	MalbaDev.set(&"era_override", &"after")
	gate = await _open("gate", &"car")
	assert_eq(gate.era, &"after")
	assert_eq(EstateRoom.story_era(), &"2002", "the story itself is untouched")
	DevBuild.leave()
	MalbaDev.call(&"reset")
	gate = await _open("gate", &"car")
	assert_eq(gate.get_node_or_null(^"DevMarkers"), null, "none outside a development session")
