extends SceneTree
## Builds the 150th Street level scene from the OpenStreetMap blockout.
##
##   python3 tools/osm/osm_to_blockout.py tools/osm/150th_street_osm.json tools/data/150th_street_blockout.json
##   godot --headless --path . -s res://tools/build_150th_street.gd
##
## Reads tools/data/150th_street_blockout.json and writes
## src/levels/whitestone_150th_st/whitestone_150th_st.tscn. It overwrites the
## scene, so once the level is edited by hand in the editor, stop using it.
## See docs/levels/150th_street.md.

const Parts := preload("res://tools/level_parts.gd")

const DATA: String = "res://tools/data/150th_street_blockout.json"
const OUTPUT: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TILE: int = 32
const SOURCE: int = 0

## Ground legend written by osm_to_blockout.py -> atlas coordinates.
const GROUND_TILES: Dictionary[String, Vector2i] = {
	".": Vector2i(0, 0), "s": Vector2i(1, 0), "a": Vector2i(2, 0), "h": Vector2i(3, 0),
	"B": Vector2i(4, 0), "T": Vector2i(5, 0), "l": Vector2i(0, 5), "R": Vector2i(1, 5),
	"L": Vector2i(2, 5), "v": Vector2i(3, 5), "z": Vector2i(4, 5), "p": Vector2i(5, 5),
	"c": Vector2i(0, 8), "d": Vector2i(3, 8),
}

## Extra reach around a prop's footprint for its Interactable.
const INTERACT_MARGIN: float = 8.0

## The pizzeria is Freddy's, 12-66 150th Street (James, 2026-12-16). OSM
## has no 12-66, so it takes the corner building OSM calls 12-68 (way
## 284640453, cells x 21-26, y 52-58), with its door on the east wall facing
## 150th Street. The building is repainted with the food palette.
const PIZZERIA_OSM_ID: int = 284640453
const PIZZERIA_DOOR_CELL: Vector2i = Vector2i(26, 55)
const FOOD_PALETTE_ROW: int = 6
## The arrival point: the corner of 150th Street and 12th Road, on the
## sidewalk (James, 2026-12-23). Far enough down the block that neither
## brother stands across the corner lamp and its street blades.
const NEW_GAME_SPAWN: Vector2 = Vector2(27 * 32 + 16, 14 * 32 + 16)
const PIZZERIA_LEVEL: String = "res://src/levels/pizzeria/pizzeria.tscn"
const FOOD_DOOR_ATLAS: Vector2i = Vector2i(3, 6)
const PIZZERIA_ENCOUNTER: String = "res://data/encounters/pizzeria_street.tres"
## The bodega is the 7-Eleven's spot (James, 2026-12-17): 149-48 14th Avenue
## in OSM (way 284640853, cells x 7-17, y 80-86). Like the real store, its
## door faces the parking lot off 14th Avenue, so it is on the north wall:
## walk down into it from the lot.
const BODEGA_DOOR_CELL: Vector2i = Vector2i(12, 80)
const BODEGA_LEVEL: String = "res://src/levels/bodega/bodega.tscn"
## The clothing and gear shop is the Jumbo 99 Cent spot at 12th Road (James,
## 2026-12-17): 12-42 150th Street in OSM (way 284640355, cells x 13-26,
## y 14-22). Its door is on the east wall facing 150th Street, like Freddy's.
const CLOTHING_SHOP_DOOR_CELL: Vector2i = Vector2i(26, 16)
const CLOTHING_SHOP_LEVEL: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
## The street fight waits on the sidewalk south of Freddy's door, between it
## and 14th Avenue (task 17), offset from the spawn point outside the door.
const ENCOUNTER_OFFSET: Vector2 = Vector2(0, 64)
## Hand-placed art for Freddy's corner (first art pass). Authored separately
## (seeded by tools/build_freddys_corner.gd) so re-running this builder never
## overwrites it. Its building art covers Freddy's placeholder tiles, whose
## drawing is turned off; their collision stays.
const FREDDYS_CORNER: String = "res://src/levels/whitestone_150th_st/freddys_corner.tscn"
## The rest of the street's art, generated from the blockout by
## tools/build_street_art.gd. It covers every placeholder tile; Freddy's
## corner draws above it.
const STREET_ART: String = "res://src/levels/whitestone_150th_st/street_art.tscn"
## Whitestone beyond the street (tools/build_whitestone.gd): the Q14 stop and
## the seams where its streets carry on into the next maps. Run that builder first.
const WHITESTONE_LIFE: String = "res://src/levels/whitestone/150th_street_life.tscn"
## Juniper Valley Deli and Grill (James, playtest 06): the northeast corner of
## 150th Street and 12th Road, 12-23 150th Street in OSM (way 284640293). Its
## painted front is as wide as that building and the gap beside it, and 160 px
## tall, a row more than the map has above the wall, so the shop comes one
## tile forward over the sidewalk and leaves the kerb row to walk.
const JUNIPER_LEVEL: String = "res://src/levels/whitestone/juniper_valley.tscn"
const JUNIPER_CELLS := Rect2i(37, 0, 13, 5)
const JUNIPER_DOOR := Rect2(26, 56, 60, 104)
const PT06_STREET: String = "res://assets/environment/pt06/street/"
const PROP_SCENE: String = "res://src/world/props/street_prop.tscn"
const RETAIL_WALL := Vector2i(1, 1)
## Corpodega's canopy, as wide as the building, and its sign by 14th Avenue.
const CORPODEGA_ROOF := Rect2(224, 2560, 352, 38)
const LOT_SIGN := Vector2(468, 2300)
const BUS_STOP_SCRIPT: String = "res://src/world/props/bus_stop.gd"
const COVERED_LAYER_SCRIPT: String = "res://src/world/covered_tile_layer.gd"

## Street furniture without art yet: size in px, solid footprint height,
## colour. Bus stops are poles with signs, placed from the street table.
const PROPS: Dictionary[String, Array] = {
	"traffic_signal": [Vector2(6, 60), 6.0, Color(0.25, 0.3, 0.25)],
	"bike_rack": [Vector2(24, 12), 8.0, Color(0.55, 0.55, 0.6)],
	"mailbox": [Vector2(16, 24), 12.0, Color(0.2, 0.3, 0.6)],
	"hydrant": [Vector2(12, 18), 10.0, Color(0.8, 0.2, 0.2)],
	"street_lamp": [Vector2(6, 64), 6.0, Color(0.35, 0.35, 0.38)],
}


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var size_array: Array = data["size"]
	var size := Vector2i(int(size_array[0]), int(size_array[1]))
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")

	var root := Node2D.new()
	root.set_script(load("res://src/levels/level.gd"))
	root.name = "Whitestone150thSt"
	# Whitestone's exploration theme (docs/MUSIC.md).
	root.set(&"music_cue", &"150th_street")
	var ground: TileMapLayer = _add_layer(root, root, "Ground", tile_set)
	ground.z_index = -10
	_add_bounds(root, size)
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	_own(root, root, world)
	var solids: TileMapLayer = _add_layer(root, world, "Buildings", tile_set)
	solids.y_sort_enabled = true

	var rows: Array = data["ground"]
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			ground.set_cell(Vector2i(x, y), SOURCE, GROUND_TILES[row[x]])
	var pizzeria: Rect2i = _building_rect(data, PIZZERIA_OSM_ID)
	for entry: Array in data["solids"]:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		var atlas := Vector2i(int(entry[2]), int(entry[3]))
		if pizzeria.has_point(cell):
			atlas.y = FOOD_PALETTE_ROW
		solids.set_cell(cell, SOURCE, atlas)
	solids.set_script(load(COVERED_LAYER_SCRIPT))
	var covered: Array[Rect2i] = [Rect2i(Vector2i.ZERO, size)]
	solids.set(&"covered_rects", covered)
	var art: Node2D = (load(STREET_ART) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, world, art)
	var corner: Node2D = (load(FREDDYS_CORNER) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, world, corner)
	var life: Node2D = (load(WHITESTONE_LIFE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, world, life)

	var block_scene: PackedScene = load("res://src/world/props/placeholder_block.tscn")
	var counts: Dictionary[String, int] = {}
	for prop: Dictionary in data["props"]:
		var kind: String = prop["kind"]
		if kind == "bus_stop":
			continue
		var spec: Array = PROPS[kind]
		counts[kind] = counts.get(kind, 0) + 1
		var block: PlaceholderBlock = block_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		block.name = "%s%d" % [kind.to_pascal_case(), counts[kind]]
		block.position = Vector2(float(prop["x"]), float(prop["y"]))
		block.size = spec[0]
		block.footprint_height = spec[1]
		block.color = spec[2]
		if kind == "bike_rack":
			block.style = &"bike_rack"
		_own(root, world, block)

	_add_bus_stops(root, world)
	_add_pizzeria_door(root, world, solids)
	_add_bodega_door(root, world)
	_add_corpodega_front(root, world)
	_add_juniper(root, world, solids)
	_add_east_door(root, world, CLOTHING_SHOP_DOOR_CELL, "ClothingShopDoor", CLOTHING_SHOP_LEVEL, &"clothing_shop_front")

	# The neighborhood's named arrival point (ADR 0031), where the car from
	# Malba pulls up.
	Parts.add_spawn(root, world, &"arrival", NEW_GAME_SPAWN, Vector2.DOWN)

	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = NEW_GAME_SPAWN
	_own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)

	_add_labels(root, data["labels"])

	var camera: GameCamera = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = size.x * TILE
	camera.limit_bottom = size.y * TILE

	var overlay: CanvasLayer = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_own(root, root, overlay)
	overlay.set(&"player", player)
	Parts.add_dialogue_box(root, player)
	Parts.add_menus(root, player)

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


## Door tile on Freddy's east wall, a thin walk-in trigger against it (walk
## into the wall to enter, so walking up the one-tile sidewalk doesn't), and
## the spawn point for coming back out, just south of the door.
func _add_pizzeria_door(root: Node, world: Node, solids: TileMapLayer) -> void:
	var cell: Vector2i = PIZZERIA_DOOR_CELL
	solids.set_cell(cell, SOURCE, FOOD_DOOR_ATLAS)
	var front: Vector2 = _add_east_door(root, world, cell, "PizzeriaDoor", PIZZERIA_LEVEL, &"pizzeria_front")
	Parts.add_encounter(root, world, "PizzeriaStreetFight", front + ENCOUNTER_OFFSET, PIZZERIA_ENCOUNTER,
			Vector2(28, 28), "res://assets/sprites/pt06/street_guy_field.frames.tres")


## Walk-in door on the east wall of [param cell], facing the 150th Street
## sidewalk: a thin trigger against the wall (walk into the wall to enter, so
## walking up the sidewalk doesn't), and the spawn for coming back out just
## south of it. Returns the spawn position.
func _add_east_door(root: Node, world: Node, cell: Vector2i, door_name: String, level: String, spawn_id: StringName) -> Vector2:
	var wall_east: float = (cell.x + 1) * TILE
	var trigger := Rect2(wall_east, cell.y * TILE + 4.0, 4.0, TILE - 8.0)
	Parts.add_door(root, world, door_name, trigger, level, &"entrance")
	# Feet circle top (origin - 18) clears the trigger's bottom edge.
	var front := Vector2(wall_east + TILE / 2.0, (cell.y + 1) * TILE + 16.0)
	Parts.add_spawn(root, world, spawn_id, front, Vector2.DOWN)
	return front


## Thin walk-in trigger on top of the bodega's north wall, and the spawn for
## coming back out, a step north of it in the parking lot.
func _add_bodega_door(root: Node, world: Node) -> void:
	var cell: Vector2i = BODEGA_DOOR_CELL
	var wall_top: float = cell.y * TILE
	var trigger := Rect2(cell.x * TILE + 4.0, wall_top - 4.0, TILE - 8.0, 4.0)
	Parts.add_door(root, world, "BodegaDoor", trigger, BODEGA_LEVEL, &"entrance")
	# Feet circle bottom (origin + 2) stays clear of the trigger's top edge.
	Parts.add_spawn(root, world, &"bodega_front", Vector2(cell.x * TILE + TILE / 2.0, wall_top - 20.0), Vector2.UP)


## The store's back is what the camera sees, so its name goes where people
## coming can read it: the canopy along the roof over the door, and a sign on
## posts at the front of the lot.
func _add_corpodega_front(root: Node, world: Node) -> void:
	var canopy := AtlasTexture.new()
	canopy.atlas = load(PT06_STREET + "corpodega_canopy.png")
	canopy.region = Rect2((canopy.atlas.get_width() - CORPODEGA_ROOF.size.x) / 2.0, 13.0, CORPODEGA_ROOF.size.x, CORPODEGA_ROOF.size.y)
	_add_street_prop(root, world, "CorpodegaCanopy", canopy, CORPODEGA_ROOF.position + Vector2(0, 2), Vector2i(0, 2))
	var sign := Node2D.new()
	sign.set_script(load("res://src/world/props/lot_sign.gd"))
	sign.name = "CorpodegaLotSign"
	sign.position = LOT_SIGN
	var board: Texture2D = load(PT06_STREET + "corpodega_sign.png")
	sign.set(&"texture", board)
	_own(root, world, sign)
	for side: int in [-1, 1]:
		var x: float = LOT_SIGN.x + side * (board.get_width() / 2.0 - 16.0)
		Parts.add_feet(root, world, "CorpodegaPost" + ("West" if side < 0 else "East"), Rect2(x - 5.0, LOT_SIGN.y - 8.0, 10.0, 8.0))


## The corner deli: its painted front, the walk-in trigger under it and the spawn for coming back out.
func _add_juniper(root: Node, world: Node, solids: TileMapLayer) -> void:
	for y: int in range(JUNIPER_CELLS.position.y, JUNIPER_CELLS.end.y):
		for x: int in range(JUNIPER_CELLS.position.x, JUNIPER_CELLS.end.x):
			if solids.get_cell_source_id(Vector2i(x, y)) < 0:
				solids.set_cell(Vector2i(x, y), SOURCE, RETAIL_WALL)
	var corner := Vector2(JUNIPER_CELLS.position.x, JUNIPER_CELLS.end.y) * TILE
	# Always its closed door: the ajar and open pictures show the window
	# through the opening.
	_add_street_prop(root, world, "JuniperFront", load(PT06_STREET + "juniper_front.png"), corner, Vector2i(0, corner.y))
	var door_x: float = corner.x + JUNIPER_DOOR.get_center().x
	Parts.add_door(root, world, "JuniperDoor", Rect2(door_x - 20.0, corner.y, 40.0, 4.0), JUNIPER_LEVEL, &"entrance")
	Parts.add_spawn(root, world, &"juniper_front", Vector2(door_x, corner.y + 28.0), Vector2.DOWN)


func _add_street_prop(root: Node, world: Node, prop_name: String, texture: Texture2D, at: Vector2, base: Vector2i) -> Node2D:
	var prop: Node2D = (load(PROP_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = prop_name
	prop.position = at
	prop.set(&"texture", texture)
	prop.set(&"base", base)
	_own(root, world, prop)
	return prop


## Cells of the building with OSM id [param osm_id], from its bounds.
func _building_rect(data: Dictionary, osm_id: int) -> Rect2i:
	for building: Dictionary in data["buildings"]:
		if int(building["osm_id"]) == osm_id:
			var b: Array = building["bounds"]
			return Rect2i(int(b[0]), int(b[1]), int(b[2]) - int(b[0]) + 1, int(b[3]) - int(b[1]) + 1)
	push_error("no building %d in the blockout" % osm_id)
	return Rect2i()


## The bus stop poles, from the street table, on the kerb side of their cell
## so the one-tile sidewalk stays open. BusStop1 is the northernmost.
func _add_bus_stops(root: Node, world: Node) -> void:
	var hood: Neighborhood = load(Parts.NEIGHBORHOOD)
	var count: int = 0
	for stop: Dictionary in hood.bus_stops:
		if stop["map"] != "150th":
			continue
		count += 1
		var pole: Node2D = (load("res://src/world/props/street_prop.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pole.set_script(load(BUS_STOP_SCRIPT))
		pole.name = "BusStop%d" % count
		var kerb: Dictionary = {"east": 27.0, "west": 5.0, "south": 16.0}
		pole.position = Vector2((stop["cell"] as Vector2i) * TILE) + Vector2(kerb[stop["side"]] as float, 24.0)
		pole.set(&"texture", load("res://assets/placeholder/props/bus_stop.png"))
		pole.set(&"base", Vector2i(12, 84))
		pole.set(&"footprint_radius", 3.0)
		pole.set(&"routes", stop["routes"])
		_own(root, world, pole)
		_add_interactable(root, pole, 8.0, 8.0)


## An Interactable covering the prop's solid footprint plus a margin.
func _add_interactable(root: Node, block: Node2D, width: float, footprint: float) -> void:
	var area := Interactable.new()
	area.name = "Interactable"
	_own(root, block, area)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, footprint) + Vector2.ONE * INTERACT_MARGIN * 2.0
	shape.shape = rect
	shape.position = Vector2(0.0, -footprint / 2.0)
	shape.name = "Shape"
	_own(root, area, shape)


## Reference labels for what OpenStreetMap lists at each spot today. They are
## in the "debug_only" group, so the debug overlay's toggle shows and hides them.
func _add_labels(root: Node, labels: Array) -> void:
	var holder := Node2D.new()
	holder.name = "MapLabels"
	holder.z_index = 50
	_own(root, root, holder)
	holder.add_to_group(&"debug_only", true)
	for i: int in labels.size():
		var entry: Dictionary = labels[i]
		var label := Label.new()
		label.name = "Label%d" % (i + 1)
		var title: String = entry["name"]
		label.text = "%s\n(%s)" % [title, entry["kind"]] if not title.is_empty() else String(entry["kind"])
		label.position = Vector2(float(entry["x"]) * TILE - 80.0, float(entry["y"]) * TILE - 16.0)
		label.size = Vector2(160.0, 32.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 12)
		label.add_theme_constant_override(&"line_spacing", -2)
		label.add_theme_constant_override(&"outline_size", 4)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_own(root, holder, label)


func _add_layer(root: Node, parent: Node, layer_name: String, tile_set: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	_own(root, parent, layer)
	return layer


func _add_bounds(root: Node, size: Vector2i) -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "Bounds"
	bounds.collision_mask = 0
	_own(root, root, bounds)
	var edges: Array[Array] = [
		[Vector2.DOWN, 0.0], [Vector2.UP, -float(size.y * TILE)],
		[Vector2.RIGHT, 0.0], [Vector2.LEFT, -float(size.x * TILE)],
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
