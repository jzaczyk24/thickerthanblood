class_name TravelDestination
extends Resource
## One place the brothers' car can be driven to (ADR 0042). Every file in
## data/travel/ is offered automatically, so a new neighborhood needs its
## street table, its scenes and one of these, and no code.

@export var id: StringName = &""
## The line in the drive menu.
@export var prompt: String = ""
## Position in the menu, lowest first.
@export var order: int = 0
## The neighborhood driven to; the car pulls up at [member arrival].
@export var neighborhood: StringName = &""
## An arrival id in that neighborhood's table; empty for its first.
@export var arrival: StringName = &""
## Where to go when there is no neighborhood (a venue driven straight into),
## or instead of the neighborhood's arrival when set with one.
@export_file("*.tscn") var scene: String = ""
@export var spawn: StringName = &"entrance"
## True when an interior of the same name exists in the venues folder.
@export var is_venue: bool = false
## Conditions ([Requirements]) before it is offered.
@export var requires: PackedStringArray = []
