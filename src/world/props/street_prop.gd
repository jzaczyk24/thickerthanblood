@tool
class_name StreetProp
extends Node2D
## One piece of street art (a building front, lamp, hydrant) placed by the
## point where it meets the ground. The node's origin is that point, so it
## y-sorts against actors, whose origins are at their feet.

@export var texture: Texture2D:
	set(value):
		texture = value
		_apply()

## Pixel in [member texture] that sits on the ground (a pole's base, a
## building's front wall line).
@export var base: Vector2i = Vector2i.ZERO:
	set(value):
		base = value
		_apply()

## Radius of a small solid footprint at the base, for poles and hydrants.
## 0 means no collision.
@export var footprint_radius: float = 0.0:
	set(value):
		footprint_radius = maxf(value, 0.0)
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	var sprite: Sprite2D = $Sprite
	sprite.texture = texture
	sprite.centered = false
	sprite.position = -Vector2(base)
	var shape: CollisionShape2D = $Body/Shape
	shape.disabled = footprint_radius <= 0.0
	var circle := CircleShape2D.new()
	circle.radius = maxf(footprint_radius, 1.0)
	shape.shape = circle
