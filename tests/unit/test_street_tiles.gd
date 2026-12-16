extends TestCase
## Task 2: the street's tile layers. Building tiles are solid, ground tiles are
## not, and the ground covers the whole level.

const StreetScene: PackedScene = preload("res://src/levels/test_street/test_street.tscn")
const LEVEL_SIZE_TILES: Vector2i = Vector2i(60, 22)

var level: Node
var player: Player
var ground: TileMapLayer
var buildings: TileMapLayer


func before_each() -> void:
	level = StreetScene.instantiate()
	scratch.add_child(level)
	player = level.get_node("%Player")
	ground = level.get_node("Ground")
	buildings = level.get_node("World/Buildings")
	await tree.physics_frame


func _place_player(at: Vector2) -> void:
	player.global_position = at
	player.reset_physics_interpolation()
	await tree.physics_frame


func test_ground_covers_whole_level() -> void:
	assert_eq(ground.get_used_rect(), Rect2i(Vector2i.ZERO, LEVEL_SIZE_TILES), "ground rect")
	assert_eq(ground.get_used_cells().size(), LEVEL_SIZE_TILES.x * LEVEL_SIZE_TILES.y, "no holes")


func test_ground_tiles_have_no_collision() -> void:
	for cell: Vector2i in ground.get_used_cells():
		var data: TileData = ground.get_cell_tile_data(cell)
		if data.get_collision_polygons_count(0) > 0:
			fail("ground tile at %s is solid" % cell)
			return


func test_every_building_tile_is_solid() -> void:
	assert_true(buildings.get_used_cells().size() > 0, "buildings painted")
	for cell: Vector2i in buildings.get_used_cells():
		var data: TileData = buildings.get_cell_tile_data(cell)
		if data.get_collision_polygons_count(0) == 0:
			fail("building tile at %s has no collision" % cell)
			return


func test_building_blocks_player() -> void:
	# Sidewalk below the second north building (columns 9-15, bottom edge y = 96).
	await _place_player(Vector2(400, 260))
	Input.action_press(&"move_up")
	await physics_frames(60)
	var y: float = player.global_position.y
	# Feet circle: centre 8 px above origin, radius 10, so origin stops at 192 + 18.
	assert_almost_eq(y, 210.0, 1.0, "stopped at building base")


func test_player_crosses_street_freely() -> void:
	# Column x = 100 has nothing on the road between the two sidewalks.
	await _place_player(Vector2(200, 232))
	Input.action_press(&"move_down")
	await physics_frames(100)
	assert_true(player.global_position.y > 480.0, "reached south sidewalk (y=%f)" % player.global_position.y)


func test_gap_between_buildings_is_walkable() -> void:
	# Columns 7-8 (x 112-144) are a gap between the first two north buildings.
	await _place_player(Vector2(256, 232))
	Input.action_press(&"move_up")
	await physics_frames(60)
	assert_true(player.global_position.y < 120.0, "walked into the gap (y=%f)" % player.global_position.y)
