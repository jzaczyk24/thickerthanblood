extends RefCounted
## Shared rules of the sprite pipeline (ADR 0034, docs/production/aseprite.md):
## reading specs, validating exports and building SpriteFrames. Needs no
## Aseprite, so it runs in CI.

const SOURCE_DIR: String = "res://source/art"
const EXPORT_DIR: String = "res://assets/sprites/"
const DIRECTIONS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]


## Every *.sprite.json under [param dir], sorted.
static func find_specs(dir: String = SOURCE_DIR) -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".sprite.json"):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(find_specs(dir.path_join(sub)))
	found.sort()
	return found


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func source_path(spec_path: String, spec: Dictionary) -> String:
	return spec_path.get_base_dir().path_join(String(spec.get("source", "")))


## Export path without extension.
static func export_base(spec: Dictionary) -> String:
	return EXPORT_DIR + String(spec.get("export", ""))


## The animations a spec must have, mapped to the frame count each needs
## (0 = any).
static func required_tags(spec: Dictionary) -> Dictionary:
	var tags: Dictionary = {}
	if spec.get("kind", "") == "character8":
		for dir: String in DIRECTIONS:
			tags["idle_" + dir] = int(spec.get("idle_frames", 1))
			tags["walk_" + dir] = int(spec.get("walk_frames", 4))
	var extra: Dictionary = spec.get("required_tags", {})
	for tag: String in extra:
		tags[tag] = int(extra[tag])
	return tags


## Problems with an exported sheet and its Aseprite JSON (json-array, with
## --list-tags). Empty when it is good.
static func check_sheet(spec: Dictionary, data: Dictionary, sheet: Image) -> PackedStringArray:
	var problems := PackedStringArray()
	var cell := Vector2i(int(spec["cell"][0]), int(spec["cell"][1]))
	var anchor_y: int = int(spec.get("anchor", [0, cell.y])[1])
	var frames: Array = data.get("frames", [])
	var meta: Dictionary = data.get("meta", {})
	if frames.is_empty():
		return PackedStringArray(["no frames"])
	var rects: Array[Rect2i] = []
	for i: int in frames.size():
		var entry: Dictionary = frames[i]
		var box: Dictionary = entry.get("frame", {})
		var rect := Rect2i(int(box.get("x", 0)), int(box.get("y", 0)), int(box.get("w", 0)), int(box.get("h", 0)))
		rects.append(rect)
		if rect.size != cell:
			problems.append("frame %d is %s, not %s" % [i, rect.size, cell])
		if int(entry.get("duration", 0)) <= 0:
			problems.append("frame %d has no duration" % i)
		if not Rect2i(Vector2i.ZERO, sheet.get_size()).encloses(rect):
			problems.append("frame %d lies outside the sheet" % i)
			continue
		var soft: int = 0
		var bottom: int = -1
		for y: int in rect.size.y:
			for x: int in rect.size.x:
				var alpha: int = sheet.get_pixel(rect.position.x + x, rect.position.y + y).a8
				if alpha > 0:
					bottom = y
				if alpha > 0 and alpha < 255:
					soft += 1
		if soft > 0 and not spec.get("allow_soft_alpha", false):
			problems.append("frame %d has %d half-transparent pixels" % [i, soft])
		if bottom < 0:
			problems.append("frame %d is empty" % i)
		elif spec.get("grounded", spec.get("kind", "") == "character8") and bottom != anchor_y - 1:
			problems.append("frame %d stands on row %d, not %d" % [i, bottom, anchor_y - 1])
	var seen: Dictionary = {}
	var required: Dictionary = required_tags(spec)
	for tag: Dictionary in meta.get("frameTags", []):
		var tag_name: String = tag.get("name", "")
		var from: int = int(tag.get("from", -1))
		var to: int = int(tag.get("to", -1))
		if seen.has(tag_name):
			problems.append("tag %s appears twice" % tag_name)
		seen[tag_name] = true
		if from < 0 or to < from or to >= frames.size():
			problems.append("tag %s points at frames %d-%d of %d" % [tag_name, from, to, frames.size()])
		elif int(required.get(tag_name, 0)) > 0 and to - from + 1 != int(required[tag_name]):
			problems.append("tag %s has %d frames, needs %d" % [tag_name, to - from + 1, required[tag_name]])
	for tag_name: String in required:
		if not seen.has(tag_name):
			problems.append("missing animation %s" % tag_name)
	return problems


## Problems with one spec and everything exported from it.
static func check_spec(spec_path: String) -> PackedStringArray:
	var spec: Dictionary = read_json(spec_path)
	if not (spec.has("source") and spec.has("export") and spec.has("cell")):
		return PackedStringArray(["spec needs source, export and cell"])
	var source: String = source_path(spec_path, spec)
	var base: String = export_base(spec)
	for path: String in [source, base + ".png", base + ".json", base + ".lock.json"]:
		if not FileAccess.file_exists(path):
			return PackedStringArray(["missing %s (run tools/ttb.sh aseprite export)" % path])
	var lock: Dictionary = read_json(base + ".lock.json")
	var problems := PackedStringArray()
	if lock.get("source_sha256", "") != FileAccess.get_sha256(source):
		problems.append("source changed since the last export")
	if lock.get("sheet_sha256", "") != FileAccess.get_sha256(base + ".png"):
		problems.append("sheet was edited after export (edit the .aseprite instead)")
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(base + ".png"))
	problems.append_array(check_sheet(spec, read_json(base + ".json"), sheet))
	return problems


## SpriteFrames with one animation per tag. Frame durations are kept: speed
## comes from a tag's first frame and the others are relative to it.
static func build_frames(data: Dictionary, sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var cells: Array = data["frames"]
	for tag: Dictionary in data["meta"]["frameTags"]:
		var animation := StringName(String(tag["name"]))
		var from: int = int(tag["from"])
		var base_ms: float = float(cells[from]["duration"])
		frames.add_animation(animation)
		frames.set_animation_speed(animation, 1000.0 / base_ms)
		frames.set_animation_loop(animation, tag.get("repeat", "") != "1")
		for i: int in range(from, int(tag["to"]) + 1):
			var box: Dictionary = cells[i]["frame"]
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(box["x"], box["y"], box["w"], box["h"])
			frames.add_frame(animation, atlas, float(cells[i]["duration"]) / base_ms)
	return frames


## A copy of [param sheet] with exact colors swapped ("#rrggbb" to "#rrggbb"),
## for enemy and outfit palettes.
static func recolor(sheet: Image, swaps: Dictionary) -> Image:
	var table: Dictionary = {}
	for from: String in swaps:
		table[Color.html(from).to_rgba32()] = Color.html(String(swaps[from]))
	var out := sheet.duplicate() as Image
	out.convert(Image.FORMAT_RGBA8)
	for y: int in out.get_height():
		for x: int in out.get_width():
			var key: int = out.get_pixel(x, y).to_rgba32()
			if table.has(key):
				out.set_pixel(x, y, table[key])
	return out
