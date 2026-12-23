class_name HockeyPuck
extends Node2D
## A street hockey ball for the 1990 game (docs/QUEENS_DEEP_CUTS.md, "Car!"):
## walk into it with a stick and it rolls the way you hit it, slows down,
## and bounces off the edges of the rink. No physics engine; the director
## asks [method touch] each frame and checks [method is_in] for goals.
##
## Keeping it readable (playtest 03): a one pixel light outline, and when a
## skater, the goalie or a post is drawn over it, a hollow ring on top marks
## where it really is. Neither changes how it rolls or scores.

const RADIUS: float = 4.0
## How far from a skater's feet it gets hit.
const REACH: float = 16.0
const HIT_SPEED: float = 250.0
const FRICTION: float = 260.0
const OUTLINE := Color(1.0, 0.98, 0.9)
const BALL := Color(1.0, 0.55, 0.12)

var velocity: Vector2 = Vector2.ZERO
## Where it may roll.
var rink: Rect2 = Rect2(0, 0, 640, 360)
## Actors whose sprites can cover the ball.
var occluders: Array[Node2D] = []
## The net whose posts and crossbar can cover it.
var net: HockeyNet
## Whether something is drawn over the ball right now.
var covered: bool = false

var _marker: Node2D
## Opaque pixels of each frame seen so far.
var _frame_images: Dictionary[Texture2D, Image] = {}


func _ready() -> void:
	_marker = Node2D.new()
	_marker.name = "Marker"
	_marker.z_index = 1
	_marker.visible = false
	_marker.draw.connect(_draw_marker)
	add_child(_marker)


func _process(_delta: float) -> void:
	refresh()


## Works out whether the ball is covered and shows the marker if it is.
func refresh() -> void:
	covered = _is_covered()
	_marker.visible = covered


func _is_covered() -> bool:
	for actor: Node2D in occluders:
		# Only what stands in front (further south) is drawn over the ball.
		if is_instance_valid(actor) and actor.is_visible_in_tree() \
				and actor.global_position.y > global_position.y and _sprite_covers(actor):
			return true
	return net != null and net.covers(global_position, RADIUS)


func _sprite_covers(actor: Node2D) -> bool:
	var sprite: AnimatedSprite2D = actor.get_node_or_null(^"%Sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.is_visible_in_tree():
		return false
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if not _frame_images.has(texture):
		_frame_images[texture] = texture.get_image()
	var image: Image = _frame_images[texture]
	var to_sprite: Transform2D = sprite.get_global_transform().affine_inverse()
	for offset: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var at: Vector2 = to_sprite * (global_position + offset * (RADIUS - 1.0))
		at -= sprite.offset - (Vector2(image.get_size()) / 2.0 if sprite.centered else Vector2.ZERO)
		if sprite.flip_h:
			at.x = image.get_width() - at.x
		var pixel := Vector2i(at.floor())
		if Rect2i(Vector2i.ZERO, image.get_size()).has_point(pixel) and image.get_pixelv(pixel).a > 0.5:
			return true
	return false


func _draw_marker() -> void:
	_marker.draw_arc(Vector2.ZERO, RADIUS + 1.0, 0.0, TAU, 16, OUTLINE, 1.0)
	_marker.draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 16, BALL, 1.0)
	_marker.draw_arc(Vector2.ZERO, RADIUS + 2.0, 0.0, TAU, 16, Color(0.1, 0.05, 0.05), 1.0)


func _draw() -> void:
	draw_circle(Vector2(0, 2), RADIUS + 1.0, Color(0, 0, 0, 0.3))
	draw_circle(Vector2.ZERO, RADIUS + 1.0, OUTLINE)
	draw_circle(Vector2.ZERO, RADIUS, BALL)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 12, Color(0.4, 0.2, 0.05), 1.0)


## A skater at [param feet] facing [param facing]: hits it if close enough.
## Returns true on a hit.
func touch(feet: Vector2, facing: Vector2) -> bool:
	var away: Vector2 = global_position - feet
	if away.length() > REACH or velocity.length() > HIT_SPEED * 0.6:
		return false
	var direction: Vector2 = (away.normalized() * 0.4 + facing.normalized() * 0.6).normalized()
	velocity = direction * HIT_SPEED
	return true


func drop(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	reset_physics_interpolation()


func is_in(area: Rect2) -> bool:
	return area.has_point(global_position)


func _physics_process(delta: float) -> void:
	if velocity == Vector2.ZERO:
		return
	var speed: float = maxf(velocity.length() - FRICTION * delta, 0.0)
	velocity = velocity.normalized() * speed
	var next: Vector2 = global_position + velocity * delta
	if next.x < rink.position.x or next.x > rink.end.x:
		velocity.x = -velocity.x
		next.x = clampf(next.x, rink.position.x, rink.end.x)
	if next.y < rink.position.y or next.y > rink.end.y:
		velocity.y = -velocity.y
		next.y = clampf(next.y, rink.position.y, rink.end.y)
	global_position = next
