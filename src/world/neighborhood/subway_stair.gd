class_name SubwayStair
extends Node2D
## An entrance to the underground 7 at Main Street: a stairwell with its
## railing and green globe. A reserved travel node: the train isn't open yet.
## No elevated structure belongs here (docs/levels/QUEENS_PLACEMENT.md).

const STAIR := preload("res://assets/environment/flushing/subway.png")


## The art carries the 7's bullet: other lines get a drawn stand-in until
## their own stair is painted.
@export var unmarked: bool = false


func _draw() -> void:
	if not unmarked:
		draw_texture(STAIR, Vector2(-48, -80))
		return
	draw_rect(Rect2(-36, -44, 72, 44), Color("24222c"))
	for step: int in 4:
		draw_rect(Rect2(-32, -12 - step * 8, 64, 3), Color("6a6870"))
	for x: float in [-40.0, 34.0]:
		draw_rect(Rect2(x, -52, 6, 52), Color("2f5a3c"))
	draw_rect(Rect2(-40, -60, 80, 14), Color("2f5a3c"))
	draw_string(ThemeDB.fallback_font, Vector2(-40, -50), "SUBWAY", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, Color.WHITE)
