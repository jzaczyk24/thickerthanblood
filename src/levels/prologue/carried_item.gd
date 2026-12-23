class_name CarriedItem
extends Node2D
## Something in Sergio's hands (the duffel, the good plates): follows the hand
## for the way he's facing, bobs with his walk and goes behind him when he
## faces away.

enum Hold { SIDE, FRONT }

## Where the middle of the item sits from the feet, per [Direction8] index
## (E, SE, S, SW, W, NW, N, NE): a bag swings by one hand, plates are held in
## both, in front.
const OFFSETS: Dictionary[int, Array] = {
	Hold.SIDE: [Vector2(5, -14), Vector2(-9, -14), Vector2(-12, -14), Vector2(-11, -14),
		Vector2(-5, -14), Vector2(11, -15), Vector2(12, -15), Vector2(9, -15)],
	Hold.FRONT: [Vector2(11, -25), Vector2(7, -24), Vector2(0, -23), Vector2(-7, -24),
		Vector2(-11, -25), Vector2(-9, -27), Vector2(0, -27), Vector2(9, -27)],
}

var hold: Hold = Hold.SIDE
var _player: Player
var _sprite: AnimatedSprite2D


func _init(how: Hold = Hold.SIDE) -> void:
	hold = how


func _ready() -> void:
	# The hands move with the scaled sprite, and the thing grows with them.
	scale = Vector2.ONE * MapScale.CHARACTER
	_player = get_parent() as Player
	_sprite = _player.get_node(^"%Sprite") as AnimatedSprite2D
	update()


func _process(_delta: float) -> void:
	update()


func update() -> void:
	var direction: int = _player.get_facing_index()
	var at: Vector2 = OFFSETS[hold][direction]
	# The walk cycle's passing frames dip a pixel.
	if String(_sprite.animation).begins_with("walk_") and _sprite.frame % 2 == 1:
		at.y += 1.0
	position = at * MapScale.CHARACTER
	# Facing away, his body is between the camera and what he holds.
	show_behind_parent = direction in [Direction8.NORTH_WEST, Direction8.NORTH, Direction8.NORTH_EAST]
