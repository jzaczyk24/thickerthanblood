extends RefCounted
## Preview connections in an active DEV slice. Keep the original slice and
## save slot for the entire journey, including Continue at the far end.
const STREET := "res://src/levels/queens/streets/"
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


static func active() -> bool:
	return DevBuild.enabled() and DevBuild.in_session()


static func setup(level: Level) -> void:
	if not active():
		return
	for id: String in STOPS:
		if level.scene_file_path != STOPS[id][1]:
			continue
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
			travel(level.get_tree(), selected[0]), CONNECT_ONE_SHOT)
	box.play(DialogueScript.parse(prompt + "* Stay here. -> END\n" + sections))


static func travel(tree: SceneTree, id: String) -> bool:
	if not active() or not STOPS.has(id):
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
	tree.change_scene_to_packed.call_deferred(scene)
	return true
