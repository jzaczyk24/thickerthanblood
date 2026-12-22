extends SceneTree
## Derives straight north and south walk cycles for the brothers from their
## own idle frames: elbows in, a narrower stance, feet and hands alternating
## (Whitestone playtest 02). James's sheets are read, never written; the
## diagonal and side rows are untouched. A stopgap until painted frames.
##
##   godot --headless --path . -s res://tools/make_walk_ns.gd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/make_walk_ns.gd -- --frames
##
## Writes assets/characters/derived/<who>_walk_ns.png (4 x 2 cells of 48 x 64,
## row 0 south, row 1 north), then points walk_s and walk_n of each brother's
## SpriteFrames at it.

const OUT: String = "res://assets/characters/derived/"
const CELL: Vector2i = Vector2i(48, 64)
const BROTHERS: Array[String] = ["sergio", "alex"]
## Sheet rows of the source art for south and north.
const SOURCE_ROWS: Array[int] = [2, 6]
## Per walk frame: left foot lift, right foot lift, body bob, left hand, right hand.
const STEPS: Array[Array] = [[3, 0, -1, 1, -1], [0, 0, 0, 0, 0], [0, 3, -1, -1, 1], [0, 0, 0, 0, 0]]


func _initialize() -> void:
	var frames_pass: bool = OS.get_cmdline_user_args().has("--frames")
	var err: Error = OK
	for who: String in BROTHERS:
		if err == OK:
			err = _write_frames(who) if frames_pass else _bake(who)
	quit(0 if err == OK else 1)


func _bake(who: String) -> Error:
	var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path(
			"res://assets/characters/%s/%s_sheet.png" % [who, who]))
	sheet.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(CELL.x * STEPS.size(), CELL.y * SOURCE_ROWS.size(), false, Image.FORMAT_RGBA8)
	for row: int in SOURCE_ROWS.size():
		var idle: Image = sheet.get_region(Rect2i(Vector2i(0, SOURCE_ROWS[row] * CELL.y), CELL))
		for step: int in STEPS.size():
			var frame: Image = _step(idle, STEPS[step])
			out.blit_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(step, row) * CELL)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	return out.save_png(ProjectSettings.globalize_path(OUT + who + "_walk_ns.png"))


## Where the arms are in an idle front or back frame; the rest below the
## hoodie or jacket hem is legs.
static func _is_arm(x: int, y: int) -> bool:
	return (y >= 30 and y <= 46 and (x < 16 or x >= 32)) or (y == 47 and (x < 15 or x >= 33))


static func _is_leg(x: int, y: int) -> bool:
	return y >= 43 and not _is_arm(x, y)


func _step(idle: Image, step: Array) -> Image:
	var left := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var right := left.duplicate() as Image
	var upper := left.duplicate() as Image
	for y: int in CELL.y:
		for x: int in CELL.x:
			var color: Color = idle.get_pixel(x, y)
			if not _is_leg(x, y):
				upper.set_pixel(x, y, color)
				continue
			var leg: Image = left if x < CELL.x / 2 else right
			leg.set_pixel(x, y, color)
			# Thighs carry on up under the hem, so a lift or bob shows no gap.
			if y == 43 and color.a > 0.0:
				for above: int in [40, 41, 42]:
					leg.set_pixel(x, above, color)
	var swung := upper.duplicate() as Image
	# Forearms and hands move; the shoulders stay put.
	for y: int in range(36, 48):
		for x: int in CELL.x:
			var dy: int = step[3] if x < 16 else (step[4] if x >= 32 else 0)
			if dy != 0 and (y > 36 or dy < 0):
				swung.set_pixel(x, y, upper.get_pixel(x, y - dy) if y - dy < CELL.y else Color(0, 0, 0, 0))
	var frame := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, CELL)
	# A narrower stance: each leg a pixel towards the middle.
	frame.blend_rect(left, whole, Vector2i(1, -step[0]))
	frame.blend_rect(right, whole, Vector2i(-1, -step[1]))
	frame.blend_rect(swung, whole, Vector2i(0, step[2]))
	return frame


func _write_frames(who: String) -> Error:
	var path: String = "res://assets/characters/%s/%s_frames.tres" % [who, who]
	var frames: SpriteFrames = load(path)
	var sheet: Texture2D = load(OUT + who + "_walk_ns.png")
	for row: int in 2:
		var animation: StringName = [&"walk_s", &"walk_n"][row]
		for step: int in STEPS.size():
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2(step, row) * Vector2(CELL), CELL)
			frames.set_frame(animation, step, atlas)
	return ResourceSaver.save(frames, path)
