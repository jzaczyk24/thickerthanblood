class_name AbilityData
extends Resource
## A combat skill paid for with SP. Authored in data/abilities/, read-only at
## runtime. One resource describes any shared-rule move: damage, healing,
## statuses, queue shifts, stagger, guard break, interception, revival.
## Character kits (docs/COMBAT_DESIGN.md) will be built from these fields,
## with signature mechanics added in code where data can't express them.

## Who it can be aimed at.
enum Target {
	ENEMY,        ## one living enemy
	ALL_ENEMIES,  ## every living enemy
	ALLY,         ## one living party member, self included
	OTHER_ALLY,   ## one living party member other than the user
	SELF,         ## the user
	ALL_ALLIES,   ## every living party member
	FALLEN_ALLY,  ## one knocked-out party member (revival)
}

## How much work the user refills with afterwards (TurnTimeline).
enum Weight { QUICK, STANDARD, HEAVY }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var stamina_cost: int = 0
@export var target: Target = Target.ENEMY
@export var weight: Weight = Weight.STANDARD

@export_group("Damage")
## Damage as a percentage of a basic attack: 150 hits half again as hard.
## 0 for moves that don't hurt.
@export var power_percent: int = 150
## Cosmetic hits: the damage is worked out once per target, then divided.
@export_range(1, 12) var hits: int = 1
## Extra critical chance, in percentage points.
@export var crit_bonus: int = 0
## Breaks guard: the target is exposed to the next hit.
@export var guard_break: bool = false
## Chance, 0-100 before TEC, to stagger the target (delay once, finisher
## window until its next action).
@export_range(0, 100) var stagger_chance: int = 0

@export_group("Support")
## Health restored, as a percentage of the target's max HP (TEC adds to it).
@export var heal_percent: int = 0
## Revive a fallen ally with this percentage of max HP.
@export var revive_percent: int = 0
## SP given to the target.
@export var restore_stamina: int = 0
## Remove harmful statuses from the target.
@export var cleanse: bool = false
## Remove beneficial statuses from the target.
@export var dispel: bool = false
## The user covers the target: the next single-target attack on it before
## the user acts again hits the user instead.
@export var intercept: bool = false

@export_group("Queue")
## Work added to the target's wait: +35 delays, -35 advances (0-160).
@export var shift_work: int = 0
## Bring the target's turn to the front (an immediate turn; never a second one).
@export var immediate: bool = false

@export_group("Statuses")
## Put on the target.
@export var statuses: Array[StatusData] = []
## Chance, 0-100 before TEC and LCK, for each status to land on an enemy.
## Allies always accept.
@export_range(0, 100) var status_chance: int = 100


func get_recovery() -> float:
	return weight_recovery(weight)


func is_offensive() -> bool:
	return target == Target.ENEMY or target == Target.ALL_ENEMIES


func is_single_target() -> bool:
	return target in [Target.ENEMY, Target.ALLY, Target.OTHER_ALLY, Target.FALLEN_ALLY]


static func weight_recovery(which: Weight) -> float:
	match which:
		Weight.QUICK:
			return TurnTimeline.QUICK
		Weight.HEAVY:
			return TurnTimeline.HEAVY
	return TurnTimeline.STANDARD


static func weight_name(which: Weight) -> String:
	return ["Quick", "Standard", "Heavy"][which]
