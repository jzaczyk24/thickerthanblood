class_name Direction8
extends RefCounted
## Eight-way compass helpers for top-down movement and facing.
##
## Screen space is y-down, so index 0 is east and indices run clockwise:
## E, SE, S, SW, W, NW, N, NE. Pure static functions, no state.

enum { EAST, SOUTH_EAST, SOUTH, SOUTH_WEST, WEST, NORTH_WEST, NORTH, NORTH_EAST }

const COUNT: int = 8
const DIAGONAL: float = 0.70710678118

## Unit vectors indexed by the enum above.
const VECTORS: Array[Vector2] = [
	Vector2(1.0, 0.0),
	Vector2(DIAGONAL, DIAGONAL),
	Vector2(0.0, 1.0),
	Vector2(-DIAGONAL, DIAGONAL),
	Vector2(-1.0, 0.0),
	Vector2(-DIAGONAL, -DIAGONAL),
	Vector2(0.0, -1.0),
	Vector2(DIAGONAL, -DIAGONAL),
]

const NAMES: PackedStringArray = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]


## Index (0-7) of the compass direction nearest to [param input].
## Returns [constant SOUTH] for a zero vector, the conventional idle facing.
static func to_index(input: Vector2) -> int:
	if input.is_zero_approx():
		return SOUTH
	return posmod(roundi(input.angle() / (TAU / COUNT)), COUNT)


## Snaps any input vector to the nearest of eight unit directions.
## A zero vector stays zero, so "no input" is preserved.
static func snap(input: Vector2) -> Vector2:
	if input.is_zero_approx():
		return Vector2.ZERO
	return VECTORS[to_index(input)]


static func name_of(index: int) -> String:
	return NAMES[posmod(index, COUNT)]
