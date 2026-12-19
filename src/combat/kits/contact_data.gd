class_name ContactData
extends Resource
## One name in Alex's phonebook (docs/COMBAT_DESIGN.md, "Call for
## Backup"): who answers, what the call does, its Influence cost and its
## cooldown in Alex turns.

@export var id: StringName = &""
## Who picks up (DiStefano Construction, the tow truck operator...).
@export var contact_name: String = ""
## What happens: the call's name is [member AbilityData.display_name].
## Costs no SP.
@export var ability: AbilityData
@export_range(1, 3) var influence_cost: int = 1
## Alex turns before this contact can be called again.
@export_range(2, 4) var cooldown: int = 2
## Part of Everybody Eats: this contact's share of the area attack (power
## percent) and the party heal (percent of max HP).
@export var eats_power: int = 40
@export var eats_heal: int = 6
