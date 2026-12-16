extends SceneTree
## Draws the placeholder street tileset image (32 px tiles, flat colours).
##
##   godot --headless --path . -s res://tools/make_placeholder_tiles.gd
##
## Writes assets/placeholder/tiles/street_tiles.png. The TileSet that uses it
## (street_tiles.tres) is edited in the editor; re-running this only redraws
## pixels, so keep the atlas layout below stable.
##
## Atlas layout (column, row):
##   row 0  ground: 0 grass, 1 sidewalk, 2 asphalt, 3 asphalt with centre line,
##          4 curb (sidewalk with kerb edge at the bottom),
##          5 curb (sidewalk with kerb edge at the top)
##   rows 1-4  building palettes (1 residential A, 2 retail, 3 civic,
##          4 residential B): 0 roof, 1 wall, 2 wall with window, 3 wall with door
##   row 5  more ground and edges: 0 asphalt with vertical centre line (on the
##          right edge), 1 sidewalk with kerb on the right, 2 sidewalk with kerb on
##          the left, 3 crosswalk (bars run up-down), 4 crosswalk (bars run
##          left-right), 5 parking lot, 6 railing (solid), 7 parkway lanes (solid)
##   rows 6-7  building palettes (6 food and drink, 7 garages and sheds),
##          same columns as rows 1-4
##   row 8  0 concrete (driveways), 1 water (solid), 2 trees (solid), 3 dirt

## Placeholders are drawn on a 16 px design grid and saved at SCALE times that,
## so the atlas holds 32 px tiles (ADR 0004).
const TILE: int = 16
const SCALE: int = 2
const COLUMNS: int = 8
const ROWS: int = 9
const OUTPUT: String = "res://assets/placeholder/tiles/street_tiles.png"

const GRASS: Color = Color(0.3, 0.42, 0.28)
const SIDEWALK: Color = Color(0.62, 0.62, 0.6)
const SIDEWALK_JOINT: Color = Color(0.55, 0.55, 0.53)
const KERB: Color = Color(0.45, 0.45, 0.45)
const ASPHALT: Color = Color(0.22, 0.22, 0.25)
const LINE: Color = Color(0.85, 0.75, 0.2)
const WINDOW: Color = Color(0.55, 0.7, 0.8)
const DOOR: Color = Color(0.3, 0.2, 0.15)

## Wall and roof colours for each building palette.
const PALETTES: Array[Array] = [
	[Color(0.55, 0.45, 0.4), Color(0.4, 0.3, 0.28)],
	[Color(0.6, 0.55, 0.45), Color(0.45, 0.4, 0.32)],
	[Color(0.5, 0.5, 0.58), Color(0.35, 0.35, 0.42)],
	[Color(0.7, 0.62, 0.52), Color(0.38, 0.33, 0.3)],
	[Color(0.85, 0.55, 0.3), Color(0.55, 0.25, 0.2)],
	[Color(0.6, 0.6, 0.6), Color(0.45, 0.45, 0.47)],
]
## Atlas row of each palette above.
const PALETTE_ROWS: Array[int] = [1, 2, 3, 4, 6, 7]
const CONCRETE: Color = Color(0.7, 0.7, 0.66)
const WATER: Color = Color(0.3, 0.55, 0.75)
const TREE: Color = Color(0.2, 0.35, 0.18)
const DIRT: Color = Color(0.5, 0.42, 0.3)
const CROSSWALK: Color = Color(0.85, 0.85, 0.82)
const PARKING: Color = Color(0.3, 0.3, 0.32)
const RAILING: Color = Color(0.55, 0.55, 0.5)
const PARKWAY: Color = Color(0.17, 0.17, 0.2)


func _initialize() -> void:
	var image: Image = Image.create_empty(TILE * COLUMNS, TILE * ROWS, false, Image.FORMAT_RGBA8)
	_draw_ground(image)
	for palette: int in PALETTES.size():
		_draw_building(image, PALETTE_ROWS[palette], PALETTES[palette][0], PALETTES[palette][1])
	_draw_extras(image, 5)
	_draw_nature(image, 8)
	image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	var err: Error = image.save_png(OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	quit(0 if err == OK else 1)


func _draw_ground(image: Image) -> void:
	_fill(image, 0, 0, Rect2i(0, 0, TILE, TILE), GRASS)
	_fill(image, 1, 0, Rect2i(0, 0, TILE, TILE), SIDEWALK)
	_fill(image, 1, 0, Rect2i(0, 0, TILE, 1), SIDEWALK_JOINT)
	_fill(image, 1, 0, Rect2i(0, 0, 1, TILE), SIDEWALK_JOINT)
	_fill(image, 2, 0, Rect2i(0, 0, TILE, TILE), ASPHALT)
	_fill(image, 3, 0, Rect2i(0, 0, TILE, TILE), ASPHALT)
	_fill(image, 3, 0, Rect2i(0, TILE - 2, TILE, 2), LINE)
	_fill(image, 4, 0, Rect2i(0, 0, TILE, TILE), SIDEWALK)
	_fill(image, 4, 0, Rect2i(0, TILE - 3, TILE, 3), KERB)
	_fill(image, 5, 0, Rect2i(0, 0, TILE, TILE), SIDEWALK)
	_fill(image, 5, 0, Rect2i(0, 0, TILE, 3), KERB)


func _draw_extras(image: Image, row: int) -> void:
	_fill(image, 0, row, Rect2i(0, 0, TILE, TILE), ASPHALT)
	_fill(image, 0, row, Rect2i(TILE - 2, 0, 2, TILE), LINE)
	_fill(image, 1, row, Rect2i(0, 0, TILE, TILE), SIDEWALK)
	_fill(image, 1, row, Rect2i(TILE - 3, 0, 3, TILE), KERB)
	_fill(image, 2, row, Rect2i(0, 0, TILE, TILE), SIDEWALK)
	_fill(image, 2, row, Rect2i(0, 0, 3, TILE), KERB)
	_fill(image, 3, row, Rect2i(0, 0, TILE, TILE), ASPHALT)
	_fill(image, 4, row, Rect2i(0, 0, TILE, TILE), ASPHALT)
	for i: int in 4:
		_fill(image, 3, row, Rect2i(i * 4 + 1, 0, 2, TILE), CROSSWALK)
		_fill(image, 4, row, Rect2i(0, i * 4 + 1, TILE, 2), CROSSWALK)
	_fill(image, 5, row, Rect2i(0, 0, TILE, TILE), PARKING)
	_fill(image, 5, row, Rect2i(0, 0, 1, TILE), CROSSWALK)
	_fill(image, 6, row, Rect2i(0, 0, TILE, TILE), PARKWAY)
	_fill(image, 6, row, Rect2i(0, 5, TILE, 4), RAILING)
	_fill(image, 6, row, Rect2i(0, 9, TILE, 2), RAILING.darkened(0.4))
	_fill(image, 7, row, Rect2i(0, 0, TILE, TILE), PARKWAY)
	_fill(image, 7, row, Rect2i(7, 2, 2, 6), CROSSWALK.darkened(0.2))


func _draw_nature(image: Image, row: int) -> void:
	_fill(image, 0, row, Rect2i(0, 0, TILE, TILE), CONCRETE)
	_fill(image, 0, row, Rect2i(0, TILE - 1, TILE, 1), CONCRETE.darkened(0.15))
	_fill(image, 1, row, Rect2i(0, 0, TILE, TILE), WATER)
	_fill(image, 1, row, Rect2i(3, 4, 6, 1), WATER.lightened(0.4))
	_fill(image, 1, row, Rect2i(8, 10, 5, 1), WATER.lightened(0.4))
	_fill(image, 2, row, Rect2i(0, 0, TILE, TILE), GRASS)
	_fill(image, 2, row, Rect2i(1, 1, 14, 12), TREE)
	_fill(image, 2, row, Rect2i(3, 2, 5, 4), TREE.lightened(0.2))
	_fill(image, 2, row, Rect2i(7, 12, 2, 4), DOOR)
	_fill(image, 3, row, Rect2i(0, 0, TILE, TILE), DIRT)


func _draw_building(image: Image, row: int, wall: Color, roof: Color) -> void:
	_fill(image, 0, row, Rect2i(0, 0, TILE, TILE), roof)
	_fill(image, 0, row, Rect2i(0, TILE - 2, TILE, 2), roof.darkened(0.3))
	for column: int in [1, 2, 3]:
		_fill(image, column, row, Rect2i(0, 0, TILE, TILE), wall)
	_fill(image, 2, row, Rect2i(4, 3, 8, 8), WINDOW)
	_fill(image, 3, row, Rect2i(4, 3, 8, 13), DOOR)


func _fill(image: Image, column: int, row: int, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(rect.position + Vector2i(column, row) * TILE, rect.size), color)
