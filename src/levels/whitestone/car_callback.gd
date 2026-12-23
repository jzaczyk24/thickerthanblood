class_name CarCallback
extends Node2D
## Car! in 2002 (docs/QUEENS_DEEP_CUTS.md, Whitestone): the same camera and
## the same curb as the 1990 street hockey, measured with
## data/prologue/street_hockey_framing.tres from [member anchor]. This time
## the brothers are in the car. The kids pull the goal in, Alex waits for
## the last one to get his stick clear, and "GAME ON!" comes through the
## open window as they pull away. No flashback, achievement or prompt:
## nothing to press, and it plays once (flag [code]seen_car_callback_2002[/code]).

signal finished

const SEEN_FLAG: StringName = &"seen_car_callback_2002"
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")
const GAME_ON: String = "GAME ON!"
const CAR_SPEED: float = 150.0
## Where the car stops to wait, left of the goal (the 1990 car waited out of
## shot; this one is the shot).
const WAIT_OFFSET_X: float = -230.0
## How long Alex sits there before the stick is clear.
const WAIT_SECONDS: float = 1.2

## The curb point the 1990 shot was measured from, on this street.
@export var anchor: Vector2 = Vector2.ZERO
## Seconds scale for tests (0 skips the waits but keeps the order).
var speed_scale: float = 1.0
## What happened, in order (for tests).
var beats: PackedStringArray = []
var playing: bool = false

@onready var _goal: Node2D = $Goal
@onready var _stick_kid: Npc = $StickKid
@onready var _goalie: Npc = $Goalie
@onready var _car: Sprite2D = $Car
@onready var _camera_point: Marker2D = $CameraPoint


func _ready() -> void:
	_camera_point.position = FRAMING.camera_center(anchor) - position
	# The same drawn net as 1990, not the flat bar it was blocked out with.
	var net := HockeyNet.new()
	net.name = "Net"
	net.half_width = FRAMING.post_half_width
	_goal.add_child(net)
	(_goal.get_node(^"Visual") as CanvasItem).visible = false
	_set_scene_visible(false)


func should_play() -> bool:
	return not GameState.is_flag_set(SEEN_FLAG)


func play() -> void:
	if playing:
		return
	playing = true
	GameState.set_flag(SEEN_FLAG)
	beats.clear()
	var level: Level = owner as Level
	var player: Player = level.player if level != null else null
	var follower: Node2D = level.get_node_or_null(^"World/Alex") as Node2D if level != null else null
	if player != null:
		player.lock_controls(&"car_callback")
		player.visible = false
	if follower != null:
		follower.visible = false
	var old_target: Node2D = level.camera.target if level != null else null
	if level != null:
		level.camera.target = _camera_point
		level.camera.snap_to_target()
	beats.append("framed")

	_set_scene_visible(true)
	_goal.global_position = FRAMING.goal_play(anchor)
	_goalie.global_position = anchor + FRAMING.goalie_offset
	_stick_kid.global_position = FRAMING.goal_play(anchor) + Vector2(-110, -18)
	var lane_y: float = anchor.y + FRAMING.car_lane_offset_y
	_car.global_position = Vector2(anchor.x + FRAMING.car_wait_offset_x - 120.0, lane_y)
	await _wait(0.6)

	# The kids see the car and pull the goal to the curb; the stick kid lags.
	beats.append("car_coming")
	PlaceholderSfx.play(self, &"engine", -12.0)
	var stop_x: float = anchor.x + WAIT_OFFSET_X
	await _move(_car, Vector2(stop_x, lane_y), CAR_SPEED, false)
	var curb_goal: Vector2 = FRAMING.goal_curb(anchor)
	_move(_goal, curb_goal, 60.0, false)
	await _walk(_goalie, curb_goal + Vector2(26, -6))
	beats.append("goal_at_curb")
	await _wait(WAIT_SECONDS)
	beats.append("alex_waits")
	await _walk(_stick_kid, anchor + FRAMING.stick_kid_offset)
	beats.append("stick_clear")

	# Pull away. GAME ON! through the open window.
	var leave_x: float = anchor.x + FRAMING.car_leave_offset_x
	var drive: Signal = _move(_car, Vector2(leave_x, lane_y), CAR_SPEED, true)
	await _wait(0.9)
	SpeechBubble.show_over(_stick_kid, GAME_ON, 2.0 * maxf(speed_scale, 0.01))
	beats.append(GAME_ON)
	await drive
	_move(_goal, FRAMING.goal_play(anchor), 60.0, false)
	await _wait(0.8)

	_set_scene_visible(false)
	if level != null:
		level.camera.target = old_target if old_target != null else player
		level.camera.snap_to_target()
	if player != null:
		player.visible = true
		player.unlock_controls(&"car_callback")
	if follower != null:
		follower.visible = true
		if follower.has_method(&"snap_behind_leader"):
			follower.call(&"snap_behind_leader")
	beats.append("done")
	playing = false
	finished.emit()


func _set_scene_visible(on: bool) -> void:
	_goal.visible = on
	_car.visible = on
	_stick_kid.set_present(on)
	_goalie.set_present(on)
	# Staged walks only: nobody bumps into them.
	_stick_kid.collision_layer = 0
	_goalie.collision_layer = 0


## Moves [param node] and returns a signal for when it's there. Instant at
## speed_scale 0.
func _move(node: Node2D, to: Vector2, speed: float, _leaving: bool) -> Signal:
	var tween: Tween = create_tween()
	var seconds: float = node.global_position.distance_to(to) / speed * speed_scale
	tween.tween_property(node, ^"global_position", to, maxf(seconds, 0.001))
	return tween.finished


func _walk(kid: Npc, to: Vector2) -> void:
	if speed_scale <= 0.0:
		kid.global_position = to
		await get_tree().process_frame
		return
	await kid.walk_to(to, 90.0 / speed_scale)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds * speed_scale, 0.001), false).timeout
