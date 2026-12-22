class_name MirrorReflection
extends Control
## Sergio in a wall mirror: the same frame of his walk, seen from the other
## side, with whatever he's carrying, clipped to the glass (this Control's
## rect). Only a picture: no collision, nothing to interact with.

## Room y the reflection is measured from: feet as far in front of this line
## appear that far above it in the glass.
var plane_y: float = 0.0

var _player: Player
var _sprite: AnimatedSprite2D
var _body := Sprite2D.new()
var _item := Sprite2D.new()


func _init(player: Player = null, glass: Rect2 = Rect2(), plane: float = 0.0) -> void:
	_player = player
	position = glass.position
	size = glass.size
	plane_y = plane
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Behind glass: a shade darker and cooler than the room.
	modulate = Color(0.78, 0.82, 0.88, 0.95)
	# After the player and what he holds have moved this tick.
	process_physics_priority = 10


func _ready() -> void:
	_sprite = _player.get_node(^"%Sprite") as AnimatedSprite2D
	add_child(_item)
	add_child(_body)
	update()


func _physics_process(_delta: float) -> void:
	update()


## The facing seen in the glass: toward and away swap, left and right don't.
static func reflect(direction: int) -> int:
	return posmod(-direction, Direction8.COUNT)


func get_body() -> Sprite2D:
	return _body


func get_item() -> Sprite2D:
	return _item


func update() -> void:
	var feet: Vector2 = _player.global_position
	var at := Vector2(feet.x, 2.0 * plane_y - feet.y) - global_position
	var animation: String = _sprite.animation
	var direction: int = _player.get_facing_index()
	var shown: StringName = DirectionalSprite.animation_name(reflect(direction), animation.begins_with("walk_"))
	if _sprite.sprite_frames.has_animation(shown):
		_body.texture = _sprite.sprite_frames.get_frame_texture(shown, _sprite.frame % _sprite.sprite_frames.get_frame_count(shown))
	_body.centered = _sprite.centered
	_body.offset = _sprite.offset
	_body.position = at + _sprite.position
	_body.scale = _sprite.scale
	# Head on, his left is still on the left of the glass.
	_body.flip_h = reflect(direction) in [Direction8.NORTH, Direction8.SOUTH]
	var carried: CarriedItem = _player.get_node_or_null(^"Carried") as CarriedItem
	var art: Sprite2D = null if carried == null else carried.get_node(^"Art") as Sprite2D
	_item.visible = art != null and art.texture != null
	if not _item.visible:
		return
	_item.texture = art.texture
	_item.scale = art.scale * carried.scale
	_item.position = at + carried.position + art.position * carried.scale
	# Facing the camera, his body hides it from the mirror.
	var behind: bool = direction in [Direction8.SOUTH_EAST, Direction8.SOUTH, Direction8.SOUTH_WEST]
	move_child(_item, 0 if behind else 1)
