extends Node
## Driver for tests/smoke/review_film.gd; see there.

const P := preload("res://src/levels/prologue/prologue_scene.gd")
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TWELFTH_AVE: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"
const ROOMS: String = "res://tools/data/scale/landmarks.json"
## Reading time: a breath, plus this for each letter.
const BREATH: float = 0.9
const PER_LETTER: float = 0.045


## Waits as long as someone reading would before a press that answers the box.
static func read(level: Level) -> void:
	if level == null or level.dialogue_box == null or not level.dialogue_box.is_open():
		return
	var box: DialogueBox = level.dialogue_box
	while is_instance_valid(box) and box.is_open() and box.is_revealing():
		await level.get_tree().physics_frame
	var text: Label = box.get_node(^"%Text")
	await level.get_tree().create_timer(BREATH + text.text.length() * PER_LETTER).timeout


class PrologueReader:
	extends "res://tests/support/prologue_walkthrough.gd"

	func press(action: StringName) -> void:
		if action == &"interact" and level() != null:
			await load("res://tests/smoke/review_film_driver.gd").read(level())
		await super(action)

	func now_ms() -> int:
		return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second


class RouteReader:
	extends "res://tests/support/route_walkthrough.gd"

	func press(action: StringName) -> void:
		if action == &"interact" and level() != null:
			await load("res://tests/smoke/review_film_driver.gd").read(level())
		await super(action)

	func now_ms() -> int:
		return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second


func _ready() -> void:
	SaveGame.path = "user://review_film.json"
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(args: PackedStringArray) -> void:
	var film: String = args[0] if not args.is_empty() else "news"
	GameState.reset()
	var failures: PackedStringArray = []
	match film:
		"news":
			failures = await _prologue(P.ALEX_ROOM, &"door", "evening", [], func(walk: PrologueReader) -> void: await walk.left_channel({"tapes": [0, 1, 0]}))
		"sink_stay", "sink_follow":
			failures = await _prologue(P.MALBA_HOUSE, &"back_step", "2002", [], func(walk: PrologueReader) -> void:
				await walk.twelve_years_later({"exit": film.trim_prefix("sink_"), "leave": false}))
		"pinche_gato":
			failures = await _pinche_gato()
		"rooms":
			await _rooms(args.slice(1))
	await get_tree().create_timer(1.0).timeout
	print("review film %s: %d failures" % [film, failures.size()])
	for line: String in failures:
		printerr(line)
	get_tree().quit(0 if failures.is_empty() else 1)


func _open(path: String, spawn: StringName) -> void:
	GameState.set_location(path, spawn)
	get_tree().change_scene_to_file(path)
	for i: int in 60:
		await get_tree().physics_frame


func _prologue(path: String, spawn: StringName, stage: String, flags: Array, act: Callable) -> PackedStringArray:
	GameState.set_flag(P.STAGE_FLAG, stage)
	for flag: String in flags:
		GameState.set_flag(StringName(flag))
	var walk := PrologueReader.new(get_tree())
	walk.walking = true
	walk.keep_going = true
	await _open(path, spawn)
	await act.call(walk)
	return walk.failures


## Every scene of the story, cutting over the walks between them.
func _pinche_gato() -> PackedStringArray:
	GameState.set_flag(&"pro_complete")
	GameState.set_flag(&"encounter_won_pizzeria_street")
	var route := RouteReader.new(get_tree())
	await _open(TWELFTH_AVE, &"")
	await route.talk_to("MrsRusso")
	await _open(STREET, &"pizzeria_front")
	await route.talk_to("PizzaMan")
	await _open(TWELFTH_AVE, &"")
	await route._driveway()
	await route.use_node(route.level().get_node_or_null(^"World/PippoUnderTheCar") as Node2D)
	await _open(STREET, &"bodega_front")
	await route.visit(BODEGA, "tuna", "")
	await _open(TWELFTH_AVE, &"")
	await route.use_node(route.level().get_node_or_null(^"World/PippoUnderTheCar") as Node2D)
	await route.talk_to("MrsRusso")
	if not GameState.is_flag_set(&"quest_substory_01_pinche_gato_done"):
		route.fail("the story isn't finished")
	return route.failures


## In at the door, to each standing place, using what's there, and out.
func _rooms(only: PackedStringArray) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOMS))
	var walker: RefCounted = (load("res://tests/support/walker.gd") as GDScript).new(get_tree())
	for id: String in data["rooms"]:
		if not only.is_empty() and not only.has(id):
			continue
		var room: Dictionary = data["rooms"][id]
		GameState.reset()
		for flag: String in room.get("flags", []):
			GameState.set_flag(StringName(flag))
		if room.has("stage"):
			GameState.set_flag(P.STAGE_FLAG, room["stage"])
		await _open(room["scene"], StringName(str(room["spawn"])))
		await _hear_out()
		for spot: Dictionary in (room["spots"] as Array).slice(0, -1) + (room.get("uses", []) as Array) + (room["spots"] as Array).slice(-1):
			var level: Level = get_tree().current_scene as Level
			if level == null or level.scene_file_path != room["scene"]:
				break
			await walker.call(&"walk_to", level.player, Vector2(spot["at"][0], spot["at"][1]))
			await walker.call(&"face", level.player, Vector2(spot["face"][0], spot["face"][1]))
			await get_tree().create_timer(0.5).timeout
			if spot.has("prompt"):
				await _tap(&"interact")
				await _hear_out()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	for i: int in 3:
		await get_tree().physics_frame
	Input.action_release(action)
	for i: int in 3:
		await get_tree().physics_frame


## Lets any staged moment play and answers what is said, then closes a shop.
func _hear_out() -> void:
	for i: int in 200:
		var level: Level = get_tree().current_scene as Level
		if level == null or level.player == null:
			await get_tree().physics_frame
			continue
		if level.dialogue_box != null and level.dialogue_box.is_open():
			await read(level)
			await _tap(&"interact")
		elif level.shop_menu != null and level.shop_menu.is_open():
			await get_tree().create_timer(1.2).timeout
			await _tap(&"cancel")
		elif level.player.controls_enabled:
			await get_tree().create_timer(0.25).timeout
			if level.player.controls_enabled and not (level.dialogue_box != null and level.dialogue_box.is_open()):
				return
		else:
			await get_tree().physics_frame
