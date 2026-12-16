extends TestCase
## The 150th Street level (12th Road to the Cross Island Parkway): wiring,
## tile rules, and walkability of the real layout.

const LevelScene: PackedScene = preload("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")
const SIZE_TILES: Vector2i = Vector2i(48, 152)
const TILE: int = 16
const RAILING_ROW: int = 144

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


func test_camera_wired_and_limited_to_level() -> void:
	var camera: GameCamera = level.get_node("%GameCamera")
	assert_eq(camera.target, player, "camera target")
	assert_eq(camera.limit_right, SIZE_TILES.x * TILE, "right limit")
	assert_eq(camera.limit_bottom, SIZE_TILES.y * TILE, "bottom limit")


func test_ground_covers_level_and_is_walkable() -> void:
	assert_eq(ground.get_used_rect(), Rect2i(Vector2i.ZERO, SIZE_TILES), "ground rect")
	assert_eq(ground.get_used_cells().size(), SIZE_TILES.x * SIZE_TILES.y, "no holes")
	for cell: Vector2i in ground.get_used_cells():
		if ground.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
			fail("ground tile at %s is solid" % cell)
			return


func test_every_building_layer_tile_is_solid() -> void:
	assert_true(buildings.get_used_cells().size() > 500, "buildings painted")
	for cell: Vector2i in buildings.get_used_cells():
		if buildings.get_cell_tile_data(cell).get_collision_polygons_count(0) == 0:
			fail("tile at %s has no collision" % cell)
			return


func test_spawn_is_clear_and_sidewalk_runs_to_14th_avenue() -> void:
	var start: Vector2 = player.global_position
	Input.action_press(&"move_down")
	await physics_frames(120)
	var travelled: float = player.global_position.y - start.y
	assert_almost_eq(travelled, player.move_speed * 2.0, 6.0, "walked 2 s south unobstructed")
	assert_almost_eq(player.global_position.x, start.x, 0.5, "stayed on the sidewalk line")


func test_railing_stops_player_at_parkway() -> void:
	await _place_player(Vector2(5 * TILE, 137 * TILE))
	Input.action_press(&"move_down")
	await physics_frames(90)
	# Feet circle bottom is 1 px below the origin.
	assert_almost_eq(player.global_position.y, RAILING_ROW * TILE - 1.0, 1.0, "stopped at the railing")


func test_bridge_over_parkway_is_walkable() -> void:
	await _place_player(Vector2(23 * TILE + 8, 137 * TILE))
	Input.action_press(&"move_down")
	await physics_frames(150)
	assert_true(player.global_position.y > (RAILING_ROW + 2) * TILE, "walked onto the bridge (y=%f)" % player.global_position.y)
