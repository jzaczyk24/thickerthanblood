class_name Follower
extends Node2D
## A party member walking behind the leader, FFVI-style: retraces the
## leader's steps a fixed distance back, stops when the leader stops, and
## has no collision or interaction. Alex follows Sergio (James, 2026-12-17).
##
## Stopped with the two of them stacked (one covering the other, walking up or
## down), he steps out beside the leader after a moment, and he is never left
## standing in a wall or a piece of furniture.

## How far back along the leader's path to walk, in pixels.
@export var follow_distance: float = 40.0 * MapScale.CHARACTER
## A jump bigger than this in one physics tick is a teleport (a door, a
## return from a fight): the follower snaps behind instead of walking.
@export var teleport_distance: float = 80.0

## Physics ticks the leader has to stand still before the follower steps aside.
const SETTLE_TICKS: int = 24
## Closer than this on both axes, one sprite hides the other.
const STACKED: Vector2 = Vector2(34.0, 72.0)
## How far to the side he stands, and how fast he gets there.
const BESIDE: float = 44.0
const SETTLE_SPEED: float = 90.0
## The floor he takes up, centred [constant FEET_LIFT] above his origin.
const FEET: Vector2 = Vector2(36.0, 16.0)
const FEET_LIFT: float = 8.0

## Who to follow. Wired by the level generator.
@export var leader: Player:
	set(value):
		if leader != null and leader.placed.is_connected(_on_leader_placed):
			leader.placed.disconnect(_on_leader_placed)
		leader = value
		if leader != null:
			leader.placed.connect(_on_leader_placed)
			if is_inside_tree():
				snap_behind_leader()

## Leader positions, newest last, trimmed to just over follow_distance.
var _trail: Array[Vector2] = []
var _last_leader_position: Vector2
var _facing: Vector2 = Vector2.DOWN
## Ticks since the leader last moved; -1 once there is nothing left to do.
var _still: int = -1
## Where he is stepping aside to, or INF.
var _aside: Vector2 = Vector2.INF
## Set by a snap: the spot is checked once the physics space is up to date.
var _check_spot: bool = false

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
		_stand(_delta)
		return
	_still = 0
	_aside = Vector2.INF
	_check_spot = false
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
	_still = 0
	_aside = Vector2.INF
	_check_spot = true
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
	_still = 0
	_aside = Vector2.INF
	_check_spot = false
	reset_physics_interpolation()
	if _sprite != null:
		_sprite.show_state(_facing_index(), false)


func _on_leader_placed() -> void:
	snap_behind_leader()


## The leader has stopped: fix a bad spot, then step out from behind them.
func _stand(delta: float) -> void:
	if _check_spot:
		_check_spot = false
		if not _is_free(global_position):
			var spot: Vector2 = _spot_near_leader([-_facing * follow_distance, _facing.orthogonal() * BESIDE,
					-_facing.orthogonal() * BESIDE, -_facing * BESIDE * 0.5])
			if spot != Vector2.INF:
				global_position = spot
				_trail = [spot, leader.global_position]
				reset_physics_interpolation()
	if _aside != Vector2.INF:
		var step: Vector2 = _aside - global_position
		global_position = global_position.move_toward(_aside, SETTLE_SPEED * delta)
		if global_position.is_equal_approx(_aside):
			_aside = Vector2.INF
			_trail = [global_position, leader.global_position]
			_facing = leader.facing
			_sprite.show_state(_facing_index(), false)
		else:
			_facing = step.normalized()
			_sprite.show_state(_facing_index(), true)
		return
	_sprite.show_state(_facing_index(), false)
	if _still < 0:
		return
	_still += 1
	if _still < SETTLE_TICKS:
		return
	_still = -1
	var apart: Vector2 = (global_position - leader.global_position).abs()
	if apart.x >= STACKED.x or apart.y >= STACKED.y:
		return
	# His own side of the leader first.
	var side: float = 1.0 if global_position.x >= leader.global_position.x else -1.0
	_aside = _spot_near_leader([Vector2(side * BESIDE, 2.0), Vector2(-side * BESIDE, 2.0),
			Vector2(side * BESIDE, -20.0), Vector2(-side * BESIDE, -20.0)])


## The first of [param offsets] from the leader that is open floor with
## nothing solid between, or INF.
func _spot_near_leader(offsets: Array[Vector2]) -> Vector2:
	var from: Vector2 = leader.global_position
	for offset: Vector2 in offsets:
		var spot: Vector2 = from + offset
		if _is_free(spot) and _is_free(from.lerp(spot, 0.5)):
			return spot
	return Vector2.INF


## Whether his feet fit at [param at]: nothing that would stop the leader.
func _is_free(at: Vector2) -> bool:
	var box := RectangleShape2D.new()
	box.size = FEET
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, at + Vector2(0.0, -FEET_LIFT))
	query.collision_mask = leader.collision_mask
	query.exclude = [leader.get_rid()]
	# Nor in a doorway: beyond it is off the map.
	var feet := Rect2(query.transform.origin - FEET / 2.0, FEET)
	if leader.exit_rects().any(func(rect: Rect2) -> bool: return rect.intersects(feet)):
		return false
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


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
