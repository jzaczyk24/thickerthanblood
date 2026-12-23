class_name AreaMapPage
extends NeighborhoodMapPage
## The page of an [AreaMap]: the area's name, the place, and a plain note that
## there is no map of it yet.

const NOTE: String = "No map of this area yet."
const INSIDE: String = "Interior"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


## Everything written on the page, top to bottom.
func lines() -> PackedStringArray:
	var area_map := map as AreaMap
	var out := PackedStringArray([area_map.area(), area_map.place()])
	if MapAreas.is_interior(area_map.level.scene_file_path):
		out.append(INSIDE)
	out.append(NOTE)
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var words: PackedStringArray = lines()
	_text(Vector2(12, 20), words[0], 14, TITLE)
	draw_rect(AREA, BLOCKS)
	var y: float = AREA.get_center().y - (words.size() - 1) * 10.0
	for i: int in range(1, words.size()):
		var font_size: int = 14 if i == 1 else NORMAL
		var width: float = _font.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_text(Vector2(AREA.get_center().x - width / 2.0, y), words[i], font_size, TEXT)
		y += 20.0
	_text(Vector2(SIDE_X, size.y - 12.0), "%s / %s  Close" % [map.button_name(), map.close_button_name()], NORMAL, TEXT)
