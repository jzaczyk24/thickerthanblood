class_name VolkovKitData
extends BossKitData
## Viktor Volkov at Gantry Plaza (docs/COMBAT_DESIGN.md, "Gantry Plaza"):
## the three movements plus the numbers his decisions use. Every number is
## a first-pass playtest value.

@export_group("I · Just Business")
## Contingency Plan restores this percent of the current bar.
@export var contingency_percent: int = 15
## He attempts it every this many personal actions while injured.
@export var contingency_every: int = 3
## SP Suppression drains.
@export var suppression_drain: int = 12
@export_group("II · Collateral Damage")
## Field Dressing heals this percent of the bar, once per phase.
@export var field_dressing_percent: int = 8
## Exploit: extra damage per harmful status on the target, in percent.
@export var exploit_percent_per_status: int = 25
@export_group("III · His Father's Son")
## Starting target weights by character id (Tina 8, Darius 4, Alex 2, Sergio 1).
@export var target_weights: Dictionary[StringName, int] = {&"tina": 8, &"dee": 4, &"alex": 2, &"player": 1}
## Added to a target he can finish or who is exposed.
@export var finish_weight: int = 6
## HP percent at or below which a survivor counts as critically wounded.
@export var critical_percent: int = 25
## Survival Instinct: extra damage at 0 HP, in percent (scales with HP lost).
@export var survival_percent: int = 40
## Interceptions he sees before he answers them with Crossfire.
@export var crossfire_after_covers: int = 2
## Work added after Last Resort (the recovery the party gets).
@export var last_resort_recovery: float = 80.0
## Sergio's status for the last movement (His Father's Son).
@export var composure_status: StatusData
## SP Sergio gets back for a committed style change, once per normal turn.
@export var composure_sp: int = 8
## Damage Sergio takes when he intercepts for someone, in percent off.
@export var composure_intercept_percent: int = 35
@export_group("Moves")
## Every move by id (ability ids from data/abilities/volkov/).
@export var moves: Dictionary[StringName, AbilityData] = {}


func create() -> CombatKit:
	return VolkovKit.new()
