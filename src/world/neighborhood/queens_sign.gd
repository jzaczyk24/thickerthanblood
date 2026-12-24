class_name QueensSign
extends Node2D
## A street corner sign: a pole with the two street names.

@export var across: String = ""
@export var down: String = ""


func _draw() -> void:
	draw_rect(Rect2(-2, -56, 4, 56), Color(0.45, 0.47, 0.5))
	var font: Font = ThemeDB.fallback_font
	var y: float = -70.0
	for text: String in [across, down]:
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0
		draw_rect(Rect2(-wide / 2.0, y, wide, 13), Color(0.08, 0.38, 0.22))
		draw_string(font, Vector2(-wide / 2.0 + 4.0, y + 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
		y += 14.0
