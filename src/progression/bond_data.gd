class_name BondData
extends Resource
## One of the six pairwise relationship arcs (docs/COMBAT_DESIGN.md,
## "Relationships"; ADR 0017). Points come from reusable progression
## events; ranks come from [member rank_points]. The last rank completes
## the arc.

@export var id: StringName = &""
@export var display_name: String = ""
## Character ids, as CharacterData.id (&"player" is Sergio).
@export var first: StringName = &""
@export var second: StringName = &""
## Points needed for ranks 1, 2, ... (cumulative). The last completes the arc.
@export var rank_points: Array[int] = [10, 30, 60, 100]
@export var rewards: Array[RewardData] = []


func max_rank() -> int:
	return rank_points.size()


func rank_for(points: int) -> int:
	var r: int = 0
	for need: int in rank_points:
		if points >= need:
			r += 1
	return r


func has_member(character: StringName) -> bool:
	return first == character or second == character


func partner_of(character: StringName) -> StringName:
	return second if character == first else first


## The pair attack this arc unlocks, if any.
func get_duo() -> AbilityData:
	for reward: RewardData in rewards:
		if reward.kind == &"duo":
			return reward.ability
	return null
