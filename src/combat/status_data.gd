class_name StatusData
extends Resource
## A buff, debuff or condition (docs/COMBAT_DESIGN.md, "Turn order"):
## authored in data/statuses/, read-only at runtime. A [StatusEffect] is one
## of these on a fighter, with its source and turns left.
##
## Effects last [member duration] turns of the affected fighter, ticking at
## the end of their turns. Putting on a status they already have refreshes
## it. Percent modifiers stack additively, so opposing speed effects offset
## each other. A cleanse removes harmful statuses, a dispel beneficial ones.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Harmful statuses are removed by cleanses; the rest by dispels.
@export var harmful: bool = true
## Turns of the affected fighter.
@export_range(1, 9) var duration: int = 2

@export_group("Stats, percent")
@export var strength_percent: int = 0
@export var vitality_percent: int = 0
@export var speed_percent: int = 0
@export var technique_percent: int = 0
@export var luck_percent: int = 0

@export_group("Conditions")
## Loses its next action, then can't be stunned for one action.
@export var stun: bool = false
## Percentage of max HP lost at the end of each of the fighter's turns;
## negative heals (regeneration). Damage over time can knock someone out.
@export var tick_percent: int = 0


## Percent change to the stat named by a [StatBlock] field.
func get_percent(stat: StringName) -> int:
	match stat:
		&"attack":
			return strength_percent
		&"defense":
			return vitality_percent
		&"speed":
			return speed_percent
		&"technique":
			return technique_percent
		&"luck":
			return luck_percent
	return 0
