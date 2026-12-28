extends SceneTree
## Seeds the Freddy's corner decoration scene (first art pass, PR 25 brief):
##
##   godot --headless --path . -s res://tools/build_freddys_corner.gd
##
## Writes src/levels/whitestone_150th_st/freddys_corner.tscn, which
## tools/build_150th_street.gd instances into the street's World. The corner
## scene is the decoration source: once it is edited by hand in the editor,
## stop re-running this script. Re-running the street builder never touches it.
##
## Coordinates are street map pixels (the corner scene sits at the origin).
## Physics is unchanged: the art covers Freddy's placeholder tiles, which keep
## their collision, and the paving draws over walkable ground only.

const OUTPUT: String = "res://src/levels/whitestone_150th_st/freddys_corner.tscn"
const ART: String = "res://assets/environment/whitestone/"
const Parts := preload("res://tools/level_parts.gd")
const PROP_SCENE: String = "res://src/world/props/street_prop.tscn"
const SOURCE: int = 0

## Freddy's east-entry front: top left (672, 1536), 192x352, footprint top at
## y = 1664 (four tiles of roof and wall rise above it).
const FREDDYS_TOP_LEFT: Vector2i = Vector2i(672, 1536)
const FREDDYS_RISE: int = 128

## Paving: 150th Street's west sidewalk (x 27) and kerb strip (x 28) from the
## alley north of the neighbour down to 14th Avenue, the two sidewalk cells in
## Freddy's footprint notch, and 14th Avenue's north sidewalk in front of it.
const SIDEWALK_X: int = 27
const KERB_X: int = 28
const FIRST_ROW: int = 44
const AVENUE_ROW: int = 59
const AVENUE_FIRST_X: int = 20
const NOTCH: Array[Vector2i] = [Vector2i(25, 58), Vector2i(26, 58)]

const SLABS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const EAST_KERB := Vector2i(4, 0)
const SOUTH_KERB := Vector2i(5, 0)
const SE_CORNER := Vector2i(0, 2)
const LEAF_KERB := Vector2i(5, 5)
## Overlays drawn above the paving.
const OVERLAYS: Dictionary[Vector2i, Vector2i] = {
	Vector2i(27, 55): Vector2i(2, 5),  # mat outside Freddy's door
	Vector2i(27, 48): Vector2i(6, 2),  # leaves A
	Vector2i(28, 57): Vector2i(7, 2),  # leaves B
	Vector2i(23, 59): Vector2i(6, 2),  # leaves A
}
const LEAF_KERB_CELLS: Array[Vector2i] = [Vector2i(28, 52)]

## name, texture, ground point in map px, base pixel in the art, footprint.
## Poles stand on the kerb edge, clear of the one-tile walking lane.
const PROPS: Array[Array] = [
	["Lamp", "props/lamp_150.png", Vector2(924, 1912), Vector2i(45, 156), 4.0],
	# The low brick planter by the entrance is part of Freddy's art and solid.
	# With flowers in it, it reads as one.
	["PlanterMums", "props/mums.png", Vector2(850, 1829), Vector2i(14, 28), 0.0],
	["Hydrant", "props/hydrant.png", Vector2(920, 1572), Vector2i(11, 32), 6.0],
]


func _initialize() -> void:
	var tile_set: TileSet = load(ART + "street.tres")
	var root := Node2D.new()
	root.name = "FreddysCorner"
	root.y_sort_enabled = true

	var paving := _layer(root, "Paving", tile_set, -7)
	var marks := _layer(root, "SurfaceMarks", tile_set, -6)
	for y: int in range(FIRST_ROW, AVENUE_ROW):
		paving.set_cell(Vector2i(SIDEWALK_X, y), SOURCE, _slab(SIDEWALK_X, y))
		var kerb := Vector2i(KERB_X, y)
		paving.set_cell(kerb, SOURCE, LEAF_KERB if kerb in LEAF_KERB_CELLS else EAST_KERB)
	for cell: Vector2i in NOTCH:
		paving.set_cell(cell, SOURCE, _slab(cell.x, cell.y))
	for x: int in range(AVENUE_FIRST_X, KERB_X):
		paving.set_cell(Vector2i(x, AVENUE_ROW), SOURCE, SOUTH_KERB)
	paving.set_cell(Vector2i(KERB_X, AVENUE_ROW), SOURCE, SE_CORNER)
	for cell: Vector2i in OVERLAYS:
		marks.set_cell(cell, SOURCE, OVERLAYS[cell])

	var prop_scene: PackedScene = load(PROP_SCENE)
	var freddys: Node2D = prop_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	freddys.name = "Freddys"
	freddys.position = Vector2(FREDDYS_TOP_LEFT + Vector2i(0, FREDDYS_RISE))
	freddys.set(&"texture", load(ART + "shops/freddys_east.png"))
	freddys.set(&"base", Vector2i(0, FREDDYS_RISE))
	_own(root, root, freddys)
	# The building is split in two (James, 2026-12-28): the carpet store has
	# the 14th Avenue corner, Jimmy's the half toward the middle of the block.
	# A placeholder front over the corner half until there is painted art.
	var carpet: Node2D = prop_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	carpet.name = "CarpetFront"
	carpet.position = freddys.position
	carpet.set(&"texture", load("res://assets/placeholder/props/carpet_front.png"))
	carpet.set(&"base", Vector2i(0, FREDDYS_RISE))
	_own(root, root, carpet)
	for spec: Array in PROPS:
		var prop: Node2D = prop_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		prop.name = spec[0]
		prop.position = spec[2]
		prop.set(&"texture", load(ART + String(spec[1])))
		prop.set(&"base", spec[3])
		prop.set(&"footprint_radius", spec[4])
		_own(root, root, prop)
		if spec[0] == "Lamp":
			var hood: Neighborhood = load(Parts.NEIGHBORHOOD)
			Parts.add_lamp_sign(root, prop, hood, hood.to_shared("150th", spec[2] as Vector2))

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


func _slab(x: int, y: int) -> Vector2i:
	return SLABS[(x * 7 + y * 3) % SLABS.size()]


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
