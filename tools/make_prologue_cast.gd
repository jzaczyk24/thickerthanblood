extends SceneTree
## Recolours the placeholder character sheet into clearly temporary stand-ins
## for the 1990 prologue cast, until ChatGPT's art arrives.
##
##   godot --headless --path . -s res://tools/make_prologue_cast.gd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/make_prologue_cast.gd -- --frames
##
## The first run writes one PNG per character; after importing them, the
## second run (with --frames) writes a SpriteFrames next to each, with the same
## frame layout and animation names as the placeholder player.
##
## Only Sergio's and Alex's colours come from the brief (teal windbreaker,
## jeans, white sneakers; burgundy crewneck, dark jeans). Everyone else just
## needs to be told apart on screen; nothing here is a costume design.

const SOURCE: String = "res://assets/placeholder/characters/player_sheet.png"
const SOURCE_FRAMES: String = "res://assets/placeholder/characters/player_frames.tres"
const OUT_DIR: String = "res://assets/placeholder/characters/prologue/"

## Colours in the source sheet (tools/make_placeholder_character.gd).
const SHIRT: Color = Color(0.8, 0.25, 0.25)
const PANTS: Color = Color(0.25, 0.3, 0.55)
const SHOE: Color = Color(0.15, 0.15, 0.18)
const HAIR: Color = Color(0.25, 0.17, 0.12)

## name: [shirt, pants, shoes, hair]
const CAST: Dictionary[String, Array] = {
	"sergio_1990": [Color(0.12, 0.6, 0.6), Color(0.33, 0.45, 0.7), Color(0.97, 0.97, 0.97), Color(0.12, 0.1, 0.09)],
	"alex_1990": [Color(0.5, 0.1, 0.18), Color(0.13, 0.16, 0.28), Color(0.2, 0.2, 0.22), Color(0.16, 0.11, 0.08)],
	"dad": [Color(0.6, 0.5, 0.32), Color(0.4, 0.37, 0.3), Color(0.3, 0.2, 0.14), Color(0.2, 0.18, 0.16)],
	"mom": [Color(0.72, 0.55, 0.7), Color(0.28, 0.28, 0.36), Color(0.12, 0.12, 0.14), Color(0.3, 0.2, 0.12)],
	"ettore": [Color(0.26, 0.27, 0.3), Color(0.12, 0.12, 0.14), Color(0.08, 0.08, 0.08), Color(0.35, 0.33, 0.32)],
	"lou": [Color(0.86, 0.85, 0.8), Color(0.38, 0.36, 0.3), Color(0.3, 0.24, 0.18), Color(0.45, 0.4, 0.36)],
	"baker": [Color(0.96, 0.95, 0.9), Color(0.45, 0.45, 0.47), Color(0.2, 0.2, 0.2), Color(0.3, 0.26, 0.2)],
	"seller": [Color(0.24, 0.36, 0.26), Color(0.3, 0.3, 0.33), Color(0.22, 0.16, 0.1), Color(0.18, 0.14, 0.1)],
}


func _initialize() -> void:
	var err: Error = _build_frames() if OS.get_cmdline_user_args().has("--frames") else _draw_sheets()
	quit(0 if err == OK else 1)


func _draw_sheets() -> Error:
	var source: Image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	for cast_name: String in CAST:
		var colours: Array = CAST[cast_name]
		var swaps: Dictionary[Color, Color] = {
			SHIRT: colours[0], SHIRT.darkened(0.3): (colours[0] as Color).darkened(0.3),
			PANTS: colours[1], SHOE: colours[2], HAIR: colours[3],
		}
		var image: Image = source.duplicate()
		for y: int in image.get_height():
			for x: int in image.get_width():
				var c: Color = image.get_pixel(x, y)
				for from: Color in swaps:
					if c.is_equal_approx(from) or _close(c, from):
						image.set_pixel(x, y, swaps[from])
						break
		var path: String = OUT_DIR + cast_name + ".png"
		var err: Error = image.save_png(path)
		print("Saved %s: %s" % [path, error_string(err)])
		if err != OK:
			return err
	return OK


func _close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and a.a > 0.5


func _build_frames() -> Error:
	var base: SpriteFrames = load(SOURCE_FRAMES)
	for cast_name: String in CAST:
		var texture: Texture2D = load(OUT_DIR + cast_name + ".png")
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for animation: StringName in base.get_animation_names():
			frames.add_animation(animation)
			frames.set_animation_loop(animation, base.get_animation_loop(animation))
			frames.set_animation_speed(animation, base.get_animation_speed(animation))
			for i: int in base.get_frame_count(animation):
				var from: AtlasTexture = base.get_frame_texture(animation, i)
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = from.region
				frames.add_frame(animation, atlas)
		var path: String = OUT_DIR + cast_name + "_frames.tres"
		var err: Error = ResourceSaver.save(frames, path)
		print("Saved %s: %s" % [path, error_string(err)])
		if err != OK:
			return err
	return OK
