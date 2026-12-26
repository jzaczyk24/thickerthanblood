class_name MirrorReflection
extends Control
## Sergio in a wall mirror: the same frame of his walk, seen from the other
## side, with whatever he's carrying, clipped to the glass (this Control's
## rect). Only a picture: no collision, nothing to interact with.

## The painted room is seen in perspective, and so is the room in the glass:
## the floor there is a short strip, so his reflected feet climb only a
## fraction of what he walks, and he shrinks a little as he goes.
## Room y of the nearest he can stand to the mirror.
var near_feet_y: float = 0.0
## Room y of his reflected feet from there: low on the floor in the glass.
var near_image_y: float = 0.0
## His size in the glass from there, so all of him fits a short mirror.
var near_scale: float = 1.0
## Pixels the reflected feet climb per pixel walked away.
var depth: float = DEPTH
const DEPTH: float = 0.32
## How much smaller the reflection gets per pixel walked away, and the limit.
const SHRINK: float = 0.0018
const SMALLEST: float = 0.8

var _player: Player
var _sprite: AnimatedSprite2D
var _body := Sprite2D.new()
var _item := Sprite2D.new()


func _init(player: Player = null, glass: Rect2 = Rect2(), near_feet: float = 0.0,
		near_image: float = 0.0, scale_near: float = 1.0, climb: float = DEPTH) -> void:
	_player = player
	position = glass.position
	size = glass.size
	near_feet_y = near_feet
	near_image_y = near_image
	near_scale = scale_near
	depth = climb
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


## Where in the room the glass shows feet standing at [param feet].
func image_of(feet: Vector2) -> Vector2:
	return Vector2(feet.x, near_image_y - (feet.y - near_feet_y) * depth)


## The size he is in the glass, standing at [param feet], relative to the room.
func shrink_at(feet: Vector2) -> float:
	return near_scale * clampf(1.0 - (feet.y - near_feet_y) * SHRINK, SMALLEST, 1.0)


func update() -> void:
	var feet: Vector2 = _player.global_position
	var at: Vector2 = image_of(feet) - global_position
	var shrink: float = shrink_at(feet)
	var animation: String = _sprite.animation
	var direction: int = _player.get_facing_index()
	var shown: StringName = DirectionalSprite.animation_name(reflect(direction), animation.begins_with("walk_"))
	if _sprite.sprite_frames.has_animation(shown):
		_body.texture = _sprite.sprite_frames.get_frame_texture(shown, _sprite.frame % _sprite.sprite_frames.get_frame_count(shown))
	_body.centered = _sprite.centered
	_body.offset = _sprite.offset
	_body.position = at + _sprite.position * shrink
	_body.scale = _sprite.scale * shrink
	# Head on, his left is still on the left of the glass.
	_body.flip_h = reflect(direction) in [Direction8.NORTH, Direction8.SOUTH]
	var carried: CarriedItem = _player.get_node_or_null(^"Carried") as CarriedItem
	var art: Sprite2D = null if carried == null else carried.get_node(^"Art") as Sprite2D
	_item.visible = art != null and art.texture != null
	if not _item.visible:
		return
	_item.texture = art.texture
	_item.scale = art.scale * carried.scale * shrink
	_item.position = at + (carried.position + art.position * carried.scale) * shrink
	# Facing the camera, his body hides it from the mirror.
	var behind: bool = direction in [Direction8.SOUTH_EAST, Direction8.SOUTH, Direction8.SOUTH_WEST]
	move_child(_item, 0 if behind else 1)
