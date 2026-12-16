class_name BattleAction
extends RefCounted
## What happened on one turn of a [Battle], for the combat scene to show.

enum Kind { ATTACK, SPECIAL, ITEM }

var kind: Kind
var actor: Combatant
var target: Combatant
## Health lost by the target (attack and special) or restored (item).
var amount: int = 0
## Stamina restored by an item.
var stamina_amount: int = 0
var ability: AbilityData
var item: ItemData


func _init(action_kind: Kind, by: Combatant, on: Combatant) -> void:
	kind = action_kind
	actor = by
	target = on
