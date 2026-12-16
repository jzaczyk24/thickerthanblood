class_name GameCamera
extends Camera2D
## Follows a target node. Lives in the level, not inside the player, so a
## future cutscene can point it at anything.
##
## The camera moves on the physics tick, in step with the player, and the
## engine's 2D physics interpolation (on project-wide) smooths both between
## ticks. Following from _process instead would make the player jitter
## against the camera on displays faster than 60 Hz.
## Use Camera2D's own limit_* properties on the instance to clamp to a level.

@export var target: Node2D:
	set(value):
		target = value
		snap_to_target()


func _ready() -> void:
	snap_to_target()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(target):
		global_position = target.global_position


## Jumps to the target without smoothing, for level loads and teleports.
func snap_to_target() -> void:
	if not is_inside_tree() or not is_instance_valid(target):
		return
	global_position = target.global_position
	reset_smoothing()
