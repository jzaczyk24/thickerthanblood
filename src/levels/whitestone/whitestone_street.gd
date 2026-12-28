class_name WhitestoneStreet
extends NeighborhoodLevel
## 14th Avenue, either side of 150th Street (docs/levels/WHITESTONE.md).
## The brothers' car is [CarStops]'s; driving to the east end the first time
## plays the 2002 street hockey callback ([CarCallback]).

const DRIVE_PENDING: StringName = &"whitestone_car_drive_pending"
const WEST_LEVEL: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST_LEVEL: String = "res://src/levels/whitestone/14th_ave_east.tscn"
## Where the car goes outside Whitestone (ADR 0020): the interiors for the
## optional fights, teachers and weapon stories. A venue in a built
## neighborhood is reached on foot from where the car stops there (ADR 0038);
## the others are still driven straight into.
const VENUES_DIR: String = "res://src/levels/queens/"
## The venue interiors and, for each destination that is one, the
## neighborhood it stands in. Both come from data/travel/ ([WorldTravel]).
static var VENUES: Array[StringName] = _venues()
static var HOODS: Dictionary = _hoods()

const HOOD_DIR: String = "res://src/levels/queens/streets/"

## The rest of Queens is still placeholder rooms and lines, so exported
## playtest builds drive only around Whitestone. Development builds (and the
## tests) keep the whole borough.
static var queens_open: bool = OS.is_debug_build()

## True on the east level (150th St to Clintonville St).
@export var is_east: bool = false


func _ready() -> void:
	super()
	if GameState.is_flag_set(DRIVE_PENDING):
		GameState.clear_flag(DRIVE_PENDING)
		var callback: CarCallback = get_node_or_null(^"%CarCallback") as CarCallback
		if is_east and callback != null and callback.should_play():
			callback.play()


static func _venues() -> Array[StringName]:
	var out: Array[StringName] = []
	for entry: TravelDestination in WorldTravel.get_all():
		if entry.is_venue:
			out.append(entry.id)
	return out


static func _hoods() -> Dictionary:
	var out: Dictionary = {}
	for entry: TravelDestination in WorldTravel.get_all():
		if entry.neighborhood != &"":
			out[entry.id] = String(entry.neighborhood)
	return out


static func venue_path(venue: StringName) -> String:
	return VENUES_DIR + String(venue) + ".tscn"
