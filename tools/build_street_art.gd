extends SceneTree
## Builds the Whitestone art layer for the whole 150th Street level from the
## OpenStreetMap blockout, using the PR 25 art pack:
##
##   godot --headless --path . -s res://tools/build_street_art.gd
##   godot --headless --path . -s res://tools/build_street_art.gd -- <blockout.json> <output.tscn> [door mat x,y ...]
##
## With arguments it paints another blockout in the same format (Whitestone's
## 14th Avenue, tools/whitestone/make_14th_ave.py). Freddy's corner, the
## bodega and the clothing shop exceptions only apply to 150th Street.
##
## Reads tools/data/150th_street_blockout.json and writes
## src/levels/whitestone_150th_st/street_art.tscn, which
## tools/build_150th_street.gd instances into the street's World. This scene
## is derived data: re-run this script rather than editing it by hand. Hand
## work goes in a separate authored scene such as freddys_corner.tscn, which
## draws above this one.
##
## Nothing here collides except small footprints on trunks, poles and
## hydrants placed off the walking lanes. Building art covers the placeholder
## tiles in World/Buildings, which keep their collision.

const DATA: String = "res://tools/data/150th_street_blockout.json"
const OUTPUT: String = "res://src/levels/whitestone_150th_st/street_art.tscn"
const ART: String = "res://assets/environment/whitestone/"
const Parts := preload("res://tools/level_parts.gd")
const BARRICADE: String = "res://assets/placeholder/props/barricade.png"
const ROOF_EDGES: String = "res://assets/placeholder/tiles/roof_edges.tres"
const PROP_SCENE: String = "res://src/world/props/street_prop.tscn"
const TILE: int = 32
const SOURCE: int = 0

## Freddy's corner is hand-authored (freddys_corner.tscn): skip its building
## and the props this script would place there.
const FREDDYS_CELLS := Rect2i(21, 52, 6, 7)
const FREDDYS_CORNER_AREA := Rect2i(19, 43, 11, 18)

## Shops whose doors aren't on a south front get an awning along the wall
## with the door and a mat outside it: name, first wall cell, length in
## tiles, outward side.
## - The bodega (the 7-Eleven's spot) opens north onto its parking lot, door
##   at cell (12, 80): just the mat here, its own canopy and lot sign come from
##   tools/build_150th_street.gd.
## - The clothing and gear shop (the Jumbo 99 Cent spot) opens east onto
##   150th Street, door at cell (26, 16).
const SIDE_AWNINGS: Array[Array] = [
	["ClothingShopAwning", Vector2i(26, 15), 4, Vector2i.RIGHT],
]
const DOOR_MATS: Array[Vector2i] = [Vector2i(12, 79), Vector2i(27, 16)]
const MAT := Vector2i(2, 5)
## How far an awning hangs out past the wall.
const AWNING_OVERHANG: int = 20

const ROAD_CODES: String = "alhvz"
## Codes actors walk along: no tree canopy may hang over these.
const PATH_CODES: String = "alhvzpcsRLBT"

const SLABS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const ROADS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1)]
const GROUND: Dictionary[String, Vector2i] = {
	".": Vector2i(6, 3), "h": Vector2i(3, 1), "l": Vector2i(2, 1),
	"v": Vector2i(5, 1), "z": Vector2i(4, 1), "p": Vector2i(1, 1), "c": Vector2i(2, 0),
	"R": Vector2i(4, 0), "B": Vector2i(5, 0), "L": Vector2i(6, 0), "T": Vector2i(7, 0),
}
const CORNER_SE := Vector2i(0, 2)
const CORNER_SW := Vector2i(1, 2)
const CORNER_NW := Vector2i(2, 2)
const CORNER_NE := Vector2i(3, 2)
const LEAVES: Array[Vector2i] = [Vector2i(6, 2), Vector2i(7, 2)]

const RED_BRICK := Vector2i(0, 3)
const GOLD_BRICK := Vector2i(1, 3)
const SHADED_BRICK := Vector2i(2, 3)
const ROOF := Vector2i(3, 3)
const COPING := Vector2i(4, 3)
const GLASS := Vector2i(5, 3)
const HEDGE := Vector2i(7, 3)
const ROAD_BELOW_GRADE := Vector2i(0, 1)

## Placeholder solid atlas -> what it is.
const PARKWAY := Vector2i(7, 5)
const WOODS := Vector2i(2, 8)
const RAILING := Vector2i(6, 5)
const POOL := Vector2i(1, 8)
## Placeholder palette row -> brick, and whether the ground floor is a shop.
const PALETTES: Dictionary[int, Array] = {
	1: [RED_BRICK, false], 2: [SHADED_BRICK, true], 3: [GOLD_BRICK, false],
	4: [GOLD_BRICK, false], 6: [RED_BRICK, true], 7: [SHADED_BRICK, false],
}
const OUTBUILDING_ROW: int = 7

const SASH_SIZE := Vector2i(36, 52)
## Bare wall kept between a window and the end of its wall, and the wall one
## window needs to itself.
const WALL_MARGIN: int = 6
const WINDOW_BAY: int = 64
const AWNING_WIDTH: int = 192

var _ground: Array = []
var _solid: Dictionary[Vector2i, Vector2i] = {}
## Which building (index in the blockout) each building cell belongs to.
var _owner: Dictionary[Vector2i, int] = {}
var _barriers: Dictionary[Vector2i, bool] = {}
var _hood: Neighborhood = load(Parts.NEIGHBORHOOD)
var _map_id: String = ""
var _size: Vector2i
var _taken: Dictionary[Vector2i, bool] = {}


var _data_path: String = DATA
var _output_path: String = OUTPUT
var _freddys_cells: Rect2i = FREDDYS_CELLS
var _freddys_area: Rect2i = FREDDYS_CORNER_AREA
var _side_awnings: Array[Array] = SIDE_AWNINGS
var _door_mats: Array[Vector2i] = DOOR_MATS


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 2:
		_data_path = args[0]
		_output_path = args[1]
		_freddys_cells = Rect2i()
		_freddys_area = Rect2i()
		_side_awnings = []
		_door_mats = []
		for i: int in range(2, args.size()):
			var xy: PackedStringArray = args[i].split(",")
			_door_mats.append(Vector2i(int(xy[0]), int(xy[1])))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_data_path))
	_size = Vector2i(int(data["size"][0]), int(data["size"][1]))
	_ground = data["ground"]
	for entry: Array in data["solids"]:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		_solid[cell] = Vector2i(int(entry[2]), int(entry[3]))
		if int(entry[4]) >= 0:
			_owner[cell] = int(entry[4])
	for xy: Array in data["barriers"]:
		_barriers[Vector2i(int(xy[0]), int(xy[1]))] = true
	_map_id = _hood.map_id_of_blockout(_data_path.get_file().trim_suffix("_blockout.json"))
	for prop: Dictionary in data["props"]:
		_taken[Vector2i(int(float(prop["x"]) / TILE), int(float(prop["y"]) / TILE))] = true

	var tile_set: TileSet = load(ART + "street.tres")
	var root := Node2D.new()
	root.name = "StreetArt"
	root.y_sort_enabled = true
	var paving := _layer(root, "Paving", tile_set, -9)
	var marks := _layer(root, "SurfaceMarks", tile_set, -8)
	var structures := _layer(root, "Structures", tile_set, -5)
	var edges := _layer(root, "RoofEdges", load(ROOF_EDGES) as TileSet, -5)
	var facades := Node2D.new()
	facades.name = "Facades"
	facades.z_index = -4
	_own(root, root, facades)
	var props := Node2D.new()
	props.name = "Props"
	props.y_sort_enabled = true
	_own(root, root, props)

	_paint_ground(paving, marks)
	_paint_structures(structures, edges, facades)
	_place_props(props)

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, _output_path)
	print("Saved %s: %s" % [_output_path, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


func _code(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= _size.x or y >= _size.y:
		return ""
	return (_ground[y] as String)[x]


func _is_road(x: int, y: int) -> bool:
	var c: String = _code(x, y)
	return not c.is_empty() and c in ROAD_CODES


func _paint_ground(paving: TileMapLayer, marks: TileMapLayer) -> void:
	for y: int in _size.y:
		for x: int in _size.x:
			var c: String = _code(x, y)
			if _data_path == DATA:
				if y == 11 and x >= 31 and x <= 34:
					c = "a"
				elif y == 12 and x >= 29 and x <= 35:
					c = "v"
			var cell := Vector2i(x, y)
			var atlas: Vector2i
			if c == "s":
				atlas = SLABS[(x * 7 + y * 3) % SLABS.size()]
			elif c == "a":
				atlas = ROADS[(x * 5 + y * 11) % 7 % ROADS.size()]
			else:
				atlas = GROUND[c]
			if c in "RLBTs":
				atlas = _corner_or(atlas, x, y)
			paving.set_cell(cell, SOURCE, atlas)
			if _data_path.ends_with("12th_ave_west_blockout.json") and cell == Vector2i(43, 19):
				continue
			if cell in _door_mats:
				marks.set_cell(cell, SOURCE, MAT)
				continue
			# The odd maple leaf on the sidewalk (swept this morning, mostly).
			if c in "sRLBT" and (x * 13 + y * 29) % 37 == 0:
				marks.set_cell(cell, SOURCE, LEAVES[(x + y) % LEAVES.size()])


## Rounded kerb where a sidewalk cell has road on two sides.
func _corner_or(atlas: Vector2i, x: int, y: int) -> Vector2i:
	var right: bool = _is_road(x + 1, y)
	var left: bool = _is_road(x - 1, y)
	var below: bool = _is_road(x, y + 1)
	var above: bool = _is_road(x, y - 1)
	if right and below:
		return CORNER_SE
	if left and below:
		return CORNER_SW
	if left and above:
		return CORNER_NW
	if right and above:
		return CORNER_NE
	return atlas


func _paint_structures(structures: TileMapLayer, edges: TileMapLayer, facades: Node2D) -> void:
	for cell: Vector2i in _solid:
		if _freddys_cells.has_point(cell):
			continue
		var atlas: Vector2i
		if _barriers.has(cell):
			# The street itself: the barricade standing on it is a prop.
			atlas = SLABS[0] if _code(cell.x, cell.y) in "sRLBT" else ROADS[0]
		elif _owner.has(cell):
			atlas = _building_tile(cell)
			var open_sides: int = _open_sides(cell, atlas)
			if open_sides > 0:
				edges.set_cell(cell, SOURCE, Vector2i(open_sides, 0))
		else:
			match _solid[cell]:
				PARKWAY:
					atlas = ROAD_BELOW_GRADE
				RAILING:
					atlas = COPING
				POOL:
					atlas = GLASS
				_:
					atlas = HEDGE
		structures.set_cell(cell, SOURCE, atlas)

	var sash: Texture2D = load(ART + "modules/sash.png")
	var sash_ac: Texture2D = load(ART + "modules/sash_ac.png")
	# red_awning.png carries Freddy's name, so other shops get the striped one.
	var awning: Texture2D = load(ART + "modules/striped_awning.png")
	# Windows on homes and offices; shop windows and awnings on shops.
	var awning_runs: Dictionary[Vector2i, int] = {}
	for run: Array in _front_runs():
		var start: Vector2i = run[0]
		var length: int = run[1]
		if _is_shop_front(start):
			awning_runs[start] = length
			continue
		# As many windows as fit, evenly spaced along this stretch of wall and
		# always wholly on it.
		var wall: int = length * TILE
		var count: int = maxi(wall / WINDOW_BAY, 1)
		for i: int in count:
			var texture: Texture2D = sash_ac if (start.x * 3 + start.y + i * 2) % 5 == 0 else sash
			if texture.get_width() + 2 * WALL_MARGIN > wall:
				continue
			var window := Sprite2D.new()
			window.name = "Window_%d_%d_%d" % [start.x, start.y, i]
			window.texture = texture
			window.centered = false
			var centre: int = start.x * TILE + wall * (2 * i + 1) / (2 * count)
			window.position = Vector2(centre - texture.get_width() / 2, (start.y + 1) * TILE - 4 - SASH_SIZE.y)
			_own(facades.get_parent(), facades, window)
	for spec: Array in _side_awnings:
		var first: Vector2i = spec[1]
		var length: int = spec[2]
		var side: Vector2i = spec[3]
		var front := Sprite2D.new()
		front.name = spec[0]
		front.texture = awning
		front.centered = false
		front.region_enabled = true
		front.region_rect = Rect2(0, 0, length * TILE, awning.get_height())
		if side == Vector2i.UP:
			front.position = Vector2(first * TILE) + Vector2(0, -AWNING_OVERHANG)
		else:
			# Turned to run down an east wall, stripes across the sidewalk.
			front.rotation = PI / 2.0
			front.position = Vector2((first.x + 1) * TILE + AWNING_OVERHANG, first.y * TILE)
		_own(facades.get_parent(), facades, front)
	for start: Vector2i in awning_runs:
		var width: int = awning_runs[start] * TILE
		var texture: Texture2D = awning
		var x: int = 0
		while x < width:
			var piece := Sprite2D.new()
			piece.name = "Awning_%d_%d_%d" % [start.x, start.y, x]
			piece.texture = texture
			piece.centered = false
			piece.region_enabled = true
			piece.region_rect = Rect2(0, 0, mini(AWNING_WIDTH, width - x), texture.get_height())
			piece.position = Vector2(start.x * TILE + x, start.y * TILE - 12)
			_own(facades.get_parent(), facades, piece)
			x += AWNING_WIDTH


## A shop front gets an awning only where it opens onto a sidewalk or road.
func _faces_street(cell: Vector2i) -> bool:
	var c: String = _code(cell.x, cell.y + 1)
	return not c.is_empty() and c in PATH_CODES and not _solid.has(cell + Vector2i.DOWN)


## The lowest cell of a building column: its wall, facing south.
func _is_front(cell: Vector2i) -> bool:
	return _owner.has(cell) and _owner.get(cell + Vector2i.DOWN, -1) != _owner[cell]


func _is_shop_front(cell: Vector2i) -> bool:
	return PALETTES[_solid[cell].y][1] and _faces_street(cell)


## Unbroken stretches of one building's front wall, two storeys high, as
## [first cell, length]. Where a front steps back, a new stretch starts.
func _front_runs() -> Array[Array]:
	var runs: Array[Array] = []
	for cell: Vector2i in _solid:
		if not _fronts_two_storeys(cell) or _joins_front(cell + Vector2i.LEFT, cell):
			continue
		var length: int = 1
		while _joins_front(cell + Vector2i(length, 0), cell):
			length += 1
		runs.append([cell, length])
	return runs


func _joins_front(cell: Vector2i, first: Vector2i) -> bool:
	return _fronts_two_storeys(cell) and _owner[cell] == _owner[first] and _is_shop_front(cell) == _is_shop_front(first)


func _fronts_two_storeys(cell: Vector2i) -> bool:
	return _is_front(cell) and not _freddys_cells.has_point(cell) and _solid[cell].y != OUTBUILDING_ROW \
			and _owner.get(cell + Vector2i.UP, -1) == _owner[cell]


## Front wall at the bottom, a second storey of wall above it, then coping
## and roof. Shops get glass between brick piers on the ground floor. Counts
## only this building's own cells, so a neighbor behind never runs into it.
func _building_tile(cell: Vector2i) -> Vector2i:
	var row: int = _solid[cell].y
	var brick: Vector2i = PALETTES[row][0]
	var depth: int = 0
	while _owner.get(cell + Vector2i(0, depth + 1), -1) == _owner[cell]:
		depth += 1
	if row == OUTBUILDING_ROW:
		return brick if depth == 0 else ROOF
	match depth:
		0:
			return GLASS if _is_shop_front(cell) and cell.x % 2 == 1 else brick
		1:
			return brick
		2:
			return COPING
	return ROOF


## North 1, east 2, west 4: the sides where this building's roof ends and
## needs a parapet. Walls only take a line along the top.
func _open_sides(cell: Vector2i, atlas: Vector2i) -> int:
	var mask: int = 0
	if _owner.get(cell + Vector2i.UP, -1) != _owner[cell]:
		mask |= 1
	if atlas == ROOF or atlas == COPING:
		if _owner.get(cell + Vector2i.RIGHT, -1) != _owner[cell]:
			mask |= 2
		if _owner.get(cell + Vector2i.LEFT, -1) != _owner[cell]:
			mask |= 4
	return mask


func _place_props(props: Node2D) -> void:
	var scene: PackedScene = load(PROP_SCENE)
	var counts: Dictionary[String, int] = {}
	var lamp: Texture2D = load(ART + "props/lamp_150.png")
	var hydrant: Texture2D = load(ART + "props/hydrant.png")
	var maple: Texture2D = load(ART + "props/maple.png")
	var barricade: Texture2D = load(BARRICADE)
	for cell: Vector2i in _barriers:
		_prop(props, scene, counts, "Barricade", barricade, Vector2(cell * TILE) + Vector2(16.0, 30.0), Vector2i(16, 30), 0.0)
	var lamps: Array[Vector2i] = []
	for y: int in _size.y:
		for x: int in _size.x:
			var cell := Vector2i(x, y)
			if _freddys_area.has_point(cell) or _taken.has(cell):
				continue
			var c: String = _code(x, y)
			if c in "RLBTs" and _is_street_corner(x, y) and not lamps.any(func(other: Vector2i) -> bool: return (other - cell).length_squared() <= 16):
				lamps.append(cell)
				# A lamp with its two street names on each corner, at the kerb.
				var px: float = x * TILE + (28.0 if _is_road(x + 1, y) else 4.0)
				var py: float = y * TILE + (24.0 if _is_road(x, y + 1) else 10.0)
				var post: Node2D = _prop(props, scene, counts, "Lamp", lamp, Vector2(px, py), Vector2i(45, 156), 4.0)
				Parts.add_lamp_sign(props.get_parent(), post, _hood, _hood.to_shared(_map_id, Vector2(px, py)))
			elif (c == "R" or c == "L") and y % 14 == 6 and _code(x, y - 1) == c and _code(x, y + 1) == c and not _by_furniture(cell) \
					and _is_walk(x + (-1 if c == "R" else 1), y):
				# Only where the sidewalk is two tiles wide, so the lane stays open.
				# Hydrants on straight kerb runs, at the kerb edge.
				var hx: float = x * TILE + (24.0 if c == "R" else 8.0)
				_prop(props, scene, counts, "Hydrant", hydrant, Vector2(hx, y * TILE + 20.0), Vector2i(11, 32), 6.0)
			elif (c == "." or _solid.get(cell, Vector2i(-1, -1)) == WOODS) and x % 6 == 3 and y % 7 == 3 and _clear_for_tree(x, y):
				_prop(props, scene, counts, "Maple", maple, Vector2(x * TILE + 16.0, y * TILE + 24.0), Vector2i(72, 166), 8.0)


## Something already stands at the kerb within two tiles (a bus stop).
func _by_furniture(cell: Vector2i) -> bool:
	return _taken.keys().any(func(other: Vector2i) -> bool: return (other - cell).length_squared() <= 5)


## A real street corner: rounded kerb with straight sidewalk running away
## from it on both sides (not a step in a diagonal ramp's kerb).
func _is_street_corner(x: int, y: int) -> bool:
	var corner: Vector2i = _corner_or(Vector2i.ZERO, x, y)
	if corner == Vector2i.ZERO:
		return false
	var along_x: int = -1 if _is_road(x + 1, y) else 1
	var along_y: int = -1 if _is_road(x, y + 1) else 1
	for step: int in [1, 2, 3]:
		if not _is_walk(x + along_x * step, y) or not _is_walk(x, y + along_y * step):
			return false
	# Only where a crosswalk meets the corner.
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 4):
			if _code(x + dx, y + dy) in ["v", "z"]:
				return true
	return false


func _is_walk(x: int, y: int) -> bool:
	var c: String = _code(x, y)
	return not c.is_empty() and c in "sRLBT" and not _solid.has(Vector2i(x, y))


## A maple's canopy spans about 5 x 6 tiles above its trunk: keep it off
## paths so it never hides anyone walking. It may overhang a roof.
func _clear_for_tree(x: int, y: int) -> bool:
	for dy: int in range(-5, 2):
		for dx: int in range(-3, 4):
			var c: String = _code(x + dx, y + dy)
			if c.is_empty() or c in PATH_CODES:
				return false
			# Keep the trunk and lower canopy clear of buildings too.
			var cell := Vector2i(x + dx, y + dy)
			if absi(dx) <= 2 and dy >= -4 and _solid.has(cell) and _solid[cell] != WOODS:
				return false
	return true


func _prop(props: Node2D, scene: PackedScene, counts: Dictionary[String, int], prop_name: String, texture: Texture2D, at: Vector2, base: Vector2i, radius: float) -> Node2D:
	counts[prop_name] = counts.get(prop_name, 0) + 1
	var prop: Node2D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = "%s%d" % [prop_name, counts[prop_name]]
	prop.position = at
	prop.set(&"texture", texture)
	prop.set(&"base", base)
	prop.set(&"footprint_radius", radius)
	_own(props.get_parent(), props, prop)
	return prop


func _layer(root: Node, layer_name: String, tile_set: TileSet, z: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	layer.z_index = z
	_own(root, root, layer)
	return layer


func _own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root
