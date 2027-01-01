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
## A map with a table here has traffic (docs/traffic/QUEENS_TRAFFIC.md).
const TRAFFIC: String = "res://data/traffic/%s.json"

## Door node name -> the name on its "Enter" prompt.
@export var door_prompts: Dictionary = {}

## Null where the map has none.
var traffic: TrafficDirector

var _home_requested: bool = false
## Where the leader has just been, oldest first, as far back as the last
## follower walks: they have yet to cover it.
var _wake := PackedVector2Array()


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


func _physics_process(_delta: float) -> void:
	if traffic == null or field_party == null or field_party.active().is_empty():
		return
	var at: Vector2 = player.global_position
	if not _wake.is_empty():
		var moved: float = _wake[-1].distance_to(at)
		# A door or a jump: the followers snap behind, the old path is done.
		if moved > 80.0:
			_wake.clear()
		elif moved < 8.0:
			return
	_wake.append(at)
	var reach: float = field_party.active()[-1].follow_distance
	var length: float = 0.0
	for i: int in range(_wake.size() - 1, 0, -1):
		length += _wake[i].distance_to(_wake[i - 1])
		if length >= reach:
			_wake = _wake.slice(i - 1)
			break


## Walkers on the road count too, and the ground the followers are about to
## cover, so nothing pulls into their path.
func _people_in_the_way() -> Array[Rect2]:
	var out: Array[Rect2] = party_feet()
	for spot: Vector2 in _wake:
		out.append(Rect2(spot + Vector2(-18, -16), Vector2(36, 16)))
	for node: Node in $World/Pedestrians.get_children():
		out.append(Rect2((node as Node2D).position + Vector2(-10, -8), Vector2(20, 10)))
	return out


func _add_traffic(table: String) -> void:
	traffic = TrafficDirector.new(table)
	traffic.name = "Traffic"
	traffic.people = _people_in_the_way
	traffic.view_center = func() -> Vector2: return camera.get_screen_center_position()
	$World.add_child(traffic)


## Flushing sets its own crowd up, after its traffic.
func _people_the_street() -> void:
	var crowd := get_node_or_null(^"World/Pedestrians") as PedestrianDirector
	if crowd == null or crowd.neighborhood == "flushing":
		return
	var table: String = TRAFFIC % scene_file_path.get_file().get_basename()
	if FileAccess.file_exists(table):
		_add_traffic(table)
		crowd.traffic = traffic
		if TrafficDirector.qa_seed != 0:
			crowd.rng.seed = TrafficDirector.qa_seed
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
