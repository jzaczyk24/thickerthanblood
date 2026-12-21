extends SceneTree
## Bakes James's Darius and Tina portrait sheets (assets/portraits/party/source,
## 4 x 2 sheets read left to right, top to bottom) into the dialogue portrait
## pipeline: one transparent PNG per expression at 128 x 128 and 64 x 64 in
## assets/portraits/party/{128,64}/, plus index.json (same shape as
## assets/portraits/prologue/index.json).
##
##   godot --headless --path . -s res://tools/bake_party_portraits.gd
##   godot --headless --path . --import
##
## Each row is cropped to one square shared by its four expressions, so faces
## don't jump between moods, and the square ends at the bottom of the art
## (bottom alignment). Alpha is snapped to fully on or off for clean pixel
## edges. Everything written is derived: rerun it rather than editing outputs.

const SOURCE: String = "res://assets/portraits/party/source/"
const OUT: String = "res://assets/portraits/party/"
const SIZES: Array[int] = [128, 64]
const COLUMNS: int = 4
const ROWS: int = 2
## Sheet name -> expression ids, row-major (James, 2026-12-18).
const SHEETS: Dictionary[String, Array] = {
	"darius": [
		"darius_1990_neutral", "darius_1990_smirk", "darius_1990_question", "darius_1990_worried",
		"darius_2002_neutral", "darius_2002_grin", "darius_2002_disbelief", "darius_2002_angry",
	],
	"tina": [
		"tina_civilian_neutral", "tina_civilian_smirk", "tina_civilian_laugh", "tina_civilian_sad",
		"tina_ems_focused", "tina_ems_command", "tina_ems_reassuring", "tina_ems_exhausted",
	],
}
## Alpha below this counts as background (the sheets carry faint speckle).
const ALPHA_CUT: float = 0.5
## Opaque pixels a column or row needs before it counts as art when measuring.
const MIN_RUN: int = 6


func _initialize() -> void:
	var index: Dictionary = {}
	for sheet: String in SHEETS:
		if _bake(sheet, SHEETS[sheet], index) != OK:
			quit(1)
			return
	var file: FileAccess = FileAccess.open(OUT + "index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(index, "  ", false) + "\n")
	quit(0)


func _bake(sheet: String, ids: Array, index: Dictionary) -> Error:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE + sheet + ".png"))
	if image == null or image.is_empty():
		push_error("can't read %s%s.png" % [SOURCE, sheet])
		return FAILED
	image.convert(Image.FORMAT_RGBA8)
	var cell: Vector2i = Vector2i(image.get_width() / COLUMNS, image.get_height() / ROWS)
	for row: int in ROWS:
		var cells: Array[Image] = []
		var bounds: Rect2i = Rect2i()
		for column: int in COLUMNS:
			var piece: Image = image.get_region(Rect2i(Vector2i(column, row) * cell, cell))
			_snap_alpha(piece)
			cells.append(piece)
			var used: Rect2i = _art_rect(piece)
			bounds = used if bounds.size == Vector2i.ZERO else bounds.merge(used)
		var square: Rect2i = _square(bounds, cell)
		for column: int in COLUMNS:
			var frame: int = row * COLUMNS + column
			var id: String = ids[frame]
			index[id] = {"sheet": sheet, "frame": frame, "columns": COLUMNS, "facing": "right"}
			var crop: Image = cells[column].get_region(square)
			for size: int in SIZES:
				var out: Image = crop.duplicate() as Image
				out.resize(size, size, Image.INTERPOLATE_LANCZOS)
				_snap_alpha(out)
				var dir: String = OUT + str(size) + "/"
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
				if out.save_png(ProjectSettings.globalize_path(dir + id + ".png")) != OK:
					push_error("can't write %s%s.png" % [dir, id])
					return FAILED
	print("baked %s: %d expressions" % [sheet, ids.size()])
	return OK


## Alpha to 0 or 255; transparent pixels also lose their colour.
func _snap_alpha(image: Image) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			image.set_pixel(x, y, Color(c, 1.0) if c.a >= ALPHA_CUT else Color(0, 0, 0, 0))


## Bounds of the art, ignoring stray specks: rows and columns with fewer than
## MIN_RUN opaque pixels don't count.
func _art_rect(image: Image) -> Rect2i:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var cols: PackedInt32Array = PackedInt32Array()
	cols.resize(w)
	var rows: PackedInt32Array = PackedInt32Array()
	rows.resize(h)
	for y: int in h:
		for x: int in w:
			if image.get_pixel(x, y).a > 0.0:
				cols[x] += 1
				rows[y] += 1
	var left: int = 0
	while left < w - 1 and cols[left] < MIN_RUN:
		left += 1
	var right: int = w - 1
	while right > left and cols[right] < MIN_RUN:
		right -= 1
	var top: int = 0
	while top < h - 1 and rows[top] < MIN_RUN:
		top += 1
	var bottom: int = h - 1
	while bottom > top and rows[bottom] < MIN_RUN:
		bottom -= 1
	return Rect2i(left, top, right - left + 1, bottom - top + 1)


## The smallest square holding [param bounds], centred on it horizontally,
## ending at its bottom edge, kept inside the cell.
func _square(bounds: Rect2i, cell: Vector2i) -> Rect2i:
	var side: int = mini(maxi(bounds.size.x, bounds.size.y), mini(cell.x, cell.y))
	var x: int = clampi(bounds.get_center().x - side / 2, 0, cell.x - side)
	var y: int = clampi(bounds.end.y - side, 0, cell.y - side)
	return Rect2i(x, y, side, side)
