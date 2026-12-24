class_name QueensFront
extends Node2D
## A placeholder shopfront for a place the docs name that has no art yet: a
## plain wall, windows, a door and its sign. The origin is the middle of its
## foot; the block behind it does the colliding.

@export var sign_text: String = ""
@export var width: float = 224.0
@export var wall: Color = Color(0.5, 0.35, 0.3)

const HEIGHT: float = 160.0


func _draw() -> void:
	var face := Rect2(-width / 2.0, -HEIGHT, width, HEIGHT)
	draw_rect(face, wall)
	draw_rect(Rect2(face.position, Vector2(width, 12)), wall.darkened(0.4))
	var glass := Color(0.16, 0.2, 0.28)
	var x: float = face.position.x + 16
	while x + 28 < face.end.x:
		draw_rect(Rect2(x, -HEIGHT + 28, 28, 36), glass)
		if absf(x + 14) > 44:
			draw_rect(Rect2(x, -56, 28, 44), glass)
		x += 44
	draw_rect(Rect2(-18, -56, 36, 56), Color(0.14, 0.1, 0.08))
	draw_rect(Rect2(face.position.x + 4, -86, width - 8, 24), Color(0.12, 0.12, 0.14))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(face.position.x + 4, -69), sign_text, HORIZONTAL_ALIGNMENT_CENTER, width - 8, 12, Color(0.95, 0.9, 0.7))
	draw_rect(face, Color(0, 0, 0, 0.4), false, 2.0)
