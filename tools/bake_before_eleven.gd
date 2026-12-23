extends SceneTree
## Turns James's Before Eleven art pack (assets/environment/prologue/before_eleven,
## README there) into what the prologue scenes load.
##
##   godot --headless --path . -s res://tools/bake_before_eleven.gd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/bake_before_eleven.gd -- --frames
##
## The first run renders each high-resolution source once at its destination
## size (the README's rule), into assets/environment/prologue/derived/:
## street_1990.png (the seven street layers, 1600 x 480) and one PNG per
## object at its suggested display size. After importing them, the second run
## writes a SpriteFrames per cast sheet into assets/characters/prologue/.
## Everything it writes is derived: rerun it rather than editing the outputs.
## --frames resets the boys' walk_s and walk_n: run tools/make_walk_ns.gd
## after it.

const PACK: String = "res://assets/environment/prologue/before_eleven/"
const OUT: String = "res://assets/environment/prologue/derived/"
const CAST_OUT: String = "res://assets/characters/prologue/"
const STREET_SIZE: Vector2i = Vector2i(1600, 480)
## Drawn in this order; later layers cover earlier ones.
const STREET_LAYERS: Array[String] = ["trees", "pavement", "asphalt", "morales", "lou", "bakery", "seller"]
## The facades come from facades.png; the rest from block.png.
const FACADES: Array[String] = ["morales", "lou", "bakery", "seller"]
## The cutouts the prologue draws. The pack's alternate close-up views
## (cart, fridge_cart, stereo_cart) are left for later.
const OBJECTS: Array[String] = [
	"stereo", "car", "chair", "groceries", "bag", "laundry", "plates", "towel", "keys",
	"tape", "crate", "receiver", "shoes",
]
## Where the game draws a cutout at another size than the pack suggests. The
## chairs holding Dad's board were enlarged at James's request (2026-12-23).
const SIZES: Dictionary[String, Vector2i] = {"chair": Vector2i(54, 88)}
const CAST: Array[String] = [
	"sergio_1990", "alex_1990", "dad", "mom", "ettore_1990", "ettore_2002", "lou", "baker", "seller",
]
const CELL: Vector2i = Vector2i(48, 64)
## Sheet rows, top to bottom (README).
const ROWS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
## Columns of each *_actions.png, east-facing (mirror for west). The first
## two alternate.
const POSES: Array[String] = ["push_a", "push_b", "carry", "seated", "reach_high", "hold_wire", "cradle", "reach_back"]


func _initialize() -> void:
	var err: Error = _write_frames() if OS.get_cmdline_user_args().has("--frames") else _bake_images()
	quit(0 if err == OK else 1)


func _bake_images() -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK + "atlas.json"))
	var block: Image = _load(PACK + "street/block.png")
	var facades: Image = _load(PACK + "street/facades.png")
	var street := Image.create_empty(STREET_SIZE.x, STREET_SIZE.y, false, Image.FORMAT_RGBA8)
	for layer: String in STREET_LAYERS:
		var pair: Array = atlas["street"][layer]
		var piece: Image = _cut(facades if FACADES.has(layer) else block, _rect(pair[0]), _rect(pair[1]).size)
		var at: Vector2i = _rect(pair[1]).position
		street.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), at)
	var err: Error = _save(street, OUT + "street_1990.png")
	if err != OK:
		return err
	var objects: Image = _load(PACK + "props/objects.png")
	for object: String in OBJECTS:
		var entry: Array = atlas["objects"][object]
		var size: Vector2i = SIZES.get(object, Vector2i(int(entry[4]), int(entry[5])))
		var piece: Image = _cut(objects, Rect2i(int(entry[0]), int(entry[1]), int(entry[2]), int(entry[3])), size)
		err = _save(piece, OUT + "props/" + object + ".png")
		if err != OK:
			return err
	return OK


## [param from] cut out of [param image] and rendered once at [param size].
## Colour under transparent pixels is filled in first so edges don't pick up
## a dark fringe; alpha is snapped afterwards to keep pixel-art edges hard.
func _cut(image: Image, from: Rect2i, size: Vector2i) -> Image:
	var piece: Image = image.get_region(from)
	piece.fix_alpha_edges()
	if piece.get_size() != size:
		piece.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	for y: int in piece.get_height():
		for x: int in piece.get_width():
			var c: Color = piece.get_pixel(x, y)
			if c.a < 1.0:
				c.a = 1.0 if c.a >= 0.5 else 0.0
				piece.set_pixel(x, y, c)
	return piece


func _write_frames() -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAST_OUT))
	for cast_name: String in CAST:
		var sheet: Texture2D = load(PACK + "cast/" + cast_name + "_sheet.png")
		var actions: Texture2D = load(PACK + "cast/" + cast_name + "_actions.png")
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for row: int in ROWS.size():
			var idle := StringName("idle_" + ROWS[row])
			_add(frames, idle, 5.0, [_frame(sheet, 0, row)])
			var walk := StringName("walk_" + ROWS[row])
			_add(frames, walk, 8.0, [_frame(sheet, 1, row), _frame(sheet, 2, row), _frame(sheet, 3, row), _frame(sheet, 4, row)])
		_add(frames, &"pose_push", 6.0, [_frame(actions, 0, 0), _frame(actions, 1, 0)])
		for column: int in range(2, POSES.size()):
			_add(frames, StringName("pose_" + POSES[column]), 5.0, [_frame(actions, column, 0)])
		# Sitting on the bed, for those tools/make_sit.gd derives it for.
		var sit_path: String = "res://assets/characters/derived/%s_sit.png" % cast_name
		if ResourceLoader.exists(sit_path):
			_add(frames, &"pose_sit", 5.0, [_frame(load(sit_path), 0, 0)])
		var path: String = CAST_OUT + cast_name + "_frames.tres"
		var err: Error = ResourceSaver.save(frames, path)
		print("Saved %s: %s" % [path, error_string(err)])
		if err != OK:
			return err
	return OK


func _add(frames: SpriteFrames, animation: StringName, speed: float, textures: Array[AtlasTexture]) -> void:
	frames.add_animation(animation)
	frames.set_animation_speed(animation, speed)
	frames.set_animation_loop(animation, true)
	for texture: AtlasTexture in textures:
		frames.add_frame(animation, texture)


func _frame(sheet: Texture2D, column: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(Vector2(column * CELL.x, row * CELL.y), CELL)
	return atlas


func _rect(values: Array) -> Rect2i:
	return Rect2i(int(values[0]), int(values[1]), int(values[2]), int(values[3]))


func _load(path: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _save(image: Image, path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err: Error = image.save_png(ProjectSettings.globalize_path(path))
	print("Saved %s: %s" % [path, error_string(err)])
	return err
