class_name BusService
extends Node
## The Q14 between Whitestone's 150th Street stop and downtown Flushing
## (brief FL01 section 5), from data/transit/q14.json. [Level] adds one where
## a stop stands. Boarding is a choice at the pole, so arriving can never set
## it off again. No fare: nobody has set one.

const DATA: String = "res://data/transit/q14.json"
## Set while the brothers are out without the car.
const BY_BUS_FLAG: StringName = &"travel_by_bus"
const PROMPT: String = """== start
* %s -> go
* Not yet. -> END
== go
~ do ride_bus
-> END
"""

## Set by a real ride, for the level it arrives in to stage once. Not saved.
static var just_arrived: bool = false

var level: Level
var stop: Dictionary = {}

var _requested: bool = false


static func stops() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(DATA)) as Dictionary)["stops"]


static func stop_in(scene_path: String) -> Dictionary:
	for each: Dictionary in stops():
		if each["scene"] == scene_path:
			return each
	return {}


static func find(id: String) -> Dictionary:
	for each: Dictionary in stops():
		if each["id"] == id:
			return each
	return {}


## Called by [Level] before it places the player, so the arrival spawn exists.
func setup(for_level: Level) -> void:
	level = for_level
	stop = stop_in(level.scene_file_path)
	var world: Node = level.get_node(^"World")
	var at := Vector2(stop["pole"][0], stop["pole"][1])
	# The street's builder may have drawn the arrival spawn already.
	if level.find_spawn(StringName(String(stop["spawn"]))) == null:
		var spawn := SpawnPoint.new()
		spawn.name = "Spawn_" + String(stop["spawn"])
		spawn.id = StringName(String(stop["spawn"]))
		spawn.position = Vector2(stop["arrive"][0], stop["arrive"][1])
		spawn.facing = Vector2.DOWN
		world.add_child(spawn)
	var pole := Interactable.new()
	pole.name = "Q14Boarding"
	pole.prompt_verb = "Wait for the Q14"
	pole.position = at
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(36, 40)
	shape.shape = box
	shape.position = Vector2(0, -12)
	pole.add_child(shape)
	world.add_child(pole)
	pole.interacted.connect(func(_by: Node2D) -> void: ask())


func ask() -> void:
	var box: DialogueBox = level.dialogue_box
	if box == null or box.is_open():
		return
	_requested = false
	var on_event: Callable = func(event: StringName) -> void:
		if event == &"ride_bus":
			_requested = true
	box.event_raised.connect(on_event)
	box.closed.connect(func() -> void:
		box.event_raised.disconnect(on_event)
		if _requested:
			ride(), CONNECT_ONE_SHOT)
	box.play(DialogueScript.parse(PROMPT % stop["line"]))


## Takes the bus to the stop this one leads to. Party, bag, money, gear and
## flags travel untouched: they are all in [code]GameState[/code].
func ride() -> void:
	var to: Dictionary = find(stop["to"])
	if to.is_empty():
		return
	if to["id"] == "flushing":
		GameState.set_flag(BY_BUS_FLAG)
	else:
		GameState.clear_flag(BY_BUS_FLAG)
	GameState.set_location(to["scene"], StringName(String(to["spawn"])))
	GameState.has_return_point = false
	if level.is_inside_tree():
		just_arrived = true
		level.get_tree().change_scene_to_file.call_deferred(to["scene"])
