class_name GrayboxGround
extends Node2D
## Draws a graybox neighborhood: asphalt, flat grey blocks, water, and street
## names painted along the streets. Deliberately unfinished looking, so no one
## mistakes it for the neighborhood.

const ASPHALT := Color(0.22, 0.22, 0.24)
const BLOCK := Color(0.52, 0.52, 0.52)
const EDGE := Color(0.66, 0.66, 0.66)
const HATCH := Color(0.47, 0.47, 0.47)
const WATER := Color(0.24, 0.34, 0.46)
const PAINT := Color(0.86, 0.86, 0.80)
## Pixels between repeats of a street's name.
const REPEAT: float = 640.0
const HATCH_EVERY: float = 96.0

@export var size: Vector2 = Vector2.ZERO
@export var blocks: Array[Rect2] = []
@export var water: Array[Rect2] = []
## Each {text, at: Vector2}: names of places the bounds are drawn from.
@export var notes: Array[Dictionary] = []
## Each {name, from: Vector2, to: Vector2}: a street's centre line.
@export var labels: Array[Dictionary] = []


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ASPHALT)
	for rect: Rect2 in blocks:
		draw_rect(rect, BLOCK)
		var x: float = HATCH_EVERY
		while x < rect.size.x:
			draw_line(rect.position + Vector2(x, 0), rect.position + Vector2(x, rect.size.y), HATCH, 2.0)
			x += HATCH_EVERY
		draw_rect(rect, EDGE, false, 4.0)
	for rect: Rect2 in water:
		draw_rect(rect, WATER)
	var font: Font = ThemeDB.fallback_font
	for street: Dictionary in labels:
		_paint_name(font, street["name"], street["from"], street["to"])
	for note: Dictionary in notes:
		var text: String = note["text"]
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(font, (note["at"] as Vector2) - Vector2(wide / 2.0, 0.0), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _paint_name(font: Font, text: String, from: Vector2, to: Vector2) -> void:
	var along: Vector2 = to - from
	var turn: float = -PI / 2.0 if absf(along.y) > absf(along.x) else 0.0
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var at: float = REPEAT / 2.0
	while at < along.length():
		draw_set_transform(from + along.normalized() * at, turn)
		draw_string(font, Vector2(-wide / 2.0, 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PAINT)
		at += REPEAT
	draw_set_transform(Vector2.ZERO)
