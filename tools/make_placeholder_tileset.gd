extends SceneTree
## Builds assets/placeholder/tiles/street_tiles.tres from the image drawn by
## make_placeholder_tiles.gd (run that first, then `godot --headless --import`).
##
##   godot --headless --path . -s res://tools/make_placeholder_tileset.gd
##
## Solid tiles (buildings, railing, parkway) get a full-tile collision polygon
## on physics layer 0 ("world") and sort from their bottom edge. Everything
## else is walkable ground. Overwrites the TileSet, so redo any hand edits.

const IMAGE: String = "res://assets/placeholder/tiles/street_tiles.png"
const OUTPUT: String = "res://assets/placeholder/tiles/street_tiles.tres"
const TILE: int = 32

## Atlas coordinates of every tile, and whether it is solid.
const GROUND: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5),
	Vector2i(0, 8), Vector2i(3, 8),
]
const SOLID_EXTRAS: Array[Vector2i] = [Vector2i(6, 5), Vector2i(7, 5), Vector2i(1, 8), Vector2i(2, 8)]
const BUILDING_ROWS: Array[int] = [1, 2, 3, 4, 6, 7]


func _initialize() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = load(IMAGE)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)

	for coords: Vector2i in GROUND:
		source.create_tile(coords)
	var solid: Array[Vector2i] = SOLID_EXTRAS.duplicate()
	for row: int in BUILDING_ROWS:
		for column: int in 4:
			solid.append(Vector2i(column, row))
	var half: float = TILE / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half),
	])
	for coords: Vector2i in solid:
		source.create_tile(coords)
		var data: TileData = source.get_tile_data(coords, 0)
		data.y_sort_origin = int(half)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)

	var err: Error = ResourceSaver.save(tile_set, OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	quit(0 if err == OK else 1)
