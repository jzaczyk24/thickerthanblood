extends TestCase
## The sprite pipeline's validator and builder (ADR 0034).

const Pipeline := preload("res://tools/aseprite/sprite_pipeline.gd")
const SPEC: Dictionary = {"kind": "prop", "cell": [8, 8], "anchor": [4, 8], "grounded": true,
		"required_tags": {"walk_s": 2}}


func _sheet(alpha: float = 1.0, feet: int = 7) -> Image:
	var sheet := Image.create_empty(16, 8, false, Image.FORMAT_RGBA8)
	for x: int in [3, 11]:
		sheet.set_pixel(x, feet, Color(1, 0, 0, alpha))
	return sheet


func _data(to: int = 1, width: int = 8, tag: String = "walk_s") -> Dictionary:
	var frames: Array = []
	for i: int in 2:
		frames.append({"frame": {"x": i * 8, "y": 0, "w": width, "h": 8}, "duration": 125 * (i + 1)})
	return {"frames": frames, "meta": {"frameTags": [{"name": tag, "from": 0, "to": to}]}}


func _problems(data: Dictionary, sheet: Image) -> String:
	return "; ".join(Pipeline.check_sheet(SPEC, data, sheet))


func test_a_good_sheet_passes() -> void:
	assert_eq(_problems(_data(), _sheet()), "", "good sheet:")


func test_missing_animation() -> void:
	assert_true("missing animation walk_s" in _problems(_data(1, 8, "idle_s"), _sheet()))


func test_wrong_frame_size() -> void:
	assert_true("not (8, 8)" in _problems(_data(1, 7), _sheet()))


func test_invalid_frame_reference() -> void:
	assert_true("points at frames 0-5" in _problems(_data(5), _sheet()))


func test_wrong_transparency_and_baseline() -> void:
	assert_true("half-transparent" in _problems(_data(), _sheet(0.5)))
	assert_true("stands on row 5" in _problems(_data(), _sheet(1.0, 5)))
	assert_true("is empty" in _problems(_data(), _sheet(0.0)))


func test_character_specs_need_all_sixteen_animations() -> void:
	assert_eq(Pipeline.required_tags({"kind": "character8"}).size(), 16)


func test_frames_keep_tags_and_timing() -> void:
	var frames: SpriteFrames = Pipeline.build_frames(_data(), ImageTexture.create_from_image(_sheet()))
	assert_eq(frames.get_animation_names(), PackedStringArray(["walk_s"]))
	assert_almost_eq(frames.get_animation_speed(&"walk_s"), 8.0)
	assert_almost_eq(frames.get_frame_duration(&"walk_s", 1), 2.0)


func test_recolor_swaps_only_the_listed_color() -> void:
	var sheet: Image = _sheet()
	sheet.set_pixel(0, 0, Color.BLUE)
	var out: Image = Pipeline.recolor(sheet, {"#ff0000": "#00ff00"})
	assert_eq(out.get_pixel(3, 7), Color.GREEN)
	assert_eq(out.get_pixel(0, 0), Color.BLUE)


func test_every_committed_export_is_valid_and_current() -> void:
	var specs: PackedStringArray = Pipeline.find_specs()
	assert_true(specs.size() >= 2, "specs not found")
	for spec_path: String in specs:
		assert_eq("; ".join(Pipeline.check_spec(spec_path)), "", spec_path + ":")


func test_sergio_walks_his_diagonals_from_the_approved_export() -> void:
	var frames: SpriteFrames = load("res://assets/characters/sergio/sergio_frames.tres")
	for dir: String in ["se", "sw", "nw", "ne"]:
		var animation := StringName("walk_" + dir)
		for i: int in frames.get_frame_count(animation):
			var atlas := frames.get_frame_texture(animation, i) as AtlasTexture
			assert_eq(atlas.atlas.resource_path,
					"res://assets/sprites/characters/sergio/sergio_overworld.png", animation)
