extends SceneTree
## One-time blockout generator for the 150th Street level.
##
##   godot --headless --path . -s res://tools/build_150th_street.gd
##
## Reads tools/data/150th_street_blockout.json (real measurements from
## OpenStreetMap, converted at 1 tile = 2 m, see docs/levels/150th_street.md)
## and writes src/levels/whitestone_150th_st/whitestone_150th_st.tscn.
## Once the level is hand-edited in the editor, don't re-run this: it
## overwrites the scene.

const DATA: String = "res://tools/data/150th_street_blockout.json"
const OUTPUT: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TILE: int = 16
const SOURCE: int = 0

const GRASS: Vector2i = Vector2i(0, 0)
const SIDEWALK: Vector2i = Vector2i(1, 0)
const ASPHALT: Vector2i = Vector2i(2, 0)
const LINE_HORIZONTAL: Vector2i = Vector2i(3, 0)
const KERB_BOTTOM: Vector2i = Vector2i(4, 0)
const KERB_TOP: Vector2i = Vector2i(5, 0)
const LINE_VERTICAL: Vector2i = Vector2i(0, 5)
const KERB_RIGHT: Vector2i = Vector2i(1, 5)
const KERB_LEFT: Vector2i = Vector2i(2, 5)
const CROSSWALK_VERTICAL_BARS: Vector2i = Vector2i(3, 5)
const CROSSWALK_HORIZONTAL_BARS: Vector2i = Vector2i(4, 5)
const RAILING: Vector2i = Vector2i(6, 5)
const PARKWAY: Vector2i = Vector2i(7, 5)
const PALETTE_ROWS: Dictionary[String, int] = {
	"residential_a": 1, "retail": 2, "civic": 3, "residential_b": 4,
}
const ROOF: int = 0
const WALL: int = 1
const WINDOW: int = 2

var _size: Vector2i
var _ground: TileMapLayer
var _solids: TileMapLayer


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var size_array: Array = data["size"]
	_size = Vector2i(int(size_array[0]), int(size_array[1]))
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")

	var root := Node2D.new()
	root.name = "Whitestone150thSt"
	_ground = _add_layer(root, root, "Ground", tile_set)
	_ground.z_index = -10
	_add_bounds(root)
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	_own(root, root, world)
	_solids = _add_layer(root, world, "Buildings", tile_set)
	_solids.y_sort_enabled = true

	_paint_ground(data)
	for building: Dictionary in data["buildings"]:
		_paint_building(building)

	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = Vector2(19 * TILE + 8, 15 * TILE + 12)
	_own(root, world, player)
	player.unique_name_in_owner = true

	var camera: GameCamera = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = _size.x * TILE
	camera.limit_bottom = _size.y * TILE

	var overlay: DebugOverlay = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, root, overlay)
	overlay.player = player

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


func _paint_ground(data: Dictionary) -> void:
	var roadway: Array = data["roadway"]
	var road_x0: int = int(roadway[0])
	var road_x1: int = int(roadway[1])
	var centre_x: int = int(data["street_centre_x"])
	var parkway_rows: Array = data["parkway_rows"]
	var railing_y: int = int(parkway_rows[0])

	for y: int in _size.y:
		for x: int in _size.x:
			_ground.set_cell(Vector2i(x, y), SOURCE, GRASS)

	# 150th Street, full height (it continues north of 12th Road and over the parkway).
	for y: int in _size.y:
		_ground.set_cell(Vector2i(road_x0 - 2, y), SOURCE, SIDEWALK)
		_ground.set_cell(Vector2i(road_x0 - 1, y), SOURCE, KERB_RIGHT)
		for x: int in range(road_x0, road_x1 + 1):
			_ground.set_cell(Vector2i(x, y), SOURCE, LINE_VERTICAL if x == centre_x - 1 else ASPHALT)
		_ground.set_cell(Vector2i(road_x1 + 1, y), SOURCE, KERB_LEFT)
		_ground.set_cell(Vector2i(road_x1 + 2, y), SOURCE, SIDEWALK)

	# Cross streets, full width, with sidewalks and crosswalks over 150th Street.
	for street: Dictionary in data["cross_streets"]:
		var width: int = int(street["width"])
		var centre: float = float(street["centre_y"])
		var top: int = floori(centre - width / 2.0 + 0.5)
		var bottom: int = top + width - 1
		var has_centre_line: bool = not String(street["name"]).contains("Service Road")
		for x: int in _size.x:
			var in_150th: bool = x >= road_x0 - 2 and x <= road_x1 + 2
			for y: int in range(top, bottom + 1):
				var tile: Vector2i = ASPHALT
				if has_centre_line and y == floori(centre - 0.01) and not (x >= road_x0 and x <= road_x1):
					tile = LINE_HORIZONTAL
				if in_150th and (x < road_x0 or x > road_x1):
					tile = CROSSWALK_HORIZONTAL_BARS
				_ground.set_cell(Vector2i(x, y), SOURCE, tile)
			if top - 2 >= 0 and not (x >= road_x0 and x <= road_x1):
				_ground.set_cell(Vector2i(x, top - 2), SOURCE, SIDEWALK)
				_ground.set_cell(Vector2i(x, top - 1), SOURCE, KERB_BOTTOM)
			elif x >= road_x0 and x <= road_x1 and top - 2 >= 0:
				_ground.set_cell(Vector2i(x, top - 2), SOURCE, CROSSWALK_VERTICAL_BARS)
				_ground.set_cell(Vector2i(x, top - 1), SOURCE, ASPHALT)
			if bottom + 2 < railing_y:
				if x >= road_x0 and x <= road_x1:
					_ground.set_cell(Vector2i(x, bottom + 1), SOURCE, ASPHALT)
					_ground.set_cell(Vector2i(x, bottom + 2), SOURCE, CROSSWALK_VERTICAL_BARS)
				else:
					_ground.set_cell(Vector2i(x, bottom + 1), SOURCE, KERB_TOP)
					_ground.set_cell(Vector2i(x, bottom + 2), SOURCE, SIDEWALK)

	# Cross Island Parkway: below grade, behind a railing; 150th Street crosses on a bridge.
	for y: int in range(railing_y, _size.y):
		for x: int in _size.x:
			if x >= road_x0 - 2 and x <= road_x1 + 2:
				continue
			var bridge_edge: bool = x == road_x0 - 3 or x == road_x1 + 3
			var tile: Vector2i = RAILING if y == railing_y or bridge_edge else PARKWAY
			_solids.set_cell(Vector2i(x, y), SOURCE, tile)


func _paint_building(building: Dictionary) -> void:
	var x0: int = int(building["x"])
	var y0: int = int(building["y"])
	var w: int = int(building["w"])
	var h: int = int(building["h"])
	var row: int = PALETTE_ROWS[String(building["palette"])]
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			var column: int = ROOF
			if y == y0 + h - 1:
				column = WINDOW if (x - x0) % 2 == 1 else WALL
			_solids.set_cell(Vector2i(x, y), SOURCE, Vector2i(column, row))


func _add_layer(root: Node, parent: Node, layer_name: String, tile_set: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	_own(root, parent, layer)
	return layer


func _add_bounds(root: Node) -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "Bounds"
	bounds.collision_mask = 0
	_own(root, root, bounds)
	var edges: Array[Array] = [
		[Vector2.DOWN, 0.0], [Vector2.UP, -float(_size.y * TILE)],
		[Vector2.RIGHT, 0.0], [Vector2.LEFT, -float(_size.x * TILE)],
	]
	for i: int in edges.size():
		var shape := WorldBoundaryShape2D.new()
		shape.normal = edges[i][0]
		shape.distance = edges[i][1]
		var collision := CollisionShape2D.new()
		collision.name = "Edge%d" % i
		collision.shape = shape
		_own(root, bounds, collision)


func _own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root
