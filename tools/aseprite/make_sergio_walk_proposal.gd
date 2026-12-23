extends SceneTree
## Proposal for Sergio's walk (docs/production/aseprite.md), for James to judge
## before anything in the game changes. Writes a sheet to import into
## Aseprite; no approved art is written.
##
##   godot --headless --path . -s res://tools/aseprite/make_sergio_walk_proposal.gd
##
## Diagonals (se, sw, nw, ne): the second walk frame's head and torso are used
## in all four frames, so the arms stop flaring and the head stops drifting.
## Legs stay as drawn, hands swing one pixel. North and south are the approved
## derived frames; east, west and every idle are James's, unchanged.

const SHEET: String = "res://assets/characters/sergio/sergio_sheet.png"
const WALK_NS: String = "res://assets/characters/derived/sergio_walk_ns.png"
const OUT: String = "res://source/art/sprites/characters/sergio/sergio_overworld_proposed.input.png"
const CELL: Vector2i = Vector2i(48, 64)
const DIAGONAL_ROWS: Array[int] = [1, 3, 5, 7]
## Below this row the source frame's legs show; hands reach further down.
const HEM: int = 42
## Per walk frame: left hand, right hand.
const SWING: Array[Vector2i] = [Vector2i(1, -1), Vector2i(0, 0), Vector2i(-1, 1), Vector2i(0, 0)]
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
			out.blit_rect(_step(frames, step), Rect2i(Vector2i.ZERO, CELL), Vector2i(step + 1, row) * CELL)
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
