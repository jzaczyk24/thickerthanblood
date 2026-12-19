class_name PassiveData
extends Resource
## One passive ability on a piece of equipment (docs/COMBAT_DESIGN.md,
## "Equipment"). [member effect] names the rule; the numbers are first
## playtest values. Only equipped gear supplies passives. Two worn passives
## with the same effect don't add up: the strongest applies ("Shared weapon
## rules"). See ADR 0013 for the effect list.
## Authored by tools/build_equipment_data.gd, read-only at runtime.

@export var effect: StringName = &""
## Shown in menus and the comparison panel.
@export var display_name: String = ""
@export_multiline var description: String = ""
## The main number: percent, points, SP, chance or work, as the effect says.
@export var amount: int = 0
## A cap or second number where the effect has one (Golden Gloves' streak cap).
@export var limit: int = 0
## Status tags it makes the wearer immune to (Blind, Despair, intimidation).
@export var tags: Array[StringName] = []
## Only these characters benefit (by [member CharacterData.id]); empty: anyone.
## The comparison panel says so ("Only Alex benefits").
@export var benefits: Array[StringName] = []
## What the passive touches, for the comparison panel: "Calls", "Healing
## items", "Unarmed attacks".
@export var affects: String = ""
## Passives sharing a group share one use per battle (the two rosaries).
@export var group: StringName = &""
## Nothing in the game triggers it yet (no system for it): shown, kept in
## data, not applied.
@export var dormant_reason: String = ""


## True if [param character] gets anything from it.
func helps(character: CharacterData) -> bool:
	return benefits.is_empty() or benefits.has(character.id)
