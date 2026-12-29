class_name DirectionalSprite
extends AnimatedSprite2D
## Plays idle_<dir> / walk_<dir> animations for one of eight directions.
##
## Expects a SpriteFrames with sixteen animations named idle_e, walk_e,
## idle_se, walk_se ... (lower-case Direction8 names). Reusable by any actor:
## call [method show_state] whenever facing or movement changes.

## Drawn at [constant MapScale.CHARACTER] about the feet. Off for battle
## sprites and art reviews.
var map_scaled: bool = true
var _direction: int = Direction8.SOUTH
var _moving: bool = false
## A held pose (pose_<name> in the frames, drawn facing east) that replaces
## idle and walk until cleared. Empty when none.
var _pose: StringName = &""
var _pose_west: bool = false
var _pose_playing: bool = true
var _pose_kept_walking: bool = false


func _ready() -> void:
	# The offset is local, so the feet stay on the node's origin.
	if map_scaled:
		scale = Vector2.ONE * MapScale.CHARACTER
	_apply()


## Sets the facing (a Direction8 index) and whether the actor is walking.
## Switching direction mid-walk keeps the cycle's frame so steps don't restart.
## A walk clears a held pose unless it was set to be kept while walking.
func show_state(direction: int, moving: bool) -> void:
	if moving and not _pose.is_empty() and not _pose_kept_walking:
		_pose = &""
		_direction = -1
	if direction == _direction and moving == _moving and is_playing():
		return
	_direction = direction
	_moving = moving
	_apply()


## Swaps whose look this is (a change of leader) without restarting the step:
## the same heading and motion, at the same point of the walk cycle, feet where
## they were. [method show_state] alone would see nothing new and leave it.
func set_look(look: SpriteFrames) -> void:
	if look == sprite_frames:
		return
	var walking: bool = _pose.is_empty() and String(animation).begins_with("walk_")
	var phase: float = 0.0
	var playing: bool = is_playing()
	if walking and sprite_frames != null:
		phase = (frame + frame_progress) / maxf(1.0, sprite_frames.get_frame_count(animation))
	sprite_frames = look
	if not _pose.is_empty() and not look.has_animation(_pose):
		_pose = &""
	_apply()
	if walking and String(animation).begins_with("walk_"):
		var at: float = phase * look.get_frame_count(animation)
		set_frame_and_progress(int(at) % look.get_frame_count(animation), at - floorf(at))
	if not playing:
		pause()


## Holds [param pose] (an animation named pose_<pose>) instead of idle and
## walk, mirrored when [param west]. [param playing] false holds its first
## frame. The next walk clears it unless [param kept_walking]. Returns false,
## changing nothing, if the frames have no such pose.
func set_pose(pose: StringName, west: bool = false, playing: bool = true, kept_walking: bool = false) -> bool:
	var next := StringName("pose_" + pose)
	if sprite_frames == null or not sprite_frames.has_animation(next):
		return false
	_pose_kept_walking = kept_walking
	if next == _pose and west == _pose_west and playing == _pose_playing:
		return true
	_pose = next
	_pose_west = west
	_pose_playing = playing
	_apply()
	return true


## Back to idle and walk.
func clear_pose() -> void:
	if _pose.is_empty():
		return
	_pose = &""
	_apply()


func get_pose() -> StringName:
	return StringName(String(_pose).trim_prefix("pose_"))


static func animation_name(direction: int, moving: bool) -> StringName:
	return StringName(("walk_" if moving else "idle_") + Direction8.name_of(direction).to_lower())


func _apply() -> void:
	if not _pose.is_empty() and sprite_frames != null and sprite_frames.has_animation(_pose):
		flip_h = _pose_west
		if animation != _pose:
			play(_pose)
		if _pose_playing:
			play(_pose)
		else:
			pause()
			frame = 0
		return
	flip_h = false
	var next: StringName = _nearest_animation()
	if next.is_empty():
		push_warning("%s: no animation for %s" % [name, animation_name(_direction, _moving)])
		return
	var was_walking: bool = String(animation).begins_with("walk_")
	var keep_frame: int = frame if (was_walking and _moving) else 0
	var keep_progress: float = frame_progress if (was_walking and _moving) else 0.0
	play(next)
	set_frame_and_progress(keep_frame, keep_progress)


## The animation for the current state. Townsfolk are only drawn in the
## directions they use, so a missing one falls back to the closest drawn
## direction, and a missing walk to standing.
func _nearest_animation() -> StringName:
	if sprite_frames == null:
		return &""
	for moving: bool in [_moving, false]:
		for offset: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var candidate: StringName = animation_name(posmod(_direction + offset, 8), moving)
			if sprite_frames.has_animation(candidate):
				return candidate
	return &""
