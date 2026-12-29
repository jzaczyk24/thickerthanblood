class_name SubwayStair
extends Node2D
## An entrance to the underground 7 at Main Street: a stairwell with its
## railing and green globe. A reserved travel node: the train isn't open yet.
## No elevated structure belongs here (docs/levels/QUEENS_PLACEMENT.md).

const STAIR := preload("res://assets/environment/flushing/subway.png")


func _draw() -> void:
	draw_texture(STAIR, Vector2(-48, -80))
