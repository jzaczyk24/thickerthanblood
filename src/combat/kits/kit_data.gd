class_name KitData
extends Resource
## A character's combat kit as authored data (docs/COMBAT_DESIGN.md): the
## meter, its rules' numbers and the signature options. Read-only at
## runtime; [method create] makes the [CombatKit] that tracks one fight.
## Every number is a first-pass playtest value, kept here so it can be tuned
## without touching code. Written by tools/build_kits_data.gd.

@export var id: StringName = &""
## The Signature command's name in the battle menu (Styles, Phonebook...).
@export var signature_name: String = "Signature"
@export var ultimate_name: String = ""
@export_multiline var ultimate_description: String = ""


## A fresh kit for one fight. Subclasses return their own kind.
func create() -> CombatKit:
	return CombatKit.new()
