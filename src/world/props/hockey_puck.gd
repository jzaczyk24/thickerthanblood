class_name HockeyPuck
extends Node2D
## A street hockey ball for the 1990 game (docs/QUEENS_DEEP_CUTS.md, "Car!"):
## walk into it with a stick and it rolls the way you hit it, slows down,
## and bounces off the edges of the rink. No physics engine; the director
## asks [method touch] each frame and checks [method is_in] for goals.

const RADIUS: float = 4.0
## How far from a skater's feet it gets hit.
const REACH: float = 16.0
const HIT_SPEED: float = 250.0
const FRICTION: float = 260.0

var velocity: Vector2 = Vector2.ZERO
## Where it may roll.
var rink: Rect2 = Rect2(0, 0, 640, 360)


func _draw() -> void:
	draw_circle(Vector2(0, 2), RADIUS + 1.0, Color(0, 0, 0, 0.3))
	draw_circle(Vector2.ZERO, RADIUS, Color(1.0, 0.55, 0.12))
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
