class_name BattleAction
extends RefCounted
## What happened on one turn of a [Battle], for the combat scene to show:
## who did what, and one [BattleAction.Hit] per fighter it reached.

enum Kind { ATTACK, SPECIAL, ITEM, GUARD, ESCAPE, STUNNED, FAILED_ESCAPE }

var kind: Kind
var actor: Combatant
## The fighter chosen (before any interception); null for area moves.
var target: Combatant
## Total health lost by targets (attack, skill) or restored (item, heal).
var amount: int = 0
## Stamina restored by an item.
var stamina_amount: int = 0
## SP the actor got back: 5 for a basic attack that connects, 10 for Guard.
var actor_stamina: int = 0
var ability: AbilityData
var item: ItemData
var hits: Array[Hit] = []
## Fighters knocked out by this action, including by damage over time.
var knocked_out: Array[Combatant] = []
## Damage over time taken by the actor at the end of its turn.
var tick_damage: int = 0


class Hit:
	## Who it actually reached (the interceptor, if someone covered).
	var target: Combatant
	## Who it was aimed at, when someone stepped in; else null.
	var intercepted_for: Combatant
	var damage: int = 0
	## Damage split across the move's cosmetic hits.
	var parts: PackedInt32Array = []
	var healed: int = 0
	var stamina: int = 0
	var missed: bool = false
	var critical: bool = false
	var revived: bool = false
	var guarded: bool = false
	var exposed_bonus: bool = false
	var guard_broken: bool = false
	var staggered: bool = false
	var resisted: bool = false
	var statuses_added: Array[StatusData] = []
	var statuses_removed: int = 0
	var work_shift: float = 0.0

	func _init(on: Combatant) -> void:
		target = on


func _init(action_kind: Kind, by: Combatant, on: Combatant) -> void:
	kind = action_kind
	actor = by
	target = on


func add_hit(hit: Hit) -> Hit:
	hits.append(hit)
	amount += hit.damage + hit.healed
	return hit
