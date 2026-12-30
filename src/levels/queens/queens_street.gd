class_name QueensStreet
extends NeighborhoodLevel
## A neighborhood outside Whitestone (ADR 0038), reached by the brothers' car.
## The parked car drives home, shop doors say where they lead, Malba's gate
## opens on request and overhead steel is drawn see-through.

const DRIVE_PROMPT: String = """== start
* Drive back to 14th Avenue. -> go
* Not yet. -> END
== go
~ do drive_home
-> END
"""
const OVERHEAD_ALPHA: float = 0.7

## Door node name -> the name on its "Enter" prompt.
@export var door_prompts: Dictionary = {}

var _home_requested: bool = false


func _ready() -> void:
	super()
	var car: StoryProp = get_node_or_null(^"%DiStefanoCar") as StoryProp
	if car != null:
		car.used.connect(func(_by: Node2D) -> void: ask_to_drive())
	for door_name: String in door_prompts:
		var door: Door = get_node_or_null("World/" + door_name) as Door
		if door != null:
			door.offer_prompt("Enter %s" % door_prompts[door_name])
	var gate: StoryProp = get_node_or_null(^"%GateLatch") as StoryProp
	if gate != null:
		gate.used.connect(func(_by: Node2D) -> void: open_gate())
	for node: Node in get_node(^"World").get_children():
		if node.is_in_group(&"overhead"):
			(node.get_node(^"Art") as CanvasItem).modulate.a = OVERHEAD_ALPHA
	_people_the_street()


## The floor the party takes up, for walkers and traffic to keep off.
func party_feet() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(player.global_position + Vector2(-18, -16), Vector2(36, 16))]
	if field_party != null:
		for follower: Follower in field_party.active():
			out.append(Rect2(follower.global_position + Vector2(-18, -16), Vector2(36, 16)))
	return out


## Flushing sets its own crowd up, after its traffic.
func _people_the_street() -> void:
	var crowd := get_node_or_null(^"World/Pedestrians") as PedestrianDirector
	if crowd == null or crowd.neighborhood == "flushing":
		return
	crowd.party = party_feet
	crowd.view = func() -> Vector2: return camera.get_screen_center_position()
	for feet: Rect2 in party_feet():
		crowd.reserved.append(feet.grow(24.0))
	crowd.prewarm = true


## Malba's front gate: swung open for the rest of the visit.
func open_gate() -> void:
	var gate: Node2D = get_node(^"World/Gate") as Node2D
	(gate.get_node(^"Body/Base1") as CollisionShape2D).set_deferred(&"disabled", true)
	(gate.get_node(^"Art") as CanvasItem).modulate.a = 0.3
	(get_node(^"%GateLatch") as StoryProp).set_present(false)


func ask_to_drive() -> void:
	if dialogue_box == null or dialogue_box.is_open():
		return
	_home_requested = false
	dialogue_box.event_raised.connect(_on_drive_event)
	dialogue_box.closed.connect(func() -> void:
		dialogue_box.event_raised.disconnect(_on_drive_event)
		if _home_requested:
			drive_home(), CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.parse(DRIVE_PROMPT))


func drive_home() -> void:
	CarStops.park(CarStops.WEST_STOP)
	GameState.set_location(WhitestoneStreet.WEST_LEVEL, &"car_west")
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(WhitestoneStreet.WEST_LEVEL)


func _on_drive_event(event_name: StringName) -> void:
	if event_name == &"drive_home":
		_home_requested = true
