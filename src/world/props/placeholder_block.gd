@tool
class_name PlaceholderBlock
extends StaticBody2D
## Solid coloured rectangle standing in for a building, car or street prop
## until real art exists. The origin is the bottom-centre of the block, so it
## y-sorts correctly against actors whose origin is at their feet.

## Visual size in pixels.
@export var size: Vector2 = Vector2(32.0, 32.0):
	set(value):
		size = value.max(Vector2.ONE)
		_apply()

## Height of the solid footprint measured up from the bottom edge.
## 0 makes the whole block solid. A smaller value lets actors walk "behind"
## the upper part of tall objects, as in a 3/4 top-down view.
@export var footprint_height: float = 0.0:
	set(value):
		footprint_height = maxf(value, 0.0)
		_apply()

@export var color: Color = Color(0.5, 0.5, 0.55):
	set(value):
		color = value
		_apply()

## Furniture to draw in place of the flat rectangle (see [FurnitureArt]).
## Empty keeps the rectangle.
@export var style: StringName = &"":
	set(value):
		style = value
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	var visual: ColorRect = $Visual
	visual.position = Vector2(-size.x / 2.0, -size.y)
	visual.size = size
	visual.color = color
	visual.visible = _shows_rectangle()
	queue_redraw()

	var solid_height: float = size.y if footprint_height <= 0.0 else minf(footprint_height, size.y)
	var collision: CollisionShape2D = $Collision
	var shape := RectangleShape2D.new()
	shape.size = Vector2(size.x, solid_height)
	collision.shape = shape
	collision.position = Vector2(0.0, -solid_height / 2.0)


## Whether the flat rectangle stands in for anything. Real art replaces it,
## through resizes too ([method _apply] runs on every one).
func _shows_rectangle() -> bool:
	return style.is_empty()


func _draw() -> void:
	if not style.is_empty():
		FurnitureArt.draw(self, style, Rect2(-size.x / 2.0, -size.y, size.x, size.y), color)


## Where an [InteractPrompt] for this block sits: just above its top edge.
func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -size.y)
