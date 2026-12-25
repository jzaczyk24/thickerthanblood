class_name WhitestoneStreet
extends NeighborhoodLevel
## 14th Avenue, either side of 150th Street (docs/levels/WHITESTONE.md).
## Owns the brothers' car: it's parked on whichever end they last drove to
## (flag [code]whitestone_car_parked_east[/code]), and driving east the
## first time plays the 2002 street hockey callback ([CarCallback]).

const PARKED_EAST: StringName = &"whitestone_car_parked_east"
const DRIVE_PENDING: StringName = &"whitestone_car_drive_pending"
const WEST_LEVEL: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST_LEVEL: String = "res://src/levels/whitestone/14th_ave_east.tscn"
const DRIVE_PROMPT: String = """== start
* Drive down 14th Avenue. -> go
* Drive somewhere else in Queens. -> queens
* Not yet. -> END
== go
~ do drive_whitestone_car
-> END
== queens
* Astoria. -> astoria_gym
* Flushing. -> flushing_club
* Jackson Heights. -> jackson_heights_restaurant
* More... -> queens_more
== queens_more
* Jamaica. -> jamaica_storefront
* Long Island City. -> lic_warehouse
* Malba. -> malba
* More... -> queens_last
== queens_last
* The EMS station. -> ems_station
* The underground wrestling card. -> underground_venue
* Never mind. -> END
== astoria_gym
~ do drive_to_astoria_gym
-> END
== flushing_club
~ do drive_to_flushing_club
-> END
== jackson_heights_restaurant
~ do drive_to_jackson_heights_restaurant
-> END
== jamaica_storefront
~ do drive_to_jamaica_storefront
-> END
== lic_warehouse
~ do drive_to_lic_warehouse
-> END
== malba
~ do drive_to_malba
-> END
== ems_station
~ do drive_to_ems_station
-> END
== underground_venue
~ do drive_to_underground_venue
-> END
"""
## Where the car goes besides the other end of 14th Avenue (ADR 0020):
## the interiors for the optional fights, teachers and weapon stories. A venue
## in a built neighborhood is reached on foot from where the car stops there
## (ADR 0038); the others are still driven straight into.
const VENUES_DIR: String = "res://src/levels/queens/"
const VENUES: Array[StringName] = [&"astoria_gym", &"flushing_club", &"jackson_heights_restaurant",
	&"jamaica_storefront", &"lic_warehouse", &"ems_station", &"underground_venue"]
const DRIVE_TO: String = "drive_to_"
## Where the car can stop outside Whitestone: the neighborhood each venue (or
## the drive choice itself) is in.
const HOODS: Dictionary = {&"astoria_gym": "astoria", &"flushing_club": "flushing",
	&"jackson_heights_restaurant": "jackson_heights", &"jamaica_storefront": "jamaica",
	&"lic_warehouse": "long_island_city", &"malba": "malba"}
const HOOD_DIR: String = "res://src/levels/queens/streets/"

## The rest of Queens is still placeholder rooms and lines, so exported
## playtest builds drive only up and down 14th Avenue. Development builds
## (and the tests) keep the whole borough.
static var queens_open: bool = OS.is_debug_build()

## True on the east level (150th St to Clintonville St).
@export var is_east: bool = false

var _drive_requested: bool = false
var _venue_requested: StringName = &""


func _ready() -> void:
	super()
	var car: StoryProp = get_node_or_null(^"%DiStefanoCar") as StoryProp
	if car != null:
		car.used.connect(func(_by: Node2D) -> void: ask_to_drive())
	if GameState.is_flag_set(DRIVE_PENDING):
		GameState.clear_flag(DRIVE_PENDING)
		var callback: CarCallback = get_node_or_null(^"%CarCallback") as CarCallback
		if is_east and callback != null and callback.should_play():
			callback.play()


func ask_to_drive() -> void:
	if dialogue_box == null or dialogue_box.is_open():
		return
	_drive_requested = false
	_venue_requested = &""
	dialogue_box.event_raised.connect(_on_drive_event)
	dialogue_box.closed.connect(func() -> void:
		dialogue_box.event_raised.disconnect(_on_drive_event)
		if _drive_requested:
			drive()
		elif _venue_requested != &"":
			drive_to(_venue_requested), CONNECT_ONE_SHOT)
	var prompt: String = DRIVE_PROMPT
	if not queens_open:
		prompt = prompt.replace("* Drive somewhere else in Queens. -> queens\n", "")
	dialogue_box.play(DialogueScript.parse(prompt))


## Drives to the other end of 14th Avenue and parks there.
func drive() -> void:
	GameState.set_flag(PARKED_EAST, not is_east)
	GameState.set_flag(DRIVE_PENDING)
	var target: String = WEST_LEVEL if is_east else EAST_LEVEL
	GameState.set_location(target, &"car_west" if is_east else &"car_east")
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(target)


## Drives to a place outside Whitestone: onto its neighborhood's street, or
## straight in where there's none. Coming back, the car is on the west end.
func drive_to(venue: StringName) -> void:
	if not VENUES.has(venue) and not HOODS.has(venue):
		return
	GameState.set_flag(PARKED_EAST, false)
	var target: String = venue_path(venue)
	var spawn: StringName = &"entrance"
	if HOODS.has(venue):
		target = HOOD_DIR + String(HOODS[venue]) + ".tscn"
		spawn = &"car"
	GameState.set_location(target, spawn)
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(target)


static func venue_path(venue: StringName) -> String:
	return VENUES_DIR + String(venue) + ".tscn"


func _on_drive_event(event_name: StringName) -> void:
	if event_name == &"drive_whitestone_car":
		_drive_requested = true
	elif String(event_name).begins_with(DRIVE_TO):
		_venue_requested = StringName(String(event_name).substr(DRIVE_TO.length()))
