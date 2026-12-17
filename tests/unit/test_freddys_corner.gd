extends TestCase
## First environment art pass at Freddy's corner (PR 25 brief): decoration
## covers placeholder art without changing collision or walking lanes.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const FREDDYS_CELLS := Rect2i(21, 52, 6, 7)
const DOOR_CELL := Vector2i(26, 55)
## The one-tile west sidewalk of 150th Street, x 864-896 in map pixels.
const LANE_LEFT: float = 864.0
const LANE_RIGHT: float = 896.0

var level: Level


func before_each() -> void:
	level = (load(STREET) as PackedScene).instantiate()
	scratch.add_child(level)
	await tree.physics_frame


func test_corner_is_instanced_in_the_y_sorted_world() -> void:
	var corner: Node2D = level.get_node("World/FreddysCorner")
	assert_true(corner.y_sort_enabled, "props sort against actors")
	var freddys: StreetProp = corner.get_node("Freddys")
	assert_vec_almost_eq(freddys.position - Vector2(freddys.base), Vector2(672, 1536))
	assert_eq(freddys.texture.get_size(), Vector2(192, 352))


func test_freddys_tiles_are_hidden_but_still_solid() -> void:
	var buildings: CoveredTileLayer = level.get_node("World/Buildings")
	for y: int in range(FREDDYS_CELLS.position.y, FREDDYS_CELLS.end.y):
		for x: int in range(FREDDYS_CELLS.position.x, FREDDYS_CELLS.end.x):
			var cell := Vector2i(x, y)
			if buildings.get_cell_source_id(cell) == -1:
				continue
			assert_true(buildings.is_covered(cell), "%s art hidden" % cell)
			assert_true(buildings.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0, "%s still solid" % cell)
	assert_true(buildings.get_cell_source_id(DOOR_CELL) != -1, "door cell kept")
	var structures: TileMapLayer = level.get_node("World/StreetArt/Structures")
	assert_true(structures.get_cell_source_id(Vector2i(20, 55)) != -1, "neighbour west has its own art")
	assert_true(structures.get_cell_source_id(Vector2i(24, 51)) != -1, "neighbour north has its own art")
	assert_eq(structures.get_cell_source_id(Vector2i(24, 55)), -1, "no generated art under Freddy's")


func test_paving_and_marks_draw_below_actors() -> void:
	for layer_name: String in ["Paving", "SurfaceMarks"]:
		var layer: TileMapLayer = level.get_node("World/FreddysCorner/" + layer_name)
		assert_true(layer.z_index < 0, layer_name + " below actors")
		assert_true(layer.get_used_cells().size() > 0, layer_name + " painted")
		assert_eq(layer.collision_enabled and layer.tile_set.get_physics_layers_count() > 0, false, layer_name + " has no collision")


func test_props_stand_clear_of_the_sidewalk_lane() -> void:
	for node: Node in level.get_node("World/FreddysCorner").get_children():
		var prop: StreetProp = node as StreetProp
		if prop == null or prop.footprint_radius <= 0.0:
			continue
		var left: float = prop.position.x - prop.footprint_radius
		assert_true(left >= LANE_RIGHT or prop.position.x + prop.footprint_radius <= LANE_LEFT,
				"%s footprint outside the lane" % prop.name)
