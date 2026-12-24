class_name GrowthData
extends Resource
## What levels give one character (ADR 0038), in data/progression/growth/.
## Read-only at runtime. The total is worked out from the level every time,
## never added to stored stats, so nothing can stack twice.

## Gained per level, in hundredths of a point: 75 is three points every
## four levels. The running total rounds to the nearest point.
@export var hundredths_per_level: StatBlock = StatBlock.new()
## The lowest level this character joins the party at. Never raises or
## lowers someone who is already in it.
@export_range(1, 99) var join_level: int = 1


## Everything [param level] adds to the base stats (nothing at level 1).
func get_bonus(level: int) -> StatBlock:
	var out := StatBlock.new()
	var gained: int = maxi(level - 1, 0)
	for pair: Array in StatBlock.LABELS:
		var rate: int = hundredths_per_level.get(pair[1])
		out.set(pair[1], (maxi(rate, 0) * gained + 50) / 100)
	return out
