extends SceneTree
## Bakes James's three Volkov battle sheets (art/enemy-palettes,
## assets/combat/enemies/source/volkov_0{1,2,3}_*.png: 4 x 2 poses in
## 384 x 512 cells, transparent, facing east) into the battle scale the
## party uses: 192 x 128 sheets of 48 x 64 cells, one per movement, plus a
## SpriteFrames for each. The combat scene swaps them as the movements change.
##
##   godot --headless --path . -s res://tools/bake_volkov_battle.gd
##   godot --headless --path . --import
##
## Each cell is box-averaged 8 x 8 (premultiplied, so the dark transparent
## surround doesn't bleed into the outline), then alpha is cut at a fixed
## threshold so the result is hard-edged like the party sheets. Everything
## it writes is derived: rerun it rather than editing the outputs.

const SOURCE: String = "res://assets/combat/enemies/source/"
const OUT: String = "res://assets/combat/enemies/volkov/"
const SOURCE_CELL: Vector2i = Vector2i(384, 512)
const CELL: Vector2i = Vector2i(48, 64)
const ALPHA_CUT: float = 110.0 / 255.0

## Movement -> source sheet and the names of its eight cells (row by row).
## Top rows share idle, guard, strike, hit; the bottom rows are each
## movement's own moments (README in assets/combat/enemies/volkov/).
const SHEETS: Array[Dictionary] = [
	{"id": "volkov_i", "source": "volkov_01_just_business.png",
		"cells": ["idle", "guard", "strike", "hit", "tie", "beckon", "sleeves", "blood"]},
	{"id": "volkov_ii", "source": "volkov_02_collateral_damage.png",
		"cells": ["idle", "guard", "strike", "hit", "crouch", "lunge", "winded", "point"]},
	{"id": "volkov_iii", "source": "volkov_03_his_fathers_son.png",
		"cells": ["idle", "guard", "strike", "hit", "shout", "lunge", "winded", "down"]},
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var failed: bool = false
	for sheet: Dictionary in SHEETS:
		if not _bake(sheet):
			failed = true
	quit(1 if failed else 0)


func _bake(sheet: Dictionary) -> bool:
	var path: String = ProjectSettings.globalize_path(SOURCE + String(sheet["source"]))
	var source: Image = Image.load_from_file(path)
	if source == null or source.get_size() != SOURCE_CELL * Vector2i(4, 2):
		push_error("bake_volkov_battle: %s missing or not 1536 x 1024" % path)
		return false
	source.convert(Image.FORMAT_RGBA8)
	var out: Image = Image.create_empty(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGBA8)
	var factor: int = SOURCE_CELL.x / CELL.x
	for cell: int in 8:
		var origin := Vector2i(cell % 4, cell / 4) * SOURCE_CELL
		var target := Vector2i(cell % 4, cell / 4) * CELL
		for y: int in CELL.y:
			for x: int in CELL.x:
				var sum := Color(0, 0, 0, 0)
				for sy: int in factor:
					for sx: int in factor:
						var c: Color = source.get_pixel(origin.x + x * factor + sx, origin.y + y * factor + sy)
						sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
				var n: float = factor * factor
				var a: float = sum.a / n
				var pixel := Color(0, 0, 0, 0)
				if a >= ALPHA_CUT:
					pixel = Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, 1.0)
				out.set_pixel(target.x + x, target.y + y, pixel)
	var png: String = OUT + String(sheet["id"]) + "_battle.png"
	if out.save_png(ProjectSettings.globalize_path(png)) != OK:
		push_error("bake_volkov_battle: couldn't write %s" % png)
		return false
	return _write_frames(String(sheet["id"]), png, sheet["cells"])


## Writes the SpriteFrames as text (like assets/combat/party/*.tres), so it
## doesn't need the PNG imported first. idle_e is the native facing; idle_s
## and idle_w share it for startup.
func _write_frames(id: String, png: String, cells: Array) -> bool:
	var lines: PackedStringArray = []
	lines.append('[gd_resource type="SpriteFrames" load_steps=%d format=3]' % (cells.size() + 2))
	lines.append("")
	lines.append('[ext_resource type="Texture2D" path="%s" id="1_frames"]' % png)
	lines.append("")
	for i: int in cells.size():
		lines.append('[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]' % i)
		lines.append('atlas = ExtResource("1_frames")')
		lines.append("region = Rect2(%d, %d, %d, %d)" % [(i % 4) * CELL.x, (i / 4) * CELL.y, CELL.x, CELL.y])
		lines.append("")
	var animations: PackedStringArray = []
	for i: int in cells.size():
		var names: Array = ["idle_e", "idle_s", "idle_w"] if cells[i] == "idle" else ["pose_" + String(cells[i])]
		for anim: Variant in names:
			animations.append('{"frames": [{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}], "loop": true, "name": &"%s", "speed": 5.0}' % [i, anim])
	lines.append("[resource]")
	lines.append("animations = [" + ",\n".join(animations) + "]")
	var file := FileAccess.open(OUT + id + "_battle.tres", FileAccess.WRITE)
	if file == null:
		push_error("bake_volkov_battle: couldn't write frames for %s" % id)
		return false
	file.store_string("\n".join(lines) + "\n")
	file.close()
	return true
