class_name EquipmentData
extends ItemData
## Something to wear or carry: clothing, a weapon or an accessory, worn in the
## slot of that name, adding [member modifiers] to the wearer's stats.
## Bought and carried like any item; equipped rather than used up.
## Authored in data/equipment/, read-only at runtime.

enum Slot { CLOTHING, WEAPON, ACCESSORY }

@export var slot: Slot = Slot.CLOTHING
## Added to the wearer's base stats while equipped.
@export var modifiers: StatBlock = StatBlock.new()
## Descriptive tags kits read, such as premium_sneakers.
@export var tags: Array[StringName] = []


func _init() -> void:
	usable_in_combat = false


## Equipment isn't eaten or drunk.
func would_help(_target: CharacterState) -> bool:
	return false


## "Clothing", "Weapon" or "Accessory".
static func slot_name(which: Slot) -> String:
	return String(Slot.keys()[which]).capitalize()


## What it adds, such as "STR +3, VIT +2", for menus.
func describe_modifiers() -> String:
	var parts := PackedStringArray()
	for pair: Array in StatBlock.LABELS:
		var amount: int = modifiers.get(pair[1])
		if amount != 0:
			parts.append("%s %+d" % [pair[0], amount])
	return ", ".join(parts)
