class_name Follower
extends Node2D
## A party member walking behind the leader, FFVI-style: retraces the
## leader's steps a fixed distance back, stops when the leader stops, and
## has no collision or interaction. Alex follows Sergio (James, 2026-12-17).

## How far back along the leader's path to walk, in pixels.
@export var follow_distance: float = 40.0 * MapScale.CHARACTER
## A jump bigger than this in one physics tick is a teleport (a door, a
## return from a fight): the follower snaps behind instead of walking.
@export var teleport_distance: float = 80.0

## Who to follow. Wired by the level generator.
@export var leader: Player:
	set(value):
		leader = value
		if is_inside_tree() and leader != null:
			snap_behind_leader()

## Leader positions, newest last, trimmed to just over follow_distance.
var _trail: Array[Vector2] = []
var _last_leader_position: Vector2
var _facing: Vector2 = Vector2.DOWN

@onready var _sprite: DirectionalSprite = %Sprite


func _ready() -> void:
	if leader != null:
		snap_behind_leader()


func _physics_process(_delta: float) -> void:
	if leader == null:
		return
	var at: Vector2 = leader.global_position
	if at.distance_to(_last_leader_position) > teleport_distance:
		snap_behind_leader()
		return
	if at.is_equal_approx(_last_leader_position):
		_sprite.show_state(_facing_index(), false)
		return
	_last_leader_position = at
	_trail.append(at)
	var target: Vector2 = _point_behind(follow_distance)
	var step: Vector2 = target - global_position
	if step.length() > 0.01:
		_facing = step.normalized()
	global_position = target
	_sprite.show_state(_facing_index(), true)


## Puts the follower one follow_distance behind the leader, facing the same
## way, and forgets the old path.
func snap_behind_leader() -> void:
	var at: Vector2 = leader.global_position
	_facing = leader.facing
	global_position = at - _facing * follow_distance
	_trail = [global_position, at]
	_last_leader_position = at
	reset_physics_interpolation()
	if _sprite != null:
		_sprite.show_state(_facing_index(), false)



## Puts the follower at [param at], keeping step with where the leader is now
## (walking from one street map into the next).
func place_at(at: Vector2) -> void:
	_facing = leader.facing
	global_position = at
	_trail = [at, leader.global_position]
	_last_leader_position = leader.global_position
	reset_physics_interpolation()
	if _sprite != null:
		_sprite.show_state(_facing_index(), false)


## Turns to face [param direction] (a vector) while standing, for staging
## while the follower has no leader.
func face(direction: Vector2, walking: bool = false) -> void:
	_facing = direction.normalized()
	_sprite.show_state(_facing_index(), walking)


func get_facing() -> Vector2:
	return _facing


func _facing_index() -> int:
	return Direction8.to_index(_facing)


## The point [param distance] back along the trail from its newest end.
## Drops older points that are no longer needed.
func _point_behind(distance: float) -> Vector2:
	var remaining: float = distance
	var i: int = _trail.size() - 1
	while i > 0:
		var segment: float = _trail[i].distance_to(_trail[i - 1])
		if segment >= remaining:
			var point: Vector2 = _trail[i].move_toward(_trail[i - 1], remaining)
			if i > 1:
				_trail = _trail.slice(i - 1)
			return point
		remaining -= segment
		i -= 1
	return _trail[0]
