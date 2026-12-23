class_name StageMarker
extends Node2D
## A temporary mark in the world: a bobbing arrow over a door ([constant
## Kind.ARROW]) or the outline of an empty spot on the ground ([constant
## Kind.SPOT]). The director shows it for one step and hides it again.

enum Kind { ARROW, SPOT }

const COLOR: Color = Color(1.0, 0.92, 0.35, 0.95)
const OUTLINE: Color = Color(0.09, 0.11, 0.32, 0.9)

@export var kind: Kind = Kind.ARROW
## The spot's size, centred on this node.
@export var size: Vector2 = Vector2(36.0, 16.0)

var _time: float = 0.0
var _seconds_left: float = 0.0


func _ready() -> void:
	visible = false
	z_index = 20 if kind == Kind.ARROW else -5


## Shows the mark, for [param seconds] or until [method stop] when 0.
func start(seconds: float = 0.0) -> void:
	_seconds_left = seconds
	visible = true


func stop() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _seconds_left > 0.0:
		_seconds_left -= delta
		if _seconds_left <= 0.0:
			visible = false
	queue_redraw()


func _draw() -> void:
	if kind == Kind.ARROW:
		var y: float = roundf(sin(_time * 6.0) * 3.0)
		var tip := PackedVector2Array([Vector2(-8, -10 + y), Vector2(8, -10 + y), Vector2(0, 2 + y)])
		draw_colored_polygon(tip, COLOR)
		draw_polyline(tip + PackedVector2Array([tip[0]]), OUTLINE, 1.0)
	else:
		var rect := Rect2(-size / 2.0, size)
		var glow: Color = COLOR
		glow.a = 0.18 + 0.12 * sin(_time * 4.0)
		draw_rect(rect, glow)
		var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
				Vector2(rect.position.x, rect.end.y)]
		for i: int in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], COLOR, 2.0, 5.0)
