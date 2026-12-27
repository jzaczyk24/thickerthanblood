extends TestCase
## The neighborhood map's southwest corner (Playtest 05): no map was ever
## built there, so the map screen draws the surroundings from street data and
## nothing else reads them.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const SOURCE: String = "res://tools/data/whitestone_context.json"
const TILE: int = 32
## West of 150th Street's map and south of 14th Avenue west's.
const SOUTHWEST := Rect2i(-96, 78, 96, 86)

var hood: Neighborhood
var _old_path: String


func before_each() -> void:
	GameState.reset()
	hood = load("res://data/neighborhoods/whitestone.tres")
	_old_path = SaveGame.path
	SaveGame.path = "user://test_map_context.json"


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	SaveGame.delete()
	SaveGame.path = _old_path
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String) -> Level:
	GameState.set_location(path, &"")
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func test_the_scenes_fill_the_extents_the_table_says() -> void:
	for map_id: String in hood.maps:
		var scene: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		var ground: TileMapLayer = scene.get_node(^"Ground") as TileMapLayer
		assert_eq(ground.get_used_rect(), Rect2i(Vector2i.ZERO, hood.maps[map_id]["size"] as Vector2i), map_id)
		scene.free()


func test_no_map_or_walkable_ground_lies_in_the_southwest() -> void:
	for map_id: String in hood.maps:
		var rect := Rect2i(hood.maps[map_id]["origin"] as Vector2i, hood.maps[map_id]["size"] as Vector2i)
		assert_true(not rect.intersects(SOUTHWEST), map_id)
	var open: Dictionary[Vector2i, bool] = WalkableGround.cells(hood)
	assert_true(open.size() > 5000, "the flood fill went somewhere: %d" % open.size())
	# West of 150th Street's map, its ground is only reached by the two
	# streets that carry on there.
	for cell: Vector2i in open:
		if cell.x == 0 and cell.y >= 0:
			assert_true((cell.y >= 3 and cell.y <= 13) or (cell.y >= 58 and cell.y <= 68), "open west edge at %s" % cell)


func test_the_table_carries_the_context_file() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	var want: Array = (data["greens"] as Array) + (data["roads"] as Array)
	assert_eq(hood.context.size(), want.size(), "run tools/build_neighborhood.gd")
	for i: int in mini(want.size(), hood.context.size()):
		var points: PackedVector2Array = hood.context[i]["points"]
		assert_eq(points.size(), (want[i]["points"] as Array).size())
		assert_vec_almost_eq(points[0], Vector2(float(want[i]["points"][0][0]), float(want[i]["points"][0][1])), 0.01)


func test_the_context_can_be_drawn_and_stays_on_the_map() -> void:
	var greens: int = 0
	var roads: int = 0
	var bounds: Rect2 = hood.bounds()
	for item: Dictionary in hood.context:
		var points: PackedVector2Array = item["points"]
		for point: Vector2 in points:
			assert_true(point.x >= bounds.position.x and point.x <= 0.0 and point.y >= 64.0 and point.y <= bounds.end.y, str(point))
		if item["kind"] == "green":
			greens += 1
			assert_true(not Geometry2D.triangulate_polygon(points).is_empty(), "green %s" % points)
		else:
			roads += 1
			assert_true(item["verified_2002"] or item["name"] == "", "unverified road named %s" % item["name"])
	assert_true(greens > 0 and roads > 0)


## Scenery only: it adds no street, sign, crossing, closure, place or spawn,
## and Sergio is never said to be on it.
func test_the_context_is_never_a_route() -> void:
	var ids: PackedStringArray = []
	for street: Dictionary in hood.streets:
		ids.append(street["id"])
	assert_eq(ids, PackedStringArray(["149th_st", "150th_st", "150th_pl", "clintonville_st", "12th_ave", "12th_rd", "14th_ave", "14th_rd", "service_rd"]))
	for at: Vector2 in hood.crossings():
		assert_true(not SOUTHWEST.has_point(Vector2i(at.floor())), "crossing at %s" % at)
	for entry: Dictionary in hood.places + hood.bus_stops:
		assert_true(not SOUTHWEST.has_point(Vector2i(hood.shared_cell(entry).floor())), str(entry["name"]))
	assert_true(hood.streets_at(Vector2(-40.0, 120.0)).is_empty())
	# The two streets that stop short of it keep their closure marks.
	var ends: PackedVector2Array = hood.boundary_ends()
	assert_true(ends.has(Vector2(-77.5, 78.0)), "149th St's closed end")
	assert_true(ends.has(Vector2(0.0, 126.0)), "the service road's closed end")


## Stands Sergio on every corner and checks the marker lands where he is, on
## road in the drawn ground.
func test_the_marker_sits_on_the_real_corner() -> void:
	var picture: Image = (load(NeighborhoodMapPage.GROUND_IMAGE % hood.id) as Texture2D).get_image()
	var bounds: Rect2 = hood.bounds()
	var pixels: float = picture.get_width() / bounds.size.x
	var checked: int = 0
	for map_id: String in hood.maps:
		var rect := Rect2(hood.map_origin(map_id), Vector2(hood.maps[map_id]["size"] as Vector2i))
		var corners: PackedVector2Array = []
		for at: Vector2 in hood.crossings():
			if rect.grow(-1.0).has_point(at):
				corners.append(at)
		if corners.is_empty():
			continue
		var level: Level = await _go(hood.maps[map_id]["scene"] as String)
		var map: NeighborhoodMap = level.neighborhood_map
		var page: NeighborhoodMapPage = map.get_node(^"Page") as NeighborhoodMapPage
		for at: Vector2 in corners:
			level.player.global_position = (at - hood.map_origin(map_id)) * TILE
			assert_vec_almost_eq(map.player_spot(), at, 0.01)
			var drawn: Vector2 = (page.to_page(map.player_spot()) - page.to_page(bounds.position)) \
					/ (page.to_page(Vector2.ONE) - page.to_page(Vector2.ZERO))
			assert_vec_almost_eq(drawn, at - bounds.position, 0.01)
			var colour: Color = picture.get_pixelv(Vector2i((drawn * pixels).floor()))
			assert_true(colour.a > 0.9 and colour.r > 0.8 and colour.g > 0.75, "%s at %s: no road under the marker (%s)" % [map_id, at, colour])
			checked += 1
	assert_true(checked >= 8, "corners checked: %d" % checked)


## Every place found and every side story running at once (Playtest 08): the
## legend has to end above its footer, not run through it and off the screen.
func test_the_legend_fits_with_everything_found_and_every_story_running() -> void:
	GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
	for place: Dictionary in hood.places:
		GameState.set_flag(NeighborhoodMap.found_flag(place["id"]))
	var level: Level = await _go(STREET)
	var map: NeighborhoodMap = level.neighborhood_map
	map.open()
	var page: NeighborhoodMapPage = map.get_node(^"Page") as NeighborhoodMapPage
	var limit: float = page.size.y - NeighborhoodMapPage.FOOTER
	for stage: int in [1, 2]:
		for story: Dictionary in hood.stories:
			GameState.set_flag(StringName("quest_" + String(story["quest"])), stage)
		var active: int = map.objectives().size()
		assert_true(active >= 3, "the worst case needs several stories: %d" % active)
		var layout: Dictionary = page.side_layout()
		assert_true(layout["bottom"] as float <= limit, "stage %d reaches %s, footer at %s" % [stage, layout["bottom"], limit])
		assert_true(layout["shown"] as int >= 1, "the first objective is always written out")
	# One story alone keeps the roomy spacing and is written in full.
	for story: Dictionary in hood.stories:
		GameState.set_flag(StringName("quest_" + String(story["quest"])), 0)
	GameState.set_flag(&"quest_substory_01_pinche_gato", 1)
	var alone: Dictionary = page.side_layout()
	assert_eq(alone["shown"] as int, map.objectives().size())
