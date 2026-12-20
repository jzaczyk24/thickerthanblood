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

## How far in front of the feet the interact probe reaches.
const INTERACT_REACH: float = 28.0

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

var _locks: Dictionary[StringName, bool] = {}

@onready var _sprite: DirectionalSprite = %Sprite
@onready var _probe: RayCast2D = %InteractProbe


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_sprite.show_state(get_facing_index(), false)


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Direction8.snap(read_move_input()) if controls_enabled else Vector2.ZERO
	velocity = direction * move_speed
	if direction != Vector2.ZERO:
		facing = direction
	move_and_slide()
	# Walking into a wall still animates the walk, as in classic JRPGs.
	_sprite.show_state(get_facing_index(), direction != Vector2.ZERO or scripted_moving)
	if controls_enabled and Input.is_action_just_pressed(&"interact"):
		try_interact()


## Stops movement and interaction until every holder has unlocked, so a
## dialogue closing can't hand control back while a shop is still open.
func lock_controls(holder: StringName) -> void:
	_locks[holder] = true


func unlock_controls(holder: StringName) -> void:
	_locks.erase(holder)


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


## Raw analog/digital movement input in the range [-1, 1] on each axis.
## Per-action deadzones from the input map apply here.
func read_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Facing as a [Direction8] index (0 = east, clockwise).
func get_facing_index() -> int:
	return Direction8.to_index(facing)
