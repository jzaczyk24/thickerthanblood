class_name ExitCue
extends Node2D
## A way out drawn onto a painted room that has none: a threshold, a doormat,
## and a small arrow that bobs over it (Whitestone playtest 04). Its origin is
## the middle of the floor's bottom edge. While present it also offers a
## "Go outside" prompt nearby; walking onto the mat still works on its own,
## through whatever zone the level puts over [method mat_rect].

signal used(by: Node2D)

const VERB: String = "Go outside"
const MAT: Vector2 = Vector2(96, 18)
const SILL: float = 6.0
## How far above the mat the prompt is offered.
const REACH: Vector2 = Vector2(112, 56)

var _interactable: Interactable
var _time: float = 0.0


func _ready() -> void:
	z_index = -1
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	_interactable.prompt_verb = VERB
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = REACH
	shape.shape = box
	shape.position = Vector2(0.0, -REACH.y / 2.0)
	_interactable.add_child(shape)
	add_child(_interactable)
	_interactable.interacted.connect(func(by: Node2D) -> void: used.emit(by))
	set_present(false)


## The threshold and mat together, in the parent's coordinates.
func mat_rect() -> Rect2:
	return Rect2(position + Vector2(-MAT.x / 2.0, -MAT.y - SILL), Vector2(MAT.x, MAT.y + SILL))


func set_present(value: bool) -> void:
	visible = value
	set_process(value)
	_interactable.enabled = value
	_interactable.collision_layer = Interactable.LAYER_BIT if value else 0


func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -MAT.y - SILL - 18.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half: float = MAT.x / 2.0
	# The door's sill, along the bottom edge of the room.
	draw_rect(Rect2(-half - 8.0, -SILL, MAT.x + 16.0, SILL), Color("#2a1a10"))
	draw_rect(Rect2(-half - 6.0, -SILL + 1.0, MAT.x + 12.0, 2.0), Color("#a8743c"))
	# The mat: a dark border, coir, and two ribs.
	var mat := Rect2(-half, -SILL - MAT.y, MAT.x, MAT.y)
	draw_rect(mat, Color("#3b2414"))
	draw_rect(mat.grow(-2.0), Color("#8a6238"))
	for row: float in [5.0, 11.0]:
		draw_rect(Rect2(mat.position + Vector2(6.0, row), Vector2(MAT.x - 12.0, 2.0)), Color("#6e4a2a"))
	# The arrow: down and out.
	var bob: float = roundf(sin(_time * 4.0) * 2.0)
	var tip := Vector2(0.0, mat.position.y - 4.0 + bob)
	var arrow := PackedVector2Array([tip, tip + Vector2(-9, -9), tip + Vector2(9, -9)])
	draw_colored_polygon(arrow, Color("#ffebcc"))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), Color("#181325"), 1.0)
