class_name DirectionalSprite
extends AnimatedSprite2D
## Plays idle_<dir> / walk_<dir> animations for one of eight directions.
##
## Expects a SpriteFrames with sixteen animations named idle_e, walk_e,
## idle_se, walk_se ... (lower-case Direction8 names). Reusable by any actor:
## call [method show_state] whenever facing or movement changes.

var _direction: int = Direction8.SOUTH
var _moving: bool = false


func _ready() -> void:
	_apply()


## Sets the facing (a Direction8 index) and whether the actor is walking.
## Switching direction mid-walk keeps the cycle's frame so steps don't restart.
func show_state(direction: int, moving: bool) -> void:
	if direction == _direction and moving == _moving and is_playing():
		return
	_direction = direction
	_moving = moving
	_apply()


static func animation_name(direction: int, moving: bool) -> StringName:
	return StringName(("walk_" if moving else "idle_") + Direction8.name_of(direction).to_lower())


func _apply() -> void:
	var next: StringName = animation_name(_direction, _moving)
	if sprite_frames == null or not sprite_frames.has_animation(next):
		push_warning("%s: missing animation %s" % [name, next])
		return
	var was_walking: bool = String(animation).begins_with("walk_")
	var keep_frame: int = frame if (was_walking and _moving) else 0
	var keep_progress: float = frame_progress if (was_walking and _moving) else 0.0
	play(next)
	set_frame_and_progress(keep_frame, keep_progress)
