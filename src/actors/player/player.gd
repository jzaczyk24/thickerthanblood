class_name Player
extends CharacterBody2D
## Player-controlled character for top-down exploration.
##
## Reads the move_* input actions, snaps them to eight directions and moves
## with collision. Speed is constant on every heading, diagonals included.
## Pressing interact calls [method Interactable.interact] on whatever the
## facing probe touches. Knows nothing about the camera, levels or other game
## systems.

## Emitted after the player interacts with [param target].
signal interacted(target: Interactable)
## Emitted when the player has been put somewhere (a spawn point, back from a
## fight), so a companion can fall in again.
signal placed

## How far in front of the feet the interact probe reaches.
const INTERACT_REACH: float = 28.0
## Areas that send the player somewhere else when walked into (doors and the
## prologue's way-out zones). See [method hold_over_input].
const EXIT_GROUP: StringName = &"exit_areas"
## Being this far from every exit re-arms held input.
const CLEAR_OF_EXITS: float = 96.0

@export_range(10.0, 400.0, 1.0, "suffix:px/s") var move_speed: float = 160.0

## Last non-zero movement direction, as a unit vector. Kept while idle so
## future animation and interaction can use it.
var facing: Vector2 = Vector2.DOWN

## False while anything holds a lock (see [method lock_controls]). Setting it
## directly adds or removes a generic lock, for tests and quick hacks.
var controls_enabled: bool:
	get:
		return _locks.is_empty()
	set(value):
		if value:
			_locks.erase(&"manual")
		else:
			_locks[&"manual"] = true

## Set by story scenes while they move the player themselves, so the walk
## cycle plays during a staged move.
var scripted_moving: bool = false

## Whether this place is one to run in: the neighborhood streets. Set by the
## level; rooms, menus and staged moments stay at walking pace.
var can_run: bool = false
## True on the ticks the player is running.
var running: bool = false

var _locks: Dictionary[StringName, bool] = {}
## The movement held when the player was put where they are, until let go.
var _carried_input: Vector2 = Vector2.ZERO

@onready var _sprite: DirectionalSprite = %Sprite
@onready var _probe: RayCast2D = %InteractProbe
@onready var _collision: CollisionShape2D = $Collision


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	RunSettings.ensure_loaded()
	_sprite.show_state(get_facing_index(), false)


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Direction8.snap(read_move_input()) if controls_enabled else Vector2.ZERO
	if controls_enabled and can_run and RunSettings.toggle and Input.is_action_just_pressed(&"run"):
		RunSettings.toggled_on = not RunSettings.toggled_on
	running = direction != Vector2.ZERO and can_run and wants_to_run()
	velocity = direction * move_speed * (RunSettings.MULTIPLIER if running else 1.0)
	_sprite.speed_scale = RunSettings.MULTIPLIER if running else 1.0
	if direction != Vector2.ZERO:
		facing = direction
	_release_carried_input()
	var feet_before: Vector2 = _collision.global_position
	move_and_slide()
	if _carried_input != Vector2.ZERO:
		_keep_out_of_exits(feet_before)
	# Walking into a wall still animates the walk, as in classic JRPGs.
	_sprite.show_state(get_facing_index(), direction != Vector2.ZERO or scripted_moving)
	if controls_enabled and Input.is_action_just_pressed(&"interact"):
		try_interact()


func wants_to_run() -> bool:
	# Holding B (the pad's back button) always runs, whatever the run setting:
	# on foot it has no other job, and in menus the player isn't moving.
	if Input.is_action_pressed(&"run_hold"):
		return true
	return RunSettings.toggled_on if RunSettings.toggle else Input.is_action_pressed(&"run")


## Stops movement and interaction until every holder has unlocked, so a
## dialogue closing can't hand control back while a shop is still open.
func lock_controls(holder: StringName) -> void:
	_locks[holder] = true


func unlock_controls(holder: StringName) -> void:
	_locks.erase(holder)


## Call after placing the player on arrival. A direction still held from the
## way here can't carry them back through an exit: it re-arms when the input
## is let go or turned a quarter or more, or once they're well clear of every
## exit.
func hold_over_input() -> void:
	_carried_input = read_move_input()
	placed.emit()


## Interacts with the [Interactable] directly in front of the player, if any.
## Returns true if something was interacted with.
func try_interact() -> bool:
	var target: Interactable = find_interact_target()
	if target == null or not target.interact(self):
		return false
	interacted.emit(target)
	return true


## The [Interactable] that [method try_interact] would use right now, enabled
## or not, without using it. The [InteractPrompt] reads this every frame so
## the prompt and the button always agree.
func find_interact_target() -> Interactable:
	_probe.target_position = facing * INTERACT_REACH
	_probe.force_raycast_update()
	var target: Interactable = _probe.get_collider() as Interactable
	# The probe hits from inside an area (point-blank range). If it started
	# inside one, something he's actually facing within reach still wins.
	if target != null and _probe.get_collision_normal() == Vector2.ZERO:
		_probe.add_exception(target)
		_probe.force_raycast_update()
		var ahead: Interactable = _probe.get_collider() as Interactable
		_probe.remove_exception(target)
		if ahead != null:
			target = ahead
	return target


func _release_carried_input() -> void:
	if _carried_input == Vector2.ZERO:
		return
	var held: Vector2 = read_move_input()
	var feet: Vector2 = _collision.global_position
	if (held == Vector2.ZERO or held.normalized().dot(_carried_input.normalized()) <= 0.1
			or exit_rects().all(func(rect: Rect2) -> bool: return feet.distance_to(feet.clamp(rect.position, rect.end)) > CLEAR_OF_EXITS)):
		_carried_input = Vector2.ZERO


## Takes back whatever part of this tick's move went into an exit, so a held
## diagonal still slides along past a door. Checked after the move, because
## sliding round a wall corner can steer the body sideways.
func _keep_out_of_exits(before: Vector2) -> void:
	var after: Vector2 = _collision.global_position
	if not _enters_exit(before, after):
		return
	var kept: Vector2 = before
	for option: Vector2 in [Vector2(before.x, after.y), Vector2(after.x, before.y)]:
		if option != before and not _enters_exit(before, option):
			kept = option
			break
	global_position += kept - after


func _enters_exit(from: Vector2, to: Vector2) -> bool:
	var reach: float = (_collision.shape as CircleShape2D).radius + 1.0
	for rect: Rect2 in exit_rects():
		var gap: float = to.distance_to(to.clamp(rect.position, rect.end))
		if gap <= reach and gap < from.distance_to(from.clamp(rect.position, rect.end)):
			return true
	return false


## Every exit's trigger rectangle in this level.
func exit_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for node: Node in get_tree().get_nodes_in_group(EXIT_GROUP):
		for child: Node in node.get_children():
			var area: CollisionShape2D = child as CollisionShape2D
			if area != null and area.shape is RectangleShape2D:
				rects.append(area.global_transform * area.shape.get_rect())
	return rects


## Raw analog/digital movement input in the range [-1, 1] on each axis.
## Per-action deadzones from the input map apply here.
func read_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Facing as a [Direction8] index (0 = east, clockwise).
func get_facing_index() -> int:
	return Direction8.to_index(facing)
