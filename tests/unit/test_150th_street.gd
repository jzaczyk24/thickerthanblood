extends TestCase
## The 150th Street level (12th Road to the Cross Island Parkway), generated
## from OpenStreetMap. The checks avoid fixed coordinates where they can, so a
## regenerated map does not break them.

const LevelScene: PackedScene = preload("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")
const TILE: int = 32
## The 150th Street centre line column, east of which runs the southbound lane.
const CENTRE_LINE_ATLAS: Vector2i = Vector2i(0, 5)
const PARKWAY_ATLAS: Vector2i = Vector2i(7, 5)
const TREES_ATLAS: Vector2i = Vector2i(2, 8)
const SIDEWALK_ATLAS: Vector2i = Vector2i(1, 0)

var level: Node
var player: Player
var ground: TileMapLayer
var buildings: TileMapLayer


func before_each() -> void:
	level = LevelScene.instantiate()
	scratch.add_child(level)
	player = level.get_node("%Player")
	ground = level.get_node("Ground")
	buildings = level.get_node("World/Buildings")
	await tree.physics_frame


func _place_player(at: Vector2) -> void:
	player.global_position = at
	player.reset_physics_interpolation()
	await tree.physics_frame


func _cell_centre(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(TILE / 2.0, TILE / 2.0)


func test_camera_wired_and_limited_to_level() -> void:
	var camera: GameCamera = level.get_node("%GameCamera")
	var size_px: Vector2i = ground.get_used_rect().size * TILE
	assert_eq(camera.target, player, "camera target")
	assert_eq(ground.get_used_rect().position, Vector2i.ZERO, "level starts at origin")
	assert_eq(camera.limit_right, size_px.x, "right limit")
	assert_eq(camera.limit_bottom, size_px.y, "bottom limit")


func test_ground_covers_level_and_is_walkable() -> void:
	var rect: Rect2i = ground.get_used_rect()
	assert_eq(ground.get_used_cells().size(), rect.size.x * rect.size.y, "no holes")
	for cell: Vector2i in ground.get_used_cells():
		if ground.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
			fail("ground tile at %s is solid" % cell)
			return


func test_every_world_tile_is_solid() -> void:
	assert_true(buildings.get_used_cells().size() > 1000, "map detail painted")
	for cell: Vector2i in buildings.get_used_cells():
		if buildings.get_cell_tile_data(cell).get_collision_polygons_count(0) == 0:
			fail("tile at %s has no collision" % cell)
			return


func test_parkway_and_trees_are_painted_solid() -> void:
	assert_true(buildings.get_used_cells_by_id(0, PARKWAY_ATLAS).size() > 0, "parkway painted")
	assert_true(buildings.get_used_cells_by_id(0, TREES_ATLAS).size() > 0, "trees painted")


func test_spawn_is_clear_and_sidewalk_runs_south() -> void:
	var start: Vector2 = player.global_position
	Input.action_press(&"move_down")
	await physics_frames(120)
	var travelled: float = player.global_position.y - start.y
	assert_almost_eq(travelled, player.move_speed * 2.0, 6.0, "walked 2 s south unobstructed")
	assert_almost_eq(player.global_position.x, start.x, 0.5, "stayed in a straight line")


func test_150th_street_open_from_12th_road_to_the_parkway() -> void:
	# The southbound lane, one column east of the centre line, must have no
	# solid tile from the top of the map past 14th Avenue to the parkway service road.
	# Row 0 carries on to 12th Avenue (150th_north), so it is open too.
	var lines: Array[Vector2i] = ground.get_used_cells_by_id(0, CENTRE_LINE_ATLAS)
	assert_true(lines.size() > 100, "centre line painted")
	var column: int = lines[0].x + 1
	var height: int = ground.get_used_rect().size.y
	var open_rows: int = 0
	assert_eq(buildings.get_cell_source_id(Vector2i(column, 0)), -1, "north end open to 12th Avenue")
	for y: int in range(0, height):
		if buildings.get_cell_source_id(Vector2i(column, y)) != -1:
			break
		open_rows += 1
	assert_true(open_rows > height * 3 / 4, "lane open for %d of %d rows" % [open_rows, height])


func test_solid_detail_stops_player() -> void:
	# First sidewalk tile with a solid tile directly south of it.
	var start: Vector2i = Vector2i(-1, -1)
	for cell: Vector2i in ground.get_used_cells_by_id(0, SIDEWALK_ATLAS):
		if buildings.get_cell_source_id(cell) == -1 and buildings.get_cell_source_id(cell + Vector2i.DOWN) != -1 \
				and buildings.get_cell_source_id(cell + Vector2i.LEFT + Vector2i.DOWN) != -1 \
				and buildings.get_cell_source_id(cell + Vector2i.RIGHT + Vector2i.DOWN) != -1:
			start = cell
			break
	assert_true(start.x >= 0, "found a sidewalk tile above a wall")
	await _place_player(_cell_centre(start) + Vector2(0, -8))
	Input.action_press(&"move_down")
	await physics_frames(60)
	# Feet circle bottom is 2 px below the origin (centre 8 up, radius 10).
	assert_almost_eq(player.global_position.y, (start.y + 1) * TILE - 2.0, 1.0, "stopped at the wall")


func test_map_labels_are_debug_only_and_follow_overlay() -> void:
	var labels: Node2D = level.get_node("MapLabels")
	assert_true(labels.is_in_group(&"debug_only"), "labels in debug_only group")
	assert_true(labels.get_child_count() > 0, "labels present")
	var overlay: DebugOverlay = level.get_node("DebugOverlay")
	var shown: bool = overlay.visible
	assert_eq(labels.visible, shown, "labels start in step with overlay")
	overlay.toggle()
	assert_eq(labels.visible, not shown, "labels follow the toggle")


## Polish pass (2026-12-20): every level used to open with the F3 readout
## and its reference labels (today's shop names, debug captions) on screen.
## They start hidden now; F3 still brings them up.
func test_debug_overlay_and_labels_start_hidden() -> void:
	await physics_frames(2)
	var overlay: DebugOverlay = level.get_node("DebugOverlay")
	assert_true(not overlay.visible, "the F3 readout starts off")
	for node: Node in tree.get_nodes_in_group(&"debug_only"):
		if node is CanvasItem and level.is_ancestor_of(node):
			assert_true(not (node as CanvasItem).visible, "%s hidden" % node.name)
	var scene: PackedScene = load("res://src/debug/debug_overlay.tscn")
	var fresh: DebugOverlay = scene.instantiate()
	assert_true(not fresh.visible, "every level's overlay inherits hidden")
	fresh.free()


## Playtest 02: a building ended in a single front tile near (60, 90). Every
## front wall is at least two tiles (map-edge slivers aside).
func test_no_building_ends_in_a_one_tile_front() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/150th_street_blockout.json"))
	var owner: Dictionary[Vector2i, int] = {}
	for entry: Array in data["solids"]:
		if int(entry[4]) >= 0:
			owner[Vector2i(int(entry[0]), int(entry[1]))] = int(entry[4])
	var width: int = int(data["size"][0])
	var lone := PackedStringArray()
	for cell: Vector2i in owner:
		var id: int = owner[cell]
		var is_front: Callable = func(c: Vector2i) -> bool:
			return owner.get(c, -1) == id and owner.get(c + Vector2i.DOWN, -1) != id
		if cell.x > 0 and cell.x < width - 1 and is_front.call(cell) and owner.get(cell + Vector2i.UP, -1) == id \
				and not is_front.call(cell + Vector2i.LEFT) and not is_front.call(cell + Vector2i.RIGHT):
			lone.append(str(cell))
	assert_true(lone.is_empty(), "one-tile fronts at %s" % ", ".join(lone))
