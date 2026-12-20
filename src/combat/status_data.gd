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

@export_group("Points")
## Percentage points added to critical chance.
@export var crit_points: int = 0
## Percentage points taken off attackers' hit chance.
@export var evasion_points: int = 0
## Percentage points of chance to counter a single-target physical attack.
@export var counter_points: int = 0
## Hit chance points (Disorientation takes them away, His Father's Son adds).
@export var accuracy_points: int = 0
## Chance, 0-100 before TEC and LCK, that a counter while this lasts puts
## [member counter_status] on the attacker (Knock It Off's stun).
@export var counter_stun_chance: int = 0
@export var counter_status: StatusData

@export_group("Conditions")
## Dodge the next eligible attack outright (then the status ends).
@export var auto_dodge: bool = false
## Get out of the way of the next attack aimed at this fighter, whatever
## it is (Juke), then the status ends.
@export var sure_dodge: bool = false
## Enemies aim their single-target attacks here while it lasts.
@export var taunt: bool = false
## Dueling: this fighter and its duel partner can only target each other.
@export var duel: bool = false
## Can't use skills (eligible specials sealed). Bosses are exempt.
@export var seal: bool = false
## Equipment gives nothing while it lasts.
@export var disable_equipment: bool = false
## Survive one otherwise fatal hit at 1 HP, then the status ends.
@export var survive_fatal: bool = false
## What kind of effect this is, such as fear or intimidation.
@export var tags: Array[StringName] = []
## Statuses with any of these tags bounce off while this lasts.
@export var immune_tags: Array[StringName] = []
## Lasts this many enemy actions instead of the fighter's turns (taunts); 0 = turns.
@export var enemy_actions: int = 0
## Loses its next action, then can't be stunned for one action.
@export var stun: bool = false
## Percentage of max HP lost at the end of each of the fighter's turns;
## negative heals (regeneration). Damage over time can knock someone out.
@export var tick_percent: int = 0
## Never wears off during the fight (His Father's Son at Gantry).
@export var permanent: bool = false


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
