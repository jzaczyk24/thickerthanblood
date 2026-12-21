class_name AbilityData
extends Resource
## A combat skill paid for with SP. Authored in data/abilities/, read-only at
## runtime. One resource describes any shared-rule move: damage, healing,
## statuses, queue shifts, stagger, guard break, interception, revival.
## The character kits (docs/COMBAT_DESIGN.md, src/combat/kits/) are built
## from these fields; [member effect] names the few moves handled in code.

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

## What kind of move it is, matched against weaknesses: strike, blunt,
## grapple, kick, ranged, sweep, call. Kits also read command, assist and
## negotiation (Alex's Influence), finisher (Run It Back skips it) and
## prevent (Tina's Triage).
@export var tags: Array[StringName] = []
## Named behaviour handled in code for moves data can't express (Battle and
## the kits look it up): run_it_back, final_sale, double_or_nothing,
## hostile_takeover, take_it_outside, read_the_room, sit_down...
@export var effect: StringName = &""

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
## Ignore this percentage of the target's VIT.
@export_range(0, 100) var defense_bypass_percent: int = 0
## Never misses.
@export var never_misses: bool = false
## Always critical against a staggered target.
@export var crit_if_staggered: bool = false
## Always critical.
@export var always_crit: bool = false
## Power on the user's first turn of the fight instead of [member power_percent].
@export var opening_power_percent: int = 0
## Knocks out a regular (non-boss) target at or below this HP percentage.
@export_range(0, 100) var execute_below_percent: int = 0
## Counters can answer it (false for ranged moves).
@export var counterable: bool = true
## Enemy moves: the user's own turns before it can be used again (0: none).
@export var cooldown_turns: int = 0

@export_group("Support")
## Health restored, as a percentage of the target's max HP (TEC adds to it).
@export var heal_percent: int = 0
## Revive a fallen ally with this percentage of max HP.
@export var revive_percent: int = 0
## SP given to the target.
@export var restore_stamina: int = 0
## Heal this percentage of the target's missing HP (scaled by TEC).
@export var heal_missing_percent: int = 0
## Remove harmful statuses from the target.
@export var cleanse: bool = false
## Remove just one harmful status (the newest).
@export var cleanse_one: bool = false
## Steal the target's item, once per target.
@export var steal: bool = false
## Takes a regular foe out of the fight (towed); heavy damage to bosses instead.
@export var remove_foe: bool = false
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

@export_group("ATB")
## Work spent preparing before the move goes off (ADR 0025): the user's
## turn ends when it's chosen and the move lands when the charge runs out.
## 0 = at once. For moves worth waiting for, never by default.
@export var charge_work: int = 0
## Whether a charge (or an enemy's telegraph of this move) can be delayed
## by an interruption.
@export var interruptible: bool = true
## Breaks an exact tie between charges going off at the same moment.
@export var priority: int = 0
## Extra work after the move during which the user is still recovering:
## gauge empty, vulnerable (Easy Money). 0 = none.
@export var recovery_work: int = 0
## Delay this move puts on a target that is charging or holding a
## telegraph (Cut the Line), before resistance.
@export var interrupt_work: int = 0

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


## Cuando Lleguemos a Casa (effect dread): power of the hit that lands at the
## end of each target's third turn.
@export var dread_power_percent: int = 0
