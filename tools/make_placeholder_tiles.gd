extends SceneTree
## Draws the placeholder street tileset image (16 px tiles, flat colours).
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
##   rows 1-3  building palettes A, B, C:
##          0 roof, 1 wall, 2 wall with window, 3 wall with door

const TILE: int = 16
const COLUMNS: int = 8
const ROWS: int = 4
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
]


func _initialize() -> void:
	var image: Image = Image.create_empty(TILE * COLUMNS, TILE * ROWS, false, Image.FORMAT_RGBA8)
	_draw_ground(image)
	for palette: int in PALETTES.size():
		_draw_building(image, palette + 1, PALETTES[palette][0], PALETTES[palette][1])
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


func _draw_building(image: Image, row: int, wall: Color, roof: Color) -> void:
	_fill(image, 0, row, Rect2i(0, 0, TILE, TILE), roof)
	_fill(image, 0, row, Rect2i(0, TILE - 2, TILE, 2), roof.darkened(0.3))
	for column: int in [1, 2, 3]:
		_fill(image, column, row, Rect2i(0, 0, TILE, TILE), wall)
	_fill(image, 2, row, Rect2i(4, 3, 8, 8), WINDOW)
	_fill(image, 3, row, Rect2i(4, 3, 8, 13), DOOR)


func _fill(image: Image, column: int, row: int, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(rect.position + Vector2i(column, row) * TILE, rect.size), color)
