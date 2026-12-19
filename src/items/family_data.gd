class_name FamilyData
extends Resource
## One melee weapon family (docs/COMBAT_DESIGN.md, "Melee weapons"): how its
## basic attack hits (damage, recovery, stagger from the family table) and
## its proficiency bonuses, the family's specialty. The basics apply to
## anyone holding a weapon of the family (bare hands for UNARMED). The
## proficiency passives apply only to a character who favors the family or
## has mastered it (Sergio can learn every family), and His Father's Hands
## inherits the mastered ones on unarmed attacks. See ADR 0014.
## Authored by tools/build_weapons_data.gd in data/weapons/families/.

@export var family: EquipmentData.Family = EquipmentData.Family.UNARMED
@export var display_name: String = ""
## The design's specialty line, for menus.
@export var specialty: String = ""
## Letter grades from the family table, for menus: damage, speed, stagger.
@export var grades: String = ""
## Basic attack power in percent of STR (damage grade).
@export var basic_power_percent: int = 100
## Basic attack recovery in work (speed grade): quick bare hands, standard
## nightstick, heavy sledgehammer.
@export var basic_recovery: float = 100.0
## Basic attack stagger chance (stagger grade).
@export var basic_stagger_chance: int = 0
## Percent of damage that still gets through the wielder's Guard (Fist
## weapons trade defensive options: 65 instead of the usual 50); 0 = usual.
@export var guard_percent: int = 0
## Proficiency bonuses.
@export var proficiency: Array[PassiveData] = []
