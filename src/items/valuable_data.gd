class_name ValuableData
extends ItemData
## A resale good in the Valuables category (docs/QUEENS_DEEP_CUTS.md,
## "Electronics"; ADR 0018). Exactly one use: flip it for cash at a buyer
## that takes its [member category]. No equipment, crafting, combat effect,
## repair, weight or appraisal. Generated from docs/data/valuables.json, the
## canonical catalog, by tools/build_valuables_data.gd. [member price] is
## the base value in cents.

## The catalog's base price in whole dollars.
@export var base_usd: int = 0
## &"common", &"uncommon", &"rare", &"very_rare", &"legendary", &"gag".
@export var rarity: StringName = &"common"
## What kind of buyer takes it (all 18 catalog items are &"electronics").
@export var category: StringName = &"electronics"


func _init() -> void:
	usable_in_combat = false


func would_help(_target: CharacterState) -> bool:
	return false


func use_on(_target: CharacterState) -> bool:
	return false


static func rarity_name(which: StringName) -> String:
	return String(which).replace("_", " ").capitalize()
