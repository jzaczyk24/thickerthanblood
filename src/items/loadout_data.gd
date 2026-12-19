class_name LoadoutData
extends Resource
## A named set of equipment for one character (docs/COMBAT_DESIGN.md,
## "Sample loadouts"), for development testing: the combat lab dresses each
## member in theirs. Authored by tools/build_equipment_data.gd.

@export var id: StringName = &""
@export var display_name: String = ""
## Whose loadout it is ([member CharacterData.id]).
@export var character: StringName = &""
## EquipmentData.Slot -> piece. Missing slots stay empty.
@export var slots: Dictionary[int, EquipmentData] = {}
