extends Node
## Driver for tests/smoke/street_route.gd; see there.

const HOOD: String = "res://data/neighborhoods/whitestone.tres"
const START: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TILE: float = 32.0
const CLOSE: float = 10.0
const STUCK_SECONDS: float = 4.0
const MOST_STUCK: int = 12
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## In shared tiles, along the house side of each street, off the parked cars. Clintonville
## runs at x 151.5: the parked car fills the west lane up to the centre line (150.5).
const ROUTE: Array[Vector2] = [
	Vector2(31.5, 10), Vector2(31.5, -49), Vector2(-77.5, -49), Vector2(151.5, -49),
	Vector2(151.5, 6), Vector2(70, 6), Vector2(62, 10), Vector2(10, 10), Vector2(2, 10), Vector2(-6, 6), Vector2(-78.5, 6), Vector2(-78.5, 65),
	Vector2(104.5, 65), Vector2(104.5, 137.5), Vector2(54, 137.5), Vector2(43, 141.5), Vector2(33, 142),
]
const SHORT: Array[Vector2] = [Vector2(31.5, 7), Vector2(-60, 5.5), Vector2(40, 7), Vector2(108, 5.5), Vector2(60, 7)]

## The prototype with fights settled on the spot.
class Settled:
	extends "res://src/debug/roaming_prototype.gd"

	func _start_fight(fight: EncounterData, _player: Player) -> void:
		GameState.set_flag(fight.get_won_flag())


var _hood: Neighborhood = load(HOOD)
var _report_path: String
var _policy: String = "straight"
var _roaming: Settled
var _seconds: float = 0.0
var _leg: String = "out"
var _seen: Dictionary[String, Dictionary] = {}
var _pops: PackedStringArray = []
var _stuck: PackedStringArray = []
var _was: Dictionary[int, Array] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_report_path = args[0]
	if args.size() > 1:
		_policy = args[1]
	GameState.reset()
	SaveGame.path = "user://street_route.json"
	_roaming = Settled.new()
	_roaming.log_path = "user://street_route_log.csv"
	_roaming.rng.seed = int(args[2]) if args.size() > 2 else 1
	_roaming.schedule()
	var how: String = args[3] if args.size() > 3 else ""
	if how != "short":
		add_child(_roaming)
	_run.call_deferred(how)


func _run(how: String) -> void:
	GameState.set_location(START, &"arrival")
	get_tree().change_scene_to_file(START)
	await _frames(30)
	var points: Array[Vector2] = ROUTE.duplicate()
	if how == "short":
		points = SHORT.duplicate()
	await _walk(points)
	if how == "":
		_leg = "back"
		points.reverse()
		await _walk(points)
	_finish()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _level() -> Level:
	var level: Level = get_tree().current_scene as Level
	return level if level != null and level.is_node_ready() and level.player != null else null


func _walk(points: Array[Vector2]) -> void:
	for point: Vector2 in points:
		var best: float = INF
		var since: float = 0.0
		var dodge: float = 0.0
		var side: int = 1
		while true:
			await get_tree().physics_frame
			var level: Level = _level()
			if level == null:
				continue
			var map_id: String = _hood.map_id_of(level.scene_file_path)
			if map_id == "" or not level.player.controls_enabled:
				_press(Vector2.ZERO)
				if level.dialogue_box != null and level.dialogue_box.is_open():
					_stuck.append("a conversation opened in %s" % level.scene_file_path)
					_finish()
					return
				continue
			var step: float = get_physics_process_delta_time()
			_seconds += step
			_watch(level)
			var gap: Vector2 = (point - _hood.to_shared(map_id, level.player.global_position)) * TILE
			if gap.length() < CLOSE:
				break
			if gap.length() < best - 2.0:
				best = gap.length()
				since = 0.0
			since += step
			var way: Vector2 = Vector2(signf(gap.x) if absf(gap.x) > 5.0 else 0.0, signf(gap.y) if absf(gap.y) > 5.0 else 0.0)
			if since > STUCK_SECONDS:
				_stuck.append("%s at %s heading for %s" % [map_id, level.player.global_position.round(), point])
				if _stuck.size() > MOST_STUCK:
					_finish()
					return
				dodge = 0.9
				since = 0.0
				best = INF
				side = -side
			if dodge > 0.0:
				dodge -= step
				way = Vector2(-way.y, way.x) * side if way.x == 0.0 or way.y == 0.0 else Vector2(way.x * side, 0.0)
			_press(_past_the_group(level, way))
	_press(Vector2.ZERO)


## What the player does about a roaming group.
func _past_the_group(level: Level, way: Vector2) -> Vector2:
	if _policy == "straight" or _roaming.group == null or not is_instance_valid(_roaming.group):
		return way
	var to: Vector2 = _roaming.group.global_position - level.player.global_position
	if _policy == "seek":
		return Vector2(signf(to.x) if absf(to.x) > 5.0 else 0.0, signf(to.y) if absf(to.y) > 5.0 else 0.0)
	if to.length() < 110.0 and to.dot(way) > 0.0:
		# Round them, on the side with more room.
		var around: Vector2 = Vector2(0.0, -signf(to.y) if to.y != 0.0 else 1.0) if absf(way.x) > 0.0 else Vector2(-signf(to.x) if to.x != 0.0 else 1.0, 0.0)
		return around + way if to.length() > 60.0 else around
	return way


func _press(way: Vector2) -> void:
	var held: Array[bool] = [way.x < 0.0, way.x > 0.0, way.y < 0.0, way.y > 0.0]
	for i: int in KEYS.size():
		if held[i] and not Input.is_action_pressed(KEYS[i]):
			Input.action_press(KEYS[i])
		elif not held[i] and Input.is_action_pressed(KEYS[i]):
			Input.action_release(KEYS[i])


func _watch(level: Level) -> void:
	var map_id: String = _hood.map_id_of(level.scene_file_path)
	for node: Node in get_tree().get_nodes_in_group(StreetLoop.GROUP):
		var loop: StreetLoop = node
		var view: Rect2 = loop.get_viewport().get_canvas_transform().affine_inverse() * loop.get_viewport_rect()
		var in_view: bool = view.intersects(loop.reach())
		var before: Array = _was.get(loop.get_instance_id(), [loop.stage, false])
		if in_view and before[1] and before[0] != loop.stage:
			_pops.append("%s %s in view after %.0f s" % [map_id, loop.name, _seconds])
		_was[loop.get_instance_id()] = [loop.stage, in_view]
		if in_view:
			var key: String = "%s/%s" % [map_id, loop.name]
			if not _seen.has(key):
				_seen[key] = {}
			var what: String = "stage %d" % loop.stage if loop.is_here() else "nobody"
			var passes: Array = _seen[key].get_or_add(_leg, [])
			if passes.is_empty() or passes[-1] != what:
				passes.append(what)


func _finish() -> void:
	_press(Vector2.ZERO)
	var report: Dictionary = {
		"policy": _policy, "walking_seconds": roundi(_seconds), "seen": _seen, "changed_in_view": _pops, "stuck": _stuck,
		"roaming": {"opportunities": _roaming.count("opportunity"), "contacts": _roaming.count("contact"),
			"avoided": _roaming.count("avoided"), "xp": _roaming.total_xp(), "events": _roaming.events},
	}
	var file := FileAccess.open(_report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print(JSON.stringify({"seconds": report["walking_seconds"], "pops": _pops, "stuck": _stuck, "roaming": report["roaming"]}))
	get_tree().quit()
