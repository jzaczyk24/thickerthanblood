@tool
class_name LotSign
extends Node2D
## A shop's sign on two posts at the front of its parking lot, for a shop whose
## door faces away from the camera. The origin is the foot of the posts.

const POST := Color("5b5f6b")
const POST_LIGHT := Color("8b909c")
const EDGE := Color("1c1a26")
const POST_WIDTH: float = 6.0

@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## From the ground to the bottom of the board.
@export var height: float = 56.0


func _draw() -> void:
	if texture == null:
		return
	var board := Rect2(Vector2(-texture.get_width() / 2.0, -height - texture.get_height()), texture.get_size())
	for side: float in [-1.0, 1.0]:
		var x: float = side * (board.size.x / 2.0 - 16.0) - POST_WIDTH / 2.0
		draw_rect(Rect2(x - 1.0, board.end.y, POST_WIDTH + 2.0, height + 1.0), EDGE)
		draw_rect(Rect2(x, board.end.y, POST_WIDTH, height), POST)
		draw_rect(Rect2(x + 1.0, board.end.y, 2.0, height), POST_LIGHT)
	draw_rect(board.grow(2.0), EDGE)
	draw_texture(texture, board.position)
