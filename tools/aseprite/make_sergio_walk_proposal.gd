extends SceneTree
## Proposal for Sergio's walk (docs/production/aseprite.md), for James to judge
## before anything in the game changes. Writes a sheet to import into
## Aseprite; no approved art is written.
##
##   godot --headless --path . -s res://tools/aseprite/make_sergio_walk_proposal.gd
##
## Diagonals (se, sw, nw, ne): the second walk frame's head and torso are used
## in all four frames, so the arms stop flaring and the head stops drifting.
## Elbows are drawn in and each forearm swings out and in by turns (James: in
## between today's swagger and arms held still). Legs stay as drawn. North and south are the approved
## derived frames; east, west and every idle are James's, unchanged.

const SHEET: String = "res://assets/characters/sergio/sergio_sheet.png"
const WALK_NS: String = "res://assets/characters/derived/sergio_walk_ns.png"
const OUT: String = "res://source/art/sprites/characters/sergio/sergio_overworld_proposed.input.png"
const CELL: Vector2i = Vector2i(48, 64)
const DIAGONAL_ROWS: Array[int] = [1, 3, 5, 7]
## Below this row the source frame's legs show; hands reach further down.
const HEM: int = 42
## Per walk frame: left hand, right hand, down (+) or up.
const SWING: Array[Vector2i] = [Vector2i(1, -1), Vector2i(0, 0), Vector2i(-1, 1), Vector2i(0, 0)]
## Per walk frame: how far the left and right forearms are drawn in.
const TUCK: Array[Vector2i] = [Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 1)]
## Per diagonal row: last column of the left arm, first column of the right.
const ARMS: Dictionary = {1: Vector2i(17, 35), 3: Vector2i(15, 33), 5: Vector2i(18, 32), 7: Vector2i(13, 31)}
## The upper arm starts here and is drawn in 1 px; the forearm starts below.
const SHOULDER: int = 28
const ELBOW: int = 34
const OUTLINE: Color = Color8(17, 15, 25)


func _initialize() -> void:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	sheet.convert(Image.FORMAT_RGBA8)
	var out := sheet.duplicate() as Image
	var ns := Image.load_from_file(ProjectSettings.globalize_path(WALK_NS))
	ns.convert(Image.FORMAT_RGBA8)
	# South is sheet row 2, north row 6.
	for i: int in 2:
		out.blit_rect(ns, Rect2i(0, i * CELL.y, CELL.x * 4, CELL.y), Vector2i(CELL.x, [2, 6][i] * CELL.y))
	for row: int in DIAGONAL_ROWS:
		var frames: Array[Image] = []
		for column: int in range(1, 5):
			frames.append(sheet.get_region(Rect2i(Vector2i(column, row) * CELL, CELL)))
		for step: int in 4:
			out.blit_rect(_tuck(_step(frames, step), ARMS[row], TUCK[step]), Rect2i(Vector2i.ZERO, CELL), Vector2i(step + 1, row) * CELL)
	quit(0 if out.save_png(ProjectSettings.globalize_path(OUT)) == OK else 1)


static func _is_hand(color: Color) -> bool:
	var skin: bool = color.r8 > 130 and color.r8 > color.g8 + 30 and color.b8 < 120
	var watch: bool = [Color8(105, 97, 121), Color8(69, 63, 82), Color8(214, 227, 246)].has(color)
	return skin or watch


static func _is_pants(color: Color) -> bool:
	return color.a > 0.0 and color.g8 >= color.r8 - 5 and color.g8 > color.b8 + 10 and color.r8 < 190


## The pixels below the hem that belong to the hands and their outline.
static func _hands(image: Image) -> Dictionary:
	var hands: Dictionary = {}
	for y: int in range(36, 47):
		for x: int in CELL.x:
			if image.get_pixel(x, y).a > 0.0 and _is_hand(image.get_pixel(x, y)):
				hands[Vector2i(x, y)] = true
	for at: Vector2i in hands.keys():
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var near: Vector2i = at + Vector2i(dx, dy)
				if image.get_pixelv(near).is_equal_approx(OUTLINE):
					hands[near] = true
	return hands


## Moves the arms towards the body, over the torso.
static func _tuck(frame: Image, arms: Vector2i, amount: Vector2i) -> Image:
	var body := frame.duplicate() as Image
	var moved := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	for y: int in range(SHOULDER, HEM + 6):
		for x: int in CELL.x:
			var color: Color = frame.get_pixel(x, y)
			var left: bool = x <= arms.x
			# Trousers outside the arm columns stay with the legs.
			if color.a == 0.0 or not (left or x >= arms.y) or (y >= HEM and _is_pants(color)):
				continue
			var inward: int = 1 if y < ELBOW else (amount.x if left else amount.y)
			body.set_pixel(x, y, Color(0, 0, 0, 0))
			moved.set_pixel(x + (inward if left else -inward), y, color)
	body.blend_rect(moved, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
	return body


static func _step(frames: Array[Image], step: int) -> Image:
	var source: Image = frames[step]
	var torso: Image = frames[1]
	var covered: Dictionary = _hands(source)
	var out := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	for y: int in range(HEM, CELL.y):
		for x: int in CELL.x:
			var at := Vector2i(x, y)
			if not covered.has(at):
				out.set_pixelv(at, source.get_pixelv(at))
				continue
			# Fill behind the removed hand from another frame's trousers.
			for other: int in [2, 1, 3]:
				var from: Image = frames[(step + other) % 4]
				if _is_pants(from.get_pixelv(at)) and not _hands(from).has(at):
					out.set_pixelv(at, from.get_pixelv(at))
					break
	# Keep the drawn bob: passing frames stand one pixel taller.
	var bob: int = source.get_used_rect().position.y - torso.get_used_rect().position.y
	var hands: Dictionary = _hands(torso)
	for y: int in CELL.y:
		for x: int in CELL.x:
			var at := Vector2i(x, y)
			var color: Color = torso.get_pixelv(at)
			if color.a == 0.0 or (y >= HEM and not hands.has(at)):
				continue
			var swing: int = 0
			if y >= 36 and (hands.has(at) or _is_hand(color)):
				swing = SWING[step].x if x < CELL.x / 2 else SWING[step].y
			out.set_pixel(x, y + bob + swing, color)
			# A hand moving down leaves its wrist row behind.
			if swing > 0 and not _is_hand(torso.get_pixel(x, y - 1)):
				out.set_pixel(x, y + bob, color)
	return out
