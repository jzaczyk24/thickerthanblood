extends SceneTree
## Derives a front-on sitting frame for the three people who sit on Alex's bed
## (Whitestone playtest 04), from each one's own idle frame: the body dropped
## onto the mattress edge, hands resting on two bent knees, shins and shoes
## below. James's sheets are read, never written. A stopgap until painted
## sitting frames (docs/MISSING_ASSETS.md).
##
##   godot --headless --path . -s res://tools/make_sit.gd
##   godot --headless --path . --import
##
## Writes assets/characters/derived/<who>_sit.png (one 48 x 64 cell, feet on
## the bottom row). tools/bake_before_eleven.gd --frames picks it up as
## pose_sit.

const OUT: String = "res://assets/characters/derived/"
const CAST: String = "res://assets/environment/prologue/before_eleven/cast/"
const CELL: Vector2i = Vector2i(48, 64)
const SITTERS: Array[String] = ["sergio_1990", "alex_1990", "ettore_1990"]
## The south row of the sheets.
const SOUTH_ROW: int = 2
## Where the legs start, and how far the body comes down to sit.
const HEM: int = 43
const DROP: int = 8
## Where the shoes start in the idle frame.
const SHOES: int = 56
## The lap seen head on: the top of each thigh, then the face of the knee.
const LAP_TOP: int = 48
const KNEE_FRONT: int = 52
const KNEE_BOTTOM: int = 55
## How far apart sitting knees and feet fall.
const SPREAD: int = 2
const OUTLINE: Color = Color("#181325")


func _initialize() -> void:
	var err: Error = OK
	for who: String in SITTERS:
		if err == OK:
			err = _bake(who)
	quit(0 if err == OK else 1)


func _bake(who: String) -> Error:
	var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path(CAST + who + "_sheet.png"))
	sheet.convert(Image.FORMAT_RGBA8)
	var idle: Image = sheet.get_region(Rect2i(Vector2i(0, SOUTH_ROW * CELL.y), CELL))
	var out := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var middle: int = CELL.x / 2
	# Shoes on the floor, a little apart.
	for y: int in range(SHOES, CELL.y):
		for x: int in CELL.x:
			if _is_leg(x, y) and idle.get_pixel(x, y).a > 0.0:
				out.set_pixel(x + (-SPREAD if x < middle else SPREAD), y, idle.get_pixel(x, y))
	# Head and body, lowered; the arms come after the lap they rest on.
	_lower(out, idle, false)
	# Each thigh comes forward (lit from above) and drops at the knee.
	for side: int in 2:
		var span: Vector2i = _leg_span(idle, side, middle)
		var cloth: Color = idle.get_pixel((span.x + span.y) / 2, HEM + 6)
		var from: int = span.x - (SPREAD + 1 if side == 0 else 0)
		var to: int = span.y + (SPREAD + 1 if side == 1 else 0)
		for y: int in range(LAP_TOP, KNEE_BOTTOM + 1):
			for x: int in range(from, to + 1):
				var edge: bool = x == from or x == to or y == LAP_TOP or y == KNEE_BOTTOM
				var color: Color = OUTLINE
				if not edge:
					color = cloth.lightened(0.3) if y < KNEE_FRONT else cloth.darkened(0.25)
				out.set_pixel(x, y, color)
	_lower(out, idle, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	return out.save_png(ProjectSettings.globalize_path(OUT + who + "_sit.png"))


## The idle frame above the legs, [constant DROP] rows lower: the arms and
## hands, or everything else.
static func _lower(out: Image, idle: Image, arms: bool) -> void:
	for y: int in range(0, CELL.y - DROP):
		for x: int in CELL.x:
			var color: Color = idle.get_pixel(x, y)
			if color.a > 0.0 and not _is_leg(x, y) and _is_arm(x, y) == arms:
				out.set_pixel(x, y + DROP, color)


## Arms and hands beside and below the hem (as tools/make_walk_ns.gd reads the
## same sheets); everything else from the hem down is legs.
static func _is_arm(x: int, y: int) -> bool:
	return (y >= 30 and y <= 46 and (x < 16 or x >= 32)) or (y == 47 and (x < 15 or x >= 33))


static func _is_leg(x: int, y: int) -> bool:
	return y >= HEM and not _is_arm(x, y)


## The first and last opaque column of one leg (0 left, 1 right), halfway
## down the shin.
static func _leg_span(idle: Image, side: int, middle: int) -> Vector2i:
	var from: int = 16 if side == 0 else middle
	var to: int = middle - 1 if side == 0 else 31
	var first: int = to
	var last: int = from
	for x: int in range(from, to + 1):
		if idle.get_pixel(x, HEM + 6).a > 0.0:
			first = mini(first, x)
			last = maxi(last, x)
	return Vector2i(first, last)
