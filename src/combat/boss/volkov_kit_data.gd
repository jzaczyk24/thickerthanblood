class_name VolkovKitData
extends BossKitData
## Viktor Volkov at Gantry Plaza (docs/COMBAT_DESIGN.md, "Gantry Plaza"):
## the three movements plus the numbers his moves use. Who he targets comes
## from what he observes (ADR 0023), never from authored weights. Every
## number is a first-pass playtest value.

@export_group("I · Just Business")
## Contingency Plan restores this percent of the current bar.
@export var contingency_percent: int = 15
## He attempts it every this many personal actions while injured.
@export var contingency_every: int = 3
## SP Suppression drains.
@export var suppression_drain: int = 12
## Contingency Plan: percent points it loses for each disruption the party
## lands since his last one (a buff taken, a slow, a stagger or stun).
@export var disruption_percent: int = 5
## What Contingency Plan still restores however disrupted he is (he's a
## professional: a plan B always exists), in percent of the bar.
@export var contingency_floor_percent: int = 5
@export_group("II · Collateral Damage")
## Field Dressing heals this percent of the bar, once per phase.
@export var field_dressing_percent: int = 8
## Exploit: extra damage per harmful status on the target, in percent.
@export var exploit_percent_per_status: int = 25
@export_group("III · His Father's Son")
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
## Party decisions between announcing a marked blow (Neutralize,
## Crossfire) and landing it: the window to answer.
@export var mark_window: int = 2
@export_group("Openings (every movement)")
## Damage his blows lose on someone under Tina's preventive care (Scene
## Safe and other prevent-tagged statuses), in percent.
@export var prepared_percent: int = 25
## Work a slow adds to his next turn when it lands (once between his turns).
@export var off_balance_work: float = 10.0
## Work added when a committed blow fails (missed, dodged, guarded, taken by
## someone stepping in): he overextends, and is exposed as well.
@export var overextend_work: float = 35.0
## Work Tina's next turn comes forward when his hit lands on someone she
## already protected (Scene Safe, Second Wind): she was ready for it.
@export var anticipation_work: float = 15.0
## III: an announced blow nobody answered earns him a bonus action.
@export var press_unanswered: bool = true
## III, ATB (ADR 0037): work he spends recovering after a heavy blow, gauge
## empty and open to punishment. He is losing control; Movement I and II
## recover cleanly.
@export var iii_recovery_work: float = 25.0
@export_group("Moves")
## Every move by id (ability ids from data/abilities/volkov/).
@export var moves: Dictionary[StringName, AbilityData] = {}


func create() -> CombatKit:
	return VolkovKit.new()
