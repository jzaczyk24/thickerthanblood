extends TestCase
## Audit of what walking around Whitestone depends on and the other tests
## don't pin down: the camera stops at the map's edges, every way through has
## a way back, rooms have a drawn way out, the map's markers sit on the real
## doors and the music carries through them. (Walking every Whitestone exit
## is in test_exploration_pad.gd; spawns, walls and reachability are
## [WorldValidator]'s.)

const HOOD: String = "res://data/neighborhoods/whitestone.tres"
## How far, in tiles, a map marker may sit from the door it stands for.
const MARKER_TILES: float = 4.0


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _scenes() -> PackedStringArray:
	var hood: Neighborhood = load(HOOD)
	var out := PackedStringArray()
	for map_id: String in hood.maps:
		out.append(hood.maps[map_id]["scene"])
	for place: Dictionary in hood.places:
		if place["interior"] != "":
			out.append(place["interior"])
	return out


func _doors(level: Node) -> Array[Door]:
	var out: Array[Door] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is Door:
			out.append(node)
	return out


## The level's extent in pixels: every tile layer's cells together.
func _tile_rect(level: Node) -> Rect2:
	var total := Rect2()
	for node: Node in level.find_children("*", "TileMapLayer", true, false):
		var layer: TileMapLayer = node
		var used: Rect2i = layer.get_used_rect()
		if used.size == Vector2i.ZERO or layer.tile_set == null:
			continue
		var tile: Vector2 = Vector2(layer.tile_set.tile_size)
		var rect := Rect2(layer.position + Vector2(used.position) * tile, Vector2(used.size) * tile)
		total = rect if total.size == Vector2.ZERO else total.merge(rect)
	return total


func test_around_a_small_room_is_black_not_grey() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"), Color.BLACK)


func test_the_camera_never_shows_past_the_map() -> void:
	var hood: Neighborhood = load(HOOD)
	var view := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	for path: String in _scenes():
		var level: Node = (load(path) as PackedScene).instantiate()
		var camera: Camera2D = level.get_node(^"%GameCamera")
		var limits := Rect2(camera.limit_left, camera.limit_top,
				camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
		var name_: String = path.get_file()
		# Rooms smaller than the screen are centred; streets never are.
		var small: bool = limits.size.x < view.x or limits.size.y < view.y
		assert_true(not small or hood.map_id_of(path) == "", "%s: a street smaller than the screen" % name_)
		assert_true(_tile_rect(level).grow(0.5).encloses(limits),
				"%s: camera %s shows past the tiles %s" % [name_, limits, _tile_rect(level)])
		var map_id: String = hood.map_id_of(path)
		if map_id != "":
			assert_eq(limits.size, Vector2(hood.maps[map_id]["size"] as Vector2i) * Neighborhood.TILE,
					"%s: camera matches the table's size" % name_)
		level.free()


func test_every_exit_has_a_way_back() -> void:
	var targets: Dictionary[String, PackedStringArray] = {}
	for path: String in _scenes():
		var level: Node = (load(path) as PackedScene).instantiate()
		var to := PackedStringArray()
		for door: Door in _doors(level):
			to.append(door.target_level)
		targets[path] = to
		assert_true(not to.is_empty(), "%s: no way out" % path.get_file())
		level.free()
	for from: String in targets:
		for to: String in targets[from]:
			assert_true(targets.has(to), "%s leads outside the neighborhood: %s" % [from.get_file(), to])
			if targets.has(to):
				assert_true(targets[to].has(from), "%s -> %s is one way" % [from.get_file(), to.get_file()])


func test_every_room_draws_its_way_out_where_the_exit_is() -> void:
	var hood: Neighborhood = load(HOOD)
	for place: Dictionary in hood.places:
		if place["interior"] == "":
			continue
		var level: Node = (load(place["interior"]) as PackedScene).instantiate()
		var shells: Array[Node] = level.find_children("*", "Node2D", true, false).filter(
				func(n: Node) -> bool: return n is InteriorShell)
		assert_eq(shells.size(), 1, "%s: a drawn shell" % place["id"])
		for door: Door in _doors(level):
			var shape: CollisionShape2D = door.get_child(0)
			var half: float = (shape.shape as RectangleShape2D).size.x / 2.0
			var center: float = door.position.x + shape.position.x
			var drawn: float = float(shells[0].get(&"door_left")) if shells.size() == 1 else -INF
			# The drawn doorway is two tiles from door_left, in pixels.
			assert_true(absf(drawn + Neighborhood.TILE - center) <= half,
					"%s: exit at x=%.0f, door drawn from %.0f" % [place["id"], center, drawn])
		level.free()


func test_map_markers_sit_on_their_doors() -> void:
	var hood: Neighborhood = load(HOOD)
	for place: Dictionary in hood.places:
		if place["interior"] == "":
			continue
		var level: Node = (load(hood.maps[place["map"]]["scene"]) as PackedScene).instantiate()
		var marker: Vector2 = (Vector2(place["cell"] as Vector2i) + Vector2(0.5, 0.5)) * Neighborhood.TILE
		var found: bool = false
		for door: Door in _doors(level):
			if door.target_level == place["interior"]:
				found = true
				var at: Vector2 = door.position + (door.get_child(0) as CollisionShape2D).position
				assert_true(at.distance_to(marker) <= MARKER_TILES * Neighborhood.TILE,
						"%s: marker %s, door %s" % [place["id"], marker, at])
		assert_true(found, "%s has no door on %s" % [place["id"], place["map"]])
		level.free()


func _go(path: String, spawn: StringName) -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 120:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path \
				and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.physics_frame
	fail("never reached %s" % path.get_file())
	return null


## Through every way out and into its arrival, the street's cue keeps playing
## (the same cue, so [MusicManager] never restarts it).
func test_music_carries_through_every_exit() -> void:
	var hood: Neighborhood = load(HOOD)
	var started: Array[StringName] = []
	var note := func(key: StringName) -> void: started.append(key)
	var links: Array[Array] = []
	for path: String in _scenes():
		var level: Node = (load(path) as PackedScene).instantiate()
		for door: Door in _doors(level):
			links.append([path, door.target_level, door.target_spawn])
		level.free()
	await _go(hood.maps["150th"]["scene"], &"arrival")
	assert_eq(MusicManager.get_current_key(), hood.music_cue, "the street's cue")
	MusicManager.cue_started.connect(note)
	for link: Array in links:
		await _go(link[1], link[2])
		assert_eq(MusicManager.get_current_key(), hood.music_cue,
				"%s -> %s" % [(link[0] as String).get_file(), (link[1] as String).get_file()])
	MusicManager.cue_started.disconnect(note)
	assert_eq(started.size(), 0, "restarted: %s" % str(started))
