class_name AbilityData
extends Resource
## A special ability: a stronger attack paid for with stamina.
## Authored in data/abilities/, read-only at runtime.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var stamina_cost: int = 0
## Damage as a percentage of a basic attack: 150 hits half again as hard.
@export var power_percent: int = 150
