extends Node2D
## One ambient passer-by: a sprite with no body and no [Interactable], so
## they can never trap, block or be talked to. People you can talk to are
## [Npc]s; these are not, at the data level. Moved by the director.

const FADE: float = 0.6

enum Kind { WALKER, ENTERING, EMERGING, WAITING, CHATTING, WORKER }

var kind: Kind = Kind.WALKER
## Points still to walk to, in order. A worker's loop keeps its own copy.
var path: PackedVector2Array = PackedVector2Array()
var loop: PackedVector2Array = PackedVector2Array()
var speed: float = 50.0
var pause: float = 0.0
## Fading out; freed when gone.
var leaving: bool = false
## Which fixed spot they hold, for the people who stand (else -1).
var spot: int = -1

var _sprite: AnimatedSprite2D


func setup(frames: SpriteFrames, facing: Vector2, fade_in: bool) -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.set_script(preload("res://src/actors/directional_sprite.gd"))
	_sprite.set(&"map_scaled", false)
	var height := frames.get_frame_texture(frames.get_animation_names()[0], 0).get_height()
	_sprite.scale = Vector2.ONE * (MapScale.CHARACTER if height == 64 else 1.5)
	_sprite.offset = Vector2(0, -height * 0.5)
	add_child(_sprite)
	face(facing, false)
	if fade_in:
		modulate.a = 0.0


func face(direction: Vector2, moving: bool) -> void:
	if direction != Vector2.ZERO:
		_sprite.call(&"show_state", Direction8.to_index(direction), moving)


## One physics tick. Returns false once they are done and can be removed.
func step(delta: float) -> bool:
	if leaving:
		modulate.a -= delta / FADE
		return modulate.a > 0.0
	modulate.a = minf(1.0, modulate.a + delta / FADE)
	if path.is_empty():
		if not loop.is_empty():
			pause -= delta
			if pause <= 0.0:
				path = loop.duplicate()
				pause = 1.5
		return true
	var toward: Vector2 = path[0] - position
	var reach: float = speed * delta
	if toward.length() <= reach:
		position = path[0]
		path.remove_at(0)
		if path.is_empty():
			face(toward, false)
			# A door swallows them.
			if kind == Kind.ENTERING:
				leaving = true
		return true
	position += toward.normalized() * reach
	face(toward, true)
	return true
