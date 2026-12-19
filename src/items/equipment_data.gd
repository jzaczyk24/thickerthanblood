class_name EquipmentData
extends ItemData
## Something to wear or carry (docs/COMBAT_DESIGN.md, "Equipment"). Each
## character has seven regular slots and a separate holster ([enum Slot]);
## a piece of a given [enum Kind] fits the slot of that kind (an accessory
## fits either accessory slot). Worn pieces add [member modifiers] and their
## [member passives]. No durability, random rolls or set bonuses.
## Bought and carried like any item; equipped rather than used up.
## Authored in data/equipment/ (tools/build_equipment_data.gd), read-only.

## A character's slots, in menu order.
enum Slot { HEADGEAR, TOP, BOTTOM, FOOTWEAR, ACCESSORY_1, ACCESSORY_2, WEAPON, HOLSTER }
## What a piece is, which decides the slots it fits.
enum Kind { HEADGEAR, TOP, BOTTOM, FOOTWEAR, ACCESSORY, WEAPON, HOLSTER }
## Weapon families ("Melee weapons"); holster pieces are HANDGUN or TASER.
## UNARMED is bare hands (an empty weapon slot) and wraps that count as
## bare hands; it was added last so saved numbers keep their meaning.
enum Family { NONE, FIST, ONE_HANDED_BLUNT, TWO_HANDED_BLUNT, BLADE, DEFENSIVE, IMPROVISED, HANDGUN, TASER, UNARMED }

## Slot numbers of the three-slot prototype, kept for migrating old loadouts
## ([method migrate_legacy_slot]).
const LEGACY_CLOTHING: int = 0
const LEGACY_WEAPON: int = 1
const LEGACY_ACCESSORY: int = 2

@export var kind: Kind = Kind.TOP
## Weapons and holster pieces: which family.
@export var family: Family = Family.NONE
## A weapon that still counts as fighting unarmed (The Golden Gloves).
@export var counts_as_unarmed: bool = false
## Added to the wearer's stats while equipped.
@export var modifiers: StatBlock = StatBlock.new()
## Percent added to every base stat before other equipment and buffs
## (Ettore's Watch: 10). The strongest worn one applies.
@export var base_stat_percent: int = 0
## Percent of the target's VIT the wearer's attacks ignore (Golden Gloves).
@export var defense_bypass_percent: int = 0
@export var passives: Array[PassiveData] = []
## Descriptive tags kits read, such as premium_sneakers.
@export var tags: Array[StringName] = []
@export_group("Weapon")
## Basic attack power in percent; -1 uses the family's.
@export var basic_power_percent: int = -1
## Basic attack recovery in work; -1 uses the family's.
@export var basic_recovery: float = -1.0
## Basic attack stagger chance; -1 uses the family's.
@export var basic_stagger_chance: int = -1
## Skills that come with it while worn (BAH GAWD, Cuando Lleguemos a Casa,
## Put It on My Tab).
@export var grants_skills: Array[AbilityData] = []
## Words on the piece itself, shown under the description in the inventory
## (Fold the World's "FTW · 5/14/98").
@export var inscription: String = ""
## Getting it sets the persistent flag [method get_acquired_flag] (grails,
## personal weapons).
@export var tracks_acquisition: bool = false
@export_group("")
## Only these characters can wear it (by [member CharacterData.id]); empty:
## anyone whose restrictions allow it.
@export var allowed_characters: Array[StringName] = []
## Only one can ever exist: the bag holds at most one and nobody can wear
## a second.
@export var unique: bool = false
@export var sellable: bool = true
@export var discardable: bool = true
## Left out of "sell everything of this kind" (100% Genuine).
@export var bulk_sellable: bool = true
## What a shop pays, in cents; -1 for half the price.
@export var sell_value: int = -1


func _init() -> void:
	usable_in_combat = false


## Equipment isn't eaten or drunk.
func would_help(_target: CharacterState) -> bool:
	return false


## True if this piece can go in [param slot].
func fits(slot: Slot) -> bool:
	return kind_for(slot) == kind


## The slots this piece can go in, in menu order.
func get_slots() -> Array[Slot]:
	var out: Array[Slot] = []
	for value: int in Slot.values():
		if fits(value as Slot):
			out.append(value as Slot)
	return out


## Fights unarmed: an empty weapon slot or a piece that counts as unarmed.
func is_unarmed_weapon() -> bool:
	return kind == Kind.WEAPON and (counts_as_unarmed or family == Family.UNARMED)


## The story flag set when the party first gets it: "acquired_<id>".
func get_acquired_flag() -> StringName:
	return StringName("acquired_%s" % id)


## What a shop pays for it, or 0 if it can't be sold.
func get_sell_value() -> int:
	if not sellable:
		return 0
	return sell_value if sell_value >= 0 else price / 2


## The kind of piece [param slot] takes.
static func kind_for(slot: Slot) -> Kind:
	match slot:
		Slot.HEADGEAR:
			return Kind.HEADGEAR
		Slot.TOP:
			return Kind.TOP
		Slot.BOTTOM:
			return Kind.BOTTOM
		Slot.FOOTWEAR:
			return Kind.FOOTWEAR
		Slot.WEAPON:
			return Kind.WEAPON
		Slot.HOLSTER:
			return Kind.HOLSTER
	return Kind.ACCESSORY


## Where a prototype loadout's piece goes (docs/COMBAT_DESIGN.md): jackets
## and other clothing in Top, the accessory in Accessory 1, the weapon kept.
static func migrate_legacy_slot(legacy: int) -> Slot:
	match legacy:
		LEGACY_WEAPON:
			return Slot.WEAPON
		LEGACY_ACCESSORY:
			return Slot.ACCESSORY_1
	return Slot.TOP


## "Headgear", "Accessory 1", "Holster".
static func slot_name(which: Slot) -> String:
	return String(Slot.keys()[which]).capitalize()


## "Headgear", "Accessory", "Weapon".
static func kind_name(which: Kind) -> String:
	return String(Kind.keys()[which]).capitalize()


## "One Handed Blunt" etc., or "" for none.
static func family_name(which: Family) -> String:
	return "" if which == Family.NONE else String(Family.keys()[which]).capitalize()


## What it adds, such as "STR +3, VIT +2", for menus.
func describe_modifiers() -> String:
	var parts := PackedStringArray()
	if base_stat_percent != 0:
		parts.append("all base stats %+d%%" % base_stat_percent)
	for pair: Array in StatBlock.LABELS:
		var amount: int = modifiers.get(pair[1])
		if amount != 0:
			parts.append("%s %+d" % [pair[0], amount])
	if defense_bypass_percent > 0:
		parts.append("ignores %d%% VIT" % defense_bypass_percent)
	return ", ".join(parts)


## Passive names, for menus: "Automatic interception, ...".
func describe_passives() -> String:
	var parts := PackedStringArray()
	for passive: PassiveData in passives:
		parts.append(passive.display_name)
	return ", ".join(parts)


## Status tags this piece makes the wearer immune to.
func get_immune_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for passive: PassiveData in passives:
		if passive.effect == &"immune":
			out.append_array(passive.tags)
	return out
