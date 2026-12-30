class_name StreetSeam
extends Door
## Where a street carries on from one map into the next. Works like a
## [Door], but the player keeps their place along the curb, their heading and
## their companion's place behind them, so it reads as one walk down the
## block. Built from the street table by tools/build_whitestone.gd.

## Added to a position in this map to get the same spot in the next one.
@export var map_offset: Vector2 = Vector2.ZERO
## The open stretch along the edge, in the next map's coordinates: smallest
## and largest y (streets running east-west) or x (north-south).
@export var open_range: Vector2 = Vector2.ZERO
## True when the street crosses the edge running east-west.
@export var runs_east_west: bool = true


func _before_use(player: Player) -> void:
	var at: Vector2 = player.global_position + map_offset
	if runs_east_west:
		at.y = clampf(at.y, open_range.x, open_range.y)
	else:
		at.x = clampf(at.x, open_range.x, open_range.y)
	var crossing: Dictionary[StringName, Vector2] = {&"position": at, &"facing": player.facing,
			&"companion": -player.facing * 40.0}
	var keys: Array[StringName] = [&"companion", &"companion1", &"companion2"]
	for node: Node in player.get_parent().get_children():
		if node is Follower and (node as Follower).leader == player and (node as Follower).visible and not keys.is_empty():
			crossing[keys.pop_front() as StringName] = (node as Follower).global_position - player.global_position
	GameState.seam_crossing = crossing
