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
const DRIVE_HEAD: String = """== start
* Drive down 14th Avenue. -> go
* Drive somewhere else in Queens. -> queens
* Not yet. -> END
== go
~ do drive_whitestone_car
-> END
"""
const ELSEWHERE: String = "* Drive somewhere else in Queens. -> queens\n"
## Where the car goes besides the other end of 14th Avenue (ADR 0020):
## the interiors for the optional fights, teachers and weapon stories. A venue
## in a built neighborhood is reached on foot from where the car stops there
## (ADR 0038); the others are still driven straight into.
const VENUES_DIR: String = "res://src/levels/queens/"
const DRIVE_TO: String = WorldTravel.EVENT
## The venue interiors and, for each destination that is one, the
## neighborhood it stands in. Both come from data/travel/ ([WorldTravel]).
static var VENUES: Array[StringName] = _venues()
static var HOODS: Dictionary = _hoods()
## The whole menu with every destination; [method drive_prompt] is what is
## offered at a given moment.
static var DRIVE_PROMPT: String = DRIVE_HEAD + WorldTravel.menu_sections(WorldTravel.get_all())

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
	dialogue_box.play(DialogueScript.parse(drive_prompt()))


## Drives to the other end of 14th Avenue and parks there.
func drive() -> void:
	GameState.set_flag(PARKED_EAST, not is_east)
	GameState.set_flag(DRIVE_PENDING)
	var target: String = WEST_LEVEL if is_east else EAST_LEVEL
	GameState.set_location(target, &"car_west" if is_east else &"car_east")
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(target)


## The drive menu as it stands: the destinations whose requirements are met,
## and none at all where the rest of Queens is closed.
static func drive_prompt() -> String:
	var entries: Array[TravelDestination] = []
	if queens_open:
		entries = WorldTravel.open_destinations()
	if entries.is_empty():
		return DRIVE_HEAD.replace(ELSEWHERE, "")
	return DRIVE_HEAD + WorldTravel.menu_sections(entries)


## Drives to a place outside Whitestone: onto its neighborhood's street, or
## straight in where there's none. Coming back, the car is on the west end.
func drive_to(destination: StringName) -> void:
	var entry: TravelDestination = WorldTravel.find(destination)
	if entry == null or not Requirements.met(entry.requires):
		return
	var target: Dictionary = WorldTravel.target_of(entry)
	if target.is_empty():
		return
	GameState.set_flag(PARKED_EAST, false)
	GameState.set_location(target["scene"], target["spawn"])
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(String(target["scene"]))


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


func _on_drive_event(event_name: StringName) -> void:
	if event_name == &"drive_whitestone_car":
		_drive_requested = true
	elif String(event_name).begins_with(DRIVE_TO):
		_venue_requested = StringName(String(event_name).substr(DRIVE_TO.length()))
