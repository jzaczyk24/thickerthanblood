class_name Patrol
extends Node
## Ambient movement (ADR 0031): walks its parent [Npc] round a few points,
## pausing at each. They stop and hold still while the player is close or a
## conversation is open, so nobody is chased or shoved, and they keep their
## collision the whole way. Positions are not saved: a patroller starts from
## its first point each time the area loads. Add it as a child of an Npc.

## Level positions, walked in order and round again. The first is home.
@export var points: PackedVector2Array = []
@export var speed: float = 40.0
@export var pause_seconds: float = 2.0
## The player this close (px) makes them wait.
@export var courtesy_distance: float = 56.0

var _next: int = 1
var _wait: float = 0.0
var _walking: bool = false

@onready var _npc: Npc = get_parent() as Npc


func _ready() -> void:
	_wait = pause_seconds
	if _npc != null and not points.is_empty():
		_npc.global_position = points[0]


func is_walking() -> bool:
	return _walking


func _physics_process(delta: float) -> void:
	if _npc == null or points.size() < 2 or not _npc.visible:
		return
	if _should_wait():
		_stop()
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var goal: Vector2 = points[_next % points.size()]
	var step: Vector2 = goal - _npc.global_position
	if step.length() <= speed * delta:
		_npc.global_position = goal
		_next += 1
		_wait = pause_seconds
		_stop()
		return
	_walking = true
	_npc.show_walking(Direction8.to_index(step), true)
	_npc.global_position += step.normalized() * speed * delta


func _should_wait() -> bool:
	var level: Level = get_tree().current_scene as Level
	if level == null:
		return false
	if level.dialogue_box != null and level.dialogue_box.is_open():
		return true
	return level.player.global_position.distance_to(_npc.global_position) < courtesy_distance


func _stop() -> void:
	if _walking:
		_walking = false
		_npc.show_walking(_npc.facing, false)
