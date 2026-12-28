class_name SubwayStair
extends Node2D
## An entrance to the underground 7 at Main Street: a stairwell with its
## railing and green globe. A reserved travel node: the train isn't open yet.
## No elevated structure belongs here (docs/levels/QUEENS_PLACEMENT.md).

const RAIL := Color("2c4a38")
const GLOBE := Color("3fbf6a")


func _draw() -> void:
	# The well, its steps going down and away.
	draw_rect(Rect2(-36, -30, 72, 30), Color("17161c"))
	for i: int in 5:
		draw_rect(Rect2(-32, -28 + i * 6, 64, 3), Color("55535c").darkened(i * 0.12))
	draw_rect(Rect2(-38, -34, 4, 36), RAIL)
	draw_rect(Rect2(34, -34, 4, 36), RAIL)
	draw_rect(Rect2(-38, -34, 76, 4), RAIL)
	draw_rect(Rect2(-41, -58, 4, 26), RAIL)
	draw_circle(Vector2(-39, -62), 7.0, GLOBE)
	draw_string(ThemeDB.fallback_font, Vector2(-20, -37), "7  SUBWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
