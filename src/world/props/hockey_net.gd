class_name HockeyNet
extends Node2D
## PLACEHOLDER drawing of the 1990 street hockey net, seen from the shooter's
## side: red pipe posts and crossbar over white mesh. Replaces the flat bar
## until James's art has a goal.

const POST: Color = Color(0.82, 0.16, 0.14)
const MESH: Color = Color(0.92, 0.92, 0.95, 0.65)

## Half the mouth's width, matching the posts Sergio and Alex grab.
var half_width: float = 22.0


func _draw() -> void:
	var height: float = 26.0
	var x: float = -half_width
	while x <= half_width + 0.1:
		draw_line(Vector2(x, -height), Vector2(x * 0.8, 0.0), MESH, 1.0)
		x += half_width / 4.0
	var y: float = -height + 6.0
	while y < 0.0:
		draw_line(Vector2(-half_width, y), Vector2(half_width, y), MESH, 1.0)
		y += 6.0
	draw_line(Vector2(-half_width, 0.0), Vector2(-half_width, -height), POST, 3.0)
	draw_line(Vector2(half_width, 0.0), Vector2(half_width, -height), POST, 3.0)
	draw_line(Vector2(-half_width, -height), Vector2(half_width, -height), POST, 3.0)
