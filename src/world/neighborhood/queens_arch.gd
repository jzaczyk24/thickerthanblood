class_name QueensArch
extends Node2D
## A placeholder arch over the mouth of a pedestrian street. Its feet stand
## clear of the walking lane and nothing collides.

@export var width: float = 192.0


func _draw() -> void:
	var stone := Color(0.72, 0.62, 0.48)
	for x: float in [-width / 2.0, width / 2.0 - 12.0]:
		draw_rect(Rect2(x, -112, 12, 112), stone)
	draw_rect(Rect2(-width / 2.0, -136, width, 28), stone)
	draw_rect(Rect2(-width / 2.0, -136, width, 28), stone.darkened(0.35), false, 2.0)
