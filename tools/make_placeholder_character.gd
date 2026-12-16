extends SceneTree
## Draws a placeholder 8-direction character sheet and its SpriteFrames.
##
##   godot --headless --path . -s res://tools/make_placeholder_character.gd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/make_placeholder_character.gd -- --frames
##
## The first run draws the PNG; after importing it, the second run (with
## --frames) builds the SpriteFrames resource from it.
##
## Sheet layout: 16 x 24 px frames. One row per direction, in Direction8 order
## (E, SE, S, SW, W, NW, N, NE). Column 0 is the idle pose, columns 1-4 the walk
## cycle. Animations are named idle_<dir> and walk_<dir>, e.g. walk_ne.

## Drawn on a 16 x 24 design grid, saved at SCALE times that (32 x 48 frames).
const FRAME: Vector2i = Vector2i(16, 24)
const SCALE: int = 2
const WALK_FRAMES: int = 4
const WALK_FPS: float = 8.0
const SHEET: String = "res://assets/placeholder/characters/player_sheet.png"
const FRAMES_OUT: String = "res://assets/placeholder/characters/player_frames.tres"

const OUTLINE: Color = Color(0.12, 0.1, 0.12)
const SKIN: Color = Color(0.93, 0.76, 0.6)
const HAIR: Color = Color(0.25, 0.17, 0.12)
const SHIRT: Color = Color(0.8, 0.25, 0.25)
const PANTS: Color = Color(0.25, 0.3, 0.55)
const SHOE: Color = Color(0.15, 0.15, 0.18)
const EYE: Color = Color(0.1, 0.1, 0.15)


func _initialize() -> void:
	var err: Error
	if OS.get_cmdline_user_args().has("--frames"):
		err = _build_frames()
	else:
		err = _draw_sheet()
	quit(0 if err == OK else 1)


func _draw_sheet() -> Error:
	var image: Image = Image.create_empty(FRAME.x * (1 + WALK_FRAMES), FRAME.y * Direction8.COUNT, false, Image.FORMAT_RGBA8)
	for direction: int in Direction8.COUNT:
		for column: int in 1 + WALK_FRAMES:
			# Walk cycle: contact, pass, contact (other leg), pass.
			var stride: int = [0, 1, 0, -1, 0][column]
			var bob: int = 1 if column in [2, 4] else 0
			_draw_figure(image, Vector2i(column * FRAME.x, direction * FRAME.y), direction, stride, bob)
	image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	var err: Error = image.save_png(SHEET)
	print("Saved %s: %s" % [SHEET, error_string(err)])
	return err


## Draws one frame. [param stride] moves the legs apart (+1/-1), [param bob]
## lifts the upper body by a pixel on passing frames.
func _draw_figure(image: Image, origin: Vector2i, direction: int, stride: int, bob: int) -> void:
	var facing: Vector2 = Direction8.VECTORS[direction]
	var side: int = signi(roundi(facing.x * 2.0))   # -1 left, 0 none, 1 right
	var toward_camera: bool = facing.y > 0.1
	var away: bool = facing.y < -0.1
	var top: int = 2 - bob

	# Legs and shoes (feet end on the bottom row, the sprite's origin).
	var left_leg: int = 5 + (stride if side == 0 else 0)
	var right_leg: int = 9 - (stride if side == 0 else 0)
	if side != 0:
		left_leg = 6 + stride * side
		right_leg = 8 - stride * side
	for leg_x: int in [left_leg, right_leg]:
		_rect(image, origin, Rect2i(leg_x, 17, 2, 5), PANTS)
		_rect(image, origin, Rect2i(leg_x, 22, 2, 2), SHOE)

	# Body.
	_rect(image, origin, Rect2i(4, top + 9, 8, 8), SHIRT)
	_rect(image, origin, Rect2i(4, top + 16, 8, 1), SHIRT.darkened(0.3))
	# Arms swing opposite to the legs.
	_rect(image, origin, Rect2i(3, top + 10 - stride, 1, 5), SKIN)
	_rect(image, origin, Rect2i(12, top + 10 + stride, 1, 5), SKIN)

	# Head: hair on top and, when facing away, all over the back.
	_rect(image, origin, Rect2i(4, top, 8, 9), SKIN)
	_rect(image, origin, Rect2i(4, top, 8, 3), HAIR)
	if away:
		_rect(image, origin, Rect2i(4, top, 8, 7), HAIR)
	if side != 0 and not toward_camera:
		# Hair at the back of the head on the side we face away from.
		_rect(image, origin, Rect2i(4 if side > 0 else 10, top, 2, 7), HAIR)

	# Eyes show which way we look.
	if not away:
		if side == 0:
			_rect(image, origin, Rect2i(6, top + 5, 1, 2), EYE)
			_rect(image, origin, Rect2i(9, top + 5, 1, 2), EYE)
		else:
			var eye_x: int = 9 if side > 0 else 6
			_rect(image, origin, Rect2i(eye_x, top + 5, 1, 2), EYE)
			if toward_camera:
				_rect(image, origin, Rect2i(eye_x - 3 * side, top + 5, 1, 2), EYE)
	elif side != 0:
		# Facing away diagonally: a sliver of cheek on the facing side.
		_rect(image, origin, Rect2i(11 if side > 0 else 4, top + 4, 1, 3), SKIN)

	_outline(image, origin)


func _rect(image: Image, origin: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(origin + rect.position, rect.size), color)


## 1 px dark outline around every opaque pixel, inside the frame.
func _outline(image: Image, origin: Vector2i) -> void:
	var edge: Array[Vector2i] = []
	for y: int in FRAME.y:
		for x: int in FRAME.x:
			var p: Vector2i = origin + Vector2i(x, y)
			if image.get_pixelv(p).a > 0.0:
				continue
			for n: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = Vector2i(x, y) + n
				if q.x < 0 or q.y < 0 or q.x >= FRAME.x or q.y >= FRAME.y:
					continue
				var c: Color = image.get_pixelv(origin + q)
				if c.a > 0.0 and c != OUTLINE:
					edge.append(p)
					break
	for p: Vector2i in edge:
		image.set_pixelv(p, OUTLINE)


func _build_frames() -> Error:
	var texture: Texture2D = load(SHEET)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for direction: int in Direction8.COUNT:
		var dir_name: String = Direction8.name_of(direction).to_lower()
		var idle: StringName = StringName("idle_" + dir_name)
		var walk: StringName = StringName("walk_" + dir_name)
		frames.add_animation(idle)
		frames.set_animation_loop(idle, true)
		frames.add_frame(idle, _region(texture, 0, direction))
		frames.add_animation(walk)
		frames.set_animation_loop(walk, true)
		frames.set_animation_speed(walk, WALK_FPS)
		for column: int in range(1, 1 + WALK_FRAMES):
			frames.add_frame(walk, _region(texture, column, direction))
	var err: Error = ResourceSaver.save(frames, FRAMES_OUT)
	print("Saved %s: %s" % [FRAMES_OUT, error_string(err)])
	return err


func _region(texture: Texture2D, column: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	var size: Vector2i = FRAME * SCALE
	atlas.region = Rect2(column * size.x, row * size.y, size.x, size.y)
	return atlas
