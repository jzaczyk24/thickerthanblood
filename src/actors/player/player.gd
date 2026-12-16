class_name Player
extends CharacterBody2D
## Player-controlled character for top-down exploration.
##
## Reads the move_* input actions, snaps them to eight directions and moves
## with collision. Speed is constant on every heading, diagonals included.
## Knows nothing about the camera, levels or other game systems.

@export_range(10.0, 400.0, 1.0, "suffix:px/s") var move_speed: float = 80.0

## Last non-zero movement direction, as a unit vector. Kept while idle so
## future animation and interaction can use it.
var facing: Vector2 = Vector2.DOWN

@onready var _sprite: DirectionalSprite = %Sprite


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_sprite.show_state(get_facing_index(), false)


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Direction8.snap(read_move_input())
	velocity = direction * move_speed
	if direction != Vector2.ZERO:
		facing = direction
	move_and_slide()
	# Walking into a wall still animates the walk, as in classic JRPGs.
	_sprite.show_state(get_facing_index(), direction != Vector2.ZERO)


## Raw analog/digital movement input in the range [-1, 1] on each axis.
## Per-action deadzones from the input map apply here.
func read_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Facing as a [Direction8] index (0 = east, clockwise).
func get_facing_index() -> int:
	return Direction8.to_index(facing)
