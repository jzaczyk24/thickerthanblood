class_name StyleData
extends Resource
## One of Sergio's fighting styles (docs/COMBAT_DESIGN.md, "Sergio
## Morales"): an advantage and a tradeoff, as numbers. Advantages (positive
## values) grow with the style's rank in its progression tree; tradeoffs
## stay put.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("Stats, percent")
@export var strength_percent: int = 0
@export var vitality_percent: int = 0
@export var speed_percent: int = 0
@export var technique_percent: int = 0

@export_group("Points")
@export var evasion_points: int = 0
@export var counter_points: int = 0
## Added to stagger chances; basic attacks get it as their own.
@export var stagger_points: int = 0
## Added to status chances (status damage).
@export var status_points: int = 0

@export_group("Other")
## Percent change to all direct damage.
@export var damage_percent: int = 0
## Extra percent change on area moves (crowd control).
@export var area_damage_percent: int = 0
## Percent more from items Sergio uses.
@export var item_percent: int = 0
## Work added after every action (longer recovery).
@export var recovery_extra: int = 0
## How strongly enemies prefer Sergio (1 is normal).
@export var threat: int = 1
## Interceptions land with Guard applied.
@export var guards_interceptions: bool = false
## Each rank above 1 scales the advantages by this many percent.
@export var rank_percent: int = 25


## [param value] at [param rank]: positive values scale up, negative stay.
func scaled(value: int, rank: int) -> int:
	if value <= 0:
		return value
	return value * (100 + (maxi(rank, 1) - 1) * rank_percent) / 100
