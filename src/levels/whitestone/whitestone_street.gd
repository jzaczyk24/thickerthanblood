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
* PLACEHOLDER: drive down 14th Avenue. -> go
* PLACEHOLDER: not yet. -> END
== go
~ do drive_whitestone_car
"""

## True on the east level (150th St to Clintonville St).
@export var is_east: bool = false

var _drive_requested: bool = false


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
	dialogue_box.event_raised.connect(_on_drive_event)
	dialogue_box.closed.connect(func() -> void:
		dialogue_box.event_raised.disconnect(_on_drive_event)
		if _drive_requested:
			drive(), CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.parse(DRIVE_PROMPT))


## Drives to the other end of 14th Avenue and parks there.
func drive() -> void:
	GameState.set_flag(PARKED_EAST, not is_east)
	GameState.set_flag(DRIVE_PENDING)
	var target: String = WEST_LEVEL if is_east else EAST_LEVEL
	GameState.set_location(target, &"car_west" if is_east else &"car_east")
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(target)


func _on_drive_event(event_name: StringName) -> void:
	if event_name == &"drive_whitestone_car":
		_drive_requested = true
