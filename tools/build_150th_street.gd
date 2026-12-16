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

## Street furniture: size in px, solid footprint height, colour.
## Props the player can interact with (placeholder, no content yet).
const INTERACTIVE_PROPS: Array[String] = ["bus_stop"]
## Extra reach around a prop's footprint for its Interactable.
const INTERACT_MARGIN: float = 8.0

## The pizzeria (placeholder storefront until James picks one): the food and
## drink building at the south-west corner of 150th Street and 14th Avenue.
## Its door goes in this cell of the building's south wall.
const PIZZERIA_DOOR_CELL: Vector2i = Vector2i(4, 58)
const PIZZERIA_LEVEL: String = "res://src/levels/pizzeria/pizzeria.tscn"
const FOOD_DOOR_ATLAS: Vector2i = Vector2i(3, 6)
const PIZZERIA_ENCOUNTER: String = "res://data/encounters/pizzeria_street.tres"
## The street fight waits on the sidewalk, east of the pizzeria door, from
## the spawn point outside the door (task 17).
const ENCOUNTER_OFFSET: Vector2 = Vector2(96, 0)

const PROPS: Dictionary[String, Array] = {
	"bus_stop": [Vector2(8, 48), 8.0, Color(0.2, 0.45, 0.8)],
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
	for entry: Array in data["solids"]:
		solids.set_cell(Vector2i(int(entry[0]), int(entry[1])), SOURCE, Vector2i(int(entry[2]), int(entry[3])))

	var block_scene: PackedScene = load("res://src/world/props/placeholder_block.tscn")
	var counts: Dictionary[String, int] = {}
	for prop: Dictionary in data["props"]:
		var kind: String = prop["kind"]
		var spec: Array = PROPS[kind]
		counts[kind] = counts.get(kind, 0) + 1
		var block: PlaceholderBlock = block_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		block.name = "%s%d" % [kind.to_pascal_case(), counts[kind]]
		block.position = Vector2(float(prop["x"]), float(prop["y"]))
		block.size = spec[0]
		block.footprint_height = spec[1]
		block.color = spec[2]
		_own(root, world, block)
		if kind in INTERACTIVE_PROPS:
			_add_interactable(root, block, spec[0].x, spec[1])

	_add_pizzeria_door(root, world, solids)

	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	var spawn: Array = data["player_spawn"]
	player.position = Vector2(float(spawn[0]), float(spawn[1]))
	_own(root, world, player)
	player.unique_name_in_owner = true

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


## Door tile on the pizzeria's south wall, a walk-in trigger just below it,
## and the spawn point for coming back out.
func _add_pizzeria_door(root: Node, world: Node, solids: TileMapLayer) -> void:
	var cell: Vector2i = PIZZERIA_DOOR_CELL
	solids.set_cell(cell, SOURCE, FOOD_DOOR_ATLAS)
	var wall_bottom: float = (cell.y + 1) * TILE
	var trigger := Rect2(cell.x * TILE + 4.0, wall_bottom, TILE - 8.0, 12.0)
	Parts.add_door(root, world, "PizzeriaDoor", trigger, PIZZERIA_LEVEL, &"entrance")
	# Feet circle top (origin - 18) clears the trigger's bottom edge.
	var front := Vector2(cell.x * TILE + TILE / 2.0, wall_bottom + 32.0)
	Parts.add_spawn(root, world, &"pizzeria_front", front, Vector2.DOWN)
	Parts.add_encounter(root, world, "PizzeriaStreetFight", front + ENCOUNTER_OFFSET, PIZZERIA_ENCOUNTER)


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
