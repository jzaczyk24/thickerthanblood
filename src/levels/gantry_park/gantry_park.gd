class_name GantryPark
extends NeighborhoodLevel
## One of Gantry Plaza's eight screens (GP01): James's plate for the time of
## day, the LIC crowd at that hour, the doorways between screens and, on the
## transfer bridge, the point of no return ([GantryGate]).

const CONFIRM: String = """== start
Across the River. There's no coming back from this until it's over. Your game is saved here first.
* Begin the confrontation. -> go
* Not yet. -> END
== go
~ do begin_finale
-> END
"""
const NOT_SAVED: String = "== start\nThe game couldn't be saved, so nothing has started.\n"
const TINTS: Dictionary[StringName, Color] = {
	&"day": Color.WHITE, &"sunset": Color("ffdcbe"), &"night": Color("b8c6ef"),
}
## Share of the chosen pedestrian density on this screen at each hour.
const CROWDING: Dictionary[StringName, float] = {&"day": 0.6, &"sunset": 0.35, &"night": 0.14}
## The LIC cast members out at each hour.
const CASTS: Dictionary[StringName, Array] = {
	&"day": ["track_runner", "bike_courier", "lunch_run", "welder", "yard_foreman", "art_student",
			"printmaker", "studio_assistant", "gallery_regular", "draftsman", "ferry_pair"],
	&"sunset": ["ferry_pair", "gallery_regular", "art_student", "track_runner", "printmaker"],
	&"night": ["track_runner", "gallery_regular", "ferry_pair"],
}
## The crowd's sidewalks run off both sides of the screen, so nobody appears
## in view.
const OFF_SCREEN: Vector2 = Vector2(-150.0, 790.0)

## A development override of the hour, &"" for the story's.
static var forced_time: StringName = &""

@export var map: StringName = &"approach"

var time: StringName = &"day"


## The hour the story (or the development menu) asks for.
static func current_time() -> StringName:
	if forced_time != &"":
		return forced_time
	if GantryGate.ready():
		return &"night"
	var flag := StringName(String(GameState.get_flag(&"gantry_time", "day")))
	return flag if flag in GantryParkPlan.TIMES else &"day"


func _ready() -> void:
	super()
	player.can_run = true
	# A save from the old overlook, or a spot that is no longer floor.
	if not GantryParkPlan.on_floor(map, player.global_position + Vector2(0, -8)):
		var spawn: SpawnPoint = find_spawn(&"entrance")
		if spawn != null:
			place_player(spawn)
	apply_time()
	if map == &"arena":
		_add_confrontation()


## The camera holds the whole screen; the plate, the light and the crowd
## follow the hour.
func apply_time() -> void:
	time = current_time()
	(get_node(^"Plate") as Sprite2D).texture = load(GantryParkPlan.plate_path(map, time))
	(get_node(^"World") as Node2D).modulate = TINTS[time]
	_people()


## Nobody is out on the transfer bridge once the confrontation is due.
func is_cleared() -> bool:
	return map == &"arena" and GantryGate.ready()


func _people() -> void:
	var old: Node = get_node_or_null(^"World/Pedestrians")
	if old != null:
		old.get_parent().remove_child(old)
		old.queue_free()
	if is_cleared():
		return
	var crowd := PedestrianDirector.new()
	crowd.name = "Pedestrians"
	crowd.neighborhood = "lic"
	crowd.cast = PackedStringArray(CASTS[time])
	crowd.crowding = CROWDING[time]
	crowd.discreet = true
	crowd.prewarm = true
	var main: Rect2 = GantryParkPlan.FLOOR[map][0]
	# The pier is a dead end over the river: people stand there, nobody walks
	# through it.
	if map != &"pier":
		# One sidewalk at midnight, two at sunset, three by day.
		var rows: Array[float] = [main.end.y - 22.0, main.position.y + 22.0, main.get_center().y]
		for y: float in rows.slice(0, {&"day": 3, &"sunset": 2, &"night": 1}[time]):
			crowd.routes.append(PackedVector2Array([Vector2(OFF_SCREEN.x, y), Vector2(OFF_SCREEN.y, y)]))
	if time != &"day" or map in [&"pier", &"overlook", &"promenade"]:
		crowd.groups = PackedVector2Array(_viewing_spots())
	for wall: Rect2 in GantryParkPlan.walls_of(map):
		crowd.blocked.append(wall)
	crowd.party = party_feet
	crowd.view = func() -> Vector2: return camera.get_screen_center_position()
	for door: Dictionary in GantryParkPlan.doors_of(map):
		crowd.reserved.append(GantryParkPlan.door_rect(map, door["side"]).grow(56.0))
	for feet: Rect2 in party_feet():
		crowd.reserved.append(feet.grow(40.0))
	if map == &"arena":
		crowd.reserved.append(Rect2(GantryParkPlan.CONFRONTATION_SPOT - Vector2(64, 40), Vector2(128, 80)))
	get_node(^"World").add_child(crowd)
	# The director asks its owner where the player is.
	crowd.owner = self


## Where pairs stop to look at Manhattan, clear of the doorways.
func _viewing_spots() -> Array[Vector2]:
	if map == &"pier":
		return [Vector2(270, 236)] if time != &"night" else []
	if map == &"approach" or map == &"tracks":
		return []
	var edge: Rect2 = GantryParkPlan.edge_of(map, &"top")
	return [Vector2(edge.position.x + 130.0, edge.position.y + 26.0), Vector2(edge.end.x - 130.0, edge.position.y + 26.0)]


func party_feet() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(player.global_position + Vector2(-18, -16), Vector2(36, 16))]
	if field_party != null:
		for follower: Follower in field_party.active():
			out.append(Rect2(follower.global_position + Vector2(-18, -16), Vector2(36, 16)))
	return out


# ---- the point of no return ----------------------------------------------------

func _add_confrontation() -> void:
	if not GantryGate.ready():
		return
	var spot := Interactable.new()
	spot.name = "Confrontation"
	spot.prompt_verb = "Across the River"
	spot.position = GantryParkPlan.CONFRONTATION_SPOT
	var reach := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(72, 56)
	reach.shape = box
	spot.add_child(reach)
	spot.interacted.connect(func(_by: Node2D) -> void: ask_to_begin())
	var ring := Line2D.new()
	ring.name = "Ring"
	ring.closed = true
	ring.width = 2.0
	ring.default_color = Color("df494c")
	for i: int in 24:
		ring.add_point(Vector2.from_angle(TAU * i / 24.0) * Vector2(22, 9))
	ring.position = GantryParkPlan.CONFRONTATION_SPOT
	ring.z_index = -1
	add_child(ring)
	get_node(^"World").add_child(spot)


func ask_to_begin() -> void:
	if not GantryGate.ready() or dialogue_box == null or dialogue_box.is_open():
		return
	var chosen: Array[bool] = [false]
	var on_event: Callable = func(event: StringName) -> void:
		if event == &"begin_finale":
			chosen[0] = true
	dialogue_box.event_raised.connect(on_event)
	dialogue_box.closed.connect(func() -> void:
		dialogue_box.event_raised.disconnect(on_event)
		if chosen[0]:
			begin_finale(), CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.parse(CONFIRM))


## Saves, then hands over to the finale. Returns false if nothing started.
func begin_finale() -> bool:
	if not GantryGate.ready():
		return false
	GameState.set_location(scene_file_path, &"entrance")
	if not GantryGate.keep_save(player.global_position, player.facing):
		dialogue_box.play(DialogueScript.parse(NOT_SAVED))
		return false
	if is_inside_tree():
		get_tree().change_scene_to_file.call_deferred(GantryGate.FINALE_SCENE)
	return true
