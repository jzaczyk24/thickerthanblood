extends RefCounted
## Preview connections in an active DEV slice. Keep the original slice and
## save slot for the entire journey, including Continue at the far end.
const STREET := "res://src/levels/queens/streets/"
## Where the others stand beside the leader on arriving: the same spacing as
## stepping off the Q14, so the four don't stack up against a building.
const BESIDE: Array[Vector2] = FlushingStreet.BESIDE
const STOPS := {
	"whitestone": ["Whitestone / Q14", GameState.FIRST_LEVEL, &"q14"],
	"flushing": ["Flushing / Q14", STREET + "flushing.tscn", &"q14"],
	"main": ["Flushing / Main St (7)", STREET + "flushing.tscn", &"train"],
	"jackson": ["Jackson Heights", STREET + "jackson_heights.tscn", &"car"],
	"lic": ["Long Island City", STREET + "long_island_city.tscn", &"car"],
	"astoria": ["Astoria", STREET + "astoria.tscn", &"car"],
	"jamaica": ["Jamaica", STREET + "jamaica.tscn", &"car"],
	"malba": ["Malba estate", "res://src/levels/malba/rooms/gate.tscn", &"car"],
}
# Until the remaining station maps exist, fold transfers into the choices.
const TRAINS := {
	"flushing": {"jackson": "7 to Jackson Heights", "lic": "7 to Long Island City", "astoria": "7 to Queensboro Plaza, then N to Astoria"},
	"jackson": {"main": "7 to Flushing", "lic": "7 to Long Island City", "jamaica": "Transfer to E for Jamaica"},
	"lic": {"main": "7 to Flushing", "jackson": "7 to Jackson Heights", "astoria": "N to Astoria"},
	"astoria": {"lic": "N to Queensboro Plaza", "main": "N to Queensboro Plaza, then 7 to Flushing"},
	"jamaica": {"jackson": "E to Jackson Heights", "main": "Q44 to Flushing", "whitestone": "Q44 to Whitestone"},
}


## The stop a ride is on its way to, for that level to stand the party at.
static var _arriving: String = ""


static func active() -> bool:
	return DevBuild.enabled() and DevBuild.in_session()


static func setup(level: Level) -> void:
	if not active():
		return
	for id: String in STOPS:
		if level.scene_file_path != STOPS[id][1]:
			continue
		if _arriving != "" and STOPS[_arriving][1] == level.scene_file_path and not level.is_resuming():
			level.ready.connect(_stand_beside.bind(level), CONNECT_ONE_SHOT)
		_arriving = ""
		var world := level.get_node(^"World")
		if id == "flushing":
			var spawn := SpawnPoint.new()
			spawn.id = &"train"
			spawn.position = (world.get_node(^"Subway1") as Node2D).position + Vector2(0, 48)
			world.add_child(spawn)
			for i in range(1, 5):
				var door: Interactable = world.get_node("SubwayDoor%d" % i)
				_wire(door, level, TRAINS[id])
		elif TRAINS.has(id):
			# Blockout streets share an outdoor landing. Keep the return
			# marker in the first camera view, away from the spawn itself.
			var marker := Interactable.new()
			marker.name = "TransitReturn"
			marker.position = level.find_spawn(&"car").position + Vector2(88, 0)
			marker.prompt_verb = "Bus / subway" if id == "jamaica" else "Take the train"
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(44, 40)
			shape.shape = rect
			shape.position.y = -16
			marker.add_child(shape)
			var sign := Label.new()
			sign.text = "  " + {"astoria":"N", "lic":"7 / N", "jackson":"7 / E", "jamaica":"E / Q44"}[id] + "  "
			sign.position = Vector2(-22, -40)
			var panel := StyleBoxFlat.new()
			panel.bg_color = Color("171422")
			sign.add_theme_stylebox_override(&"normal", panel)
			sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
			marker.add_child(sign)
			world.add_child(marker)
			_wire(marker, level, TRAINS[id])
			if GameState.is_flag_set(BusService.BY_BUS_FLAG):
				var car := level.get_node_or_null(^"%DiStefanoCar") as StoryProp
				if car != null:
					car.set_present(false)
		if id in ["flushing", "whitestone"]:
			for node: Node in world.get_children():
				if node is BusStop and "Q44" in (node as BusStop).routes:
					var pole := BusService.boarding_area(node as BusStop)
					pole.prompt_verb = "Take the Q44"
					var choices := {"jamaica":"Q44 to Jamaica"}
					if id == "whitestone":
						choices["main"] = "Q44 to Flushing"
					else:
						choices["whitestone"] = "Q44 to Whitestone"
					_wire(pole, level, choices)
		return


static func _stand_beside(level: Level) -> void:
	if level.field_party != null:
		level.player.facing = Vector2.DOWN
		level.field_party.place(level.player.global_position, BESIDE)


static func _wire(area: Interactable, level: Level, choices: Dictionary) -> void:
	var board := func(by: Node2D) -> void:
		if by == level.player:
			ask(level, choices)
	if area is StorefrontAnchor:
		(area as StorefrontAnchor).service = board
	else:
		area.interacted.connect(board)


static func ask(level: Level, choices: Dictionary) -> void:
	var box := level.dialogue_box
	if not active() or box == null or box.is_open():
		return
	var prompt := "== start\n"
	var sections := ""
	for id: String in choices:
		prompt += "* %s -> %s\n" % [choices[id], id]
		sections += "== %s\n~ do %s\n-> END\n" % [id, id]
	var selected: Array[String] = []
	var receive := func(event: StringName) -> void:
		if choices.has(String(event)):
			selected.append(String(event))
	box.event_raised.connect(receive)
	box.closed.connect(func() -> void:
		box.event_raised.disconnect(receive)
		if not selected.is_empty():
			LocalSound.arrived_by_bus = String(choices[selected[0]]).begins_with("Q44")
			var here: String = stop_of(level.scene_file_path)
			travel(level.get_tree(), selected[0], here, String(choices[selected[0]])), CONNECT_ONE_SHOT)
	box.play(DialogueScript.parse(prompt + "* Stay here. -> END\n" + sections))


## The stop a street belongs to, "" for none. Flushing's street is "flushing".
static func stop_of(scene_path: String) -> String:
	for id: String in STOPS:
		if STOPS[id][1] == scene_path:
			return id
	return ""


## Which scenic insert goes with a choice: {trip, line}. Flushing is "main" to
## the trains and "flushing" to the buses, for the art only.
static func presentation(from: String, to: String, label: String) -> Dictionary:
	var bus: bool = label.begins_with("Q44")
	var name: Dictionary = {"main": "flushing"} if bus else {"flushing": "main"}
	var line: String = "Q44" if bus else label.get_slice(" ", 0)
	if not bus and not line in ["7", "N", "E"]:
		line = "E"
	return {"trip": "%s>%s" % [name.get(from, from), name.get(to, to)], "line": line}


## Goes to stop [param id]. [param from] and the chosen [param label] only pick
## the scenic insert; without them (the DEV menu's shortcuts) there is none.
static func travel(tree: SceneTree, id: String, from: String = "", label: String = "") -> bool:
	if not active() or not STOPS.has(id) or TransitInsert.running():
		return false
	var destination: Array = STOPS[id]
	var scene := load(String(destination[1])) as PackedScene
	if scene == null:
		return false
	if id in ["whitestone", "malba"]:
		GameState.clear_flag(BusService.BY_BUS_FLAG)
	else:
		GameState.set_flag(BusService.BY_BUS_FLAG)
	BusService.just_arrived = false
	GameState.seam_crossing.clear()
	GameState.has_return_point = false
	GameState.set_location(destination[1], destination[2])
	_arriving = id
	var arrive: Callable = tree.change_scene_to_packed.bind(scene)
	if from.is_empty():
		arrive.call_deferred()
	else:
		var shown: Dictionary = presentation(from, id, label)
		TransitInsert.depart(tree, shown["trip"], shown["line"], id, arrive)
	return true
