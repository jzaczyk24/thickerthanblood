extends Node
## Driver for tests/smoke/scale_capture.gd; see there.

const STANDARD: String = "res://tools/data/scale/landmarks.json"
const NATIVE: Vector2i = Vector2i(640, 360)
## Undrawn frames cost almost nothing, so a room gets plenty to settle.
const SETTLE: int = 150

var _out: String = "user://scale"
var _data: Dictionary
var _table: Dictionary = {}
var _heights: Dictionary[String, Array] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_data = JSON.parse_string(FileAccess.get_file_as_string(STANDARD))
	_run.call_deferred(args.slice(1))


func _run(only: PackedStringArray) -> void:
	# Needs --fixed-fps; take this out if the game gets GPU particles.
	RenderingServer.render_loop_enabled = false
	for id: String in _data["rooms"]:
		if only.is_empty() or only.has(id):
			await _room(id, _data["rooms"][id])
	var drift: PackedStringArray = _drift()
	var file := FileAccess.open(_out.path_join("landmarks_measured.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": _table, "actor_drift": drift}, "\t", false) + "\n")
	file.close()
	print("scale capture: %d rooms, %d drift -> %s" % [_table.size(), drift.size(), _out])
	for line: String in drift:
		printerr(line)
	get_tree().quit(0 if drift.is_empty() else 1)


func _room(id: String, room: Dictionary) -> void:
	var state: GameStateNode = get_tree().root.get_node(^"GameState")
	state.reset()
	for flag: String in room.get("flags", []):
		state.set_flag(StringName(flag))
	if room.has("stage"):
		state.set_flag(&"pro_stage", room["stage"])
	state.set_location(room["scene"], StringName(str(room["spawn"])))
	get_tree().change_scene_to_file(room["scene"])
	await _frames(SETTLE)
	var level: Level = get_tree().current_scene as Level
	await _close_talk(level)
	# The scale proof is about the room: no map button or prompts over it.
	for node: Node in [level.interact_prompt, level.neighborhood_map, level.area_map]:
		if node != null:
			node.set(&"visible", false)
	var shots: Array = []
	for spot: Dictionary in room["spots"]:
		level.player.global_position = _vec(spot["at"])
		level.player.facing = _vec(spot["face"])
		level.player.reset_physics_interpolation()
		level.camera.snap_to_target()
		await _frames(12)
		await _close_talk(level)
		var shot: String = "%s_%s" % [id, spot["name"]]
		await _shot(shot)
		shots.append(_actor_row(level, id, spot))
	var guide := Guide.new()
	guide.setup(level, room, _data)
	level.add_child(guide)
	for extra: Dictionary in room.get("references", []):
		var who := AnimatedSprite2D.new()
		who.sprite_frames = load(extra["frames"])
		who.animation = StringName(str(extra["animation"]))
		who.offset = Vector2(0, -who.sprite_frames.get_frame_texture(who.animation, 0).get_height() / 2.0)
		who.scale = Vector2.ONE * MapScale.CHARACTER
		who.position = _vec(extra["at"])
		level.get_node(^"World").add_child(who)
	await _frames(4)
	await _shot(id + "_annotated")
	guide.queue_free()
	_table[id] = {"scene": room["scene"], "actor": shots, "landmarks": _judge(room)}
	level.queue_free()
	await _frames(2)


## What the player's sprite really is on screen at this spot.
func _actor_row(level: Level, id: String, spot: Dictionary) -> Dictionary:
	var sprite: AnimatedSprite2D = level.player.get_node(^"%Sprite")
	var frame: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var opaque: Rect2i = frame.get_image().get_used_rect()
	var zoom: float = level.camera.zoom.y
	var tall: float = opaque.size.y * sprite.global_scale.y * zoom
	var key: String = "%s %s" % [sprite.sprite_frames.resource_path.get_file(), sprite.animation]
	_heights.get_or_add(key, []).append([id, tall])
	return {
		"spot": spot["name"], "frames": sprite.sprite_frames.resource_path, "animation": String(sprite.animation),
		"frame": sprite.frame, "opaque_rows": opaque.size.y, "local_scale": sprite.scale.y,
		"inherited_scale": snappedf(sprite.global_scale.y / sprite.scale.y, 0.001), "camera_zoom": zoom,
		"height_px": snappedf(tall, 0.01), "floor_y": snappedf(level.player.global_position.y, 0.1),
	}


static func judge(room: Dictionary, standard: Dictionary) -> Array:
	var rows: Array = []
	for mark: Dictionary in room["landmarks"]:
		var kind: Dictionary = standard[mark["kind"]]
		var size: float = _size(mark)
		var verdict: String = "PASS" if size >= float(kind["range"][0]) and size <= float(kind["range"][1]) else "REWORK"
		rows.append({
			"id": mark["id"], "what": kind["what"], "expected": kind["range"], "observed": snappedf(size, 0.1),
			"before": mark.get("before", null), "verdict": mark.get("status", verdict), "note": mark.get("note", ""),
		})
	return rows


func _judge(room: Dictionary) -> Array:
	return judge(room, _data["standard"])


static func _size(mark: Dictionary) -> float:
	return float(mark["width"]) if mark.has("width") else float(mark["floor"]) - float(mark["edge"])


## The same frame must stand as tall in every room.
func _drift() -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in _heights:
		var first: Array = _heights[key][0]
		for row: Array in _heights[key]:
			if absf(float(row[1]) - float(first[1])) > 1.0:
				out.append("%s: %.2f px in %s, %.2f px in %s" % [key, first[1], first[0], row[1], row[0]])
	return out


func _close_talk(level: Level) -> void:
	for i: int in 40:
		if level.dialogue_box == null or not level.dialogue_box.is_open():
			return
		Input.action_press(&"interact")
		await _frames(2)
		Input.action_release(&"interact")
		await _frames(20)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for size: Vector2i in [NATIVE, NATIVE * 2]:
		get_window().size = size
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ("@2x" if size != NATIVE else "") + ".png"))
	RenderingServer.render_loop_enabled = false


static func _vec(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


## Floor lines, heights, foot pivots and collision, and an adult Sergio on the
## same floor line as each thing measured. Only ever added for the annotated
## frame.
class Guide:
	extends Node2D

	const GOOD: Color = Color("#5dffa0")
	const BAD: Color = Color("#ff6a5a")
	var _room: Dictionary
	var _data: Dictionary
	var _level: Level

	func setup(level: Level, room: Dictionary, data: Dictionary) -> void:
		_level = level
		_room = room
		_data = data
		z_index = 100
		var frames: SpriteFrames = load(data["ruler"]["frames"])
		for mark: Dictionary in room["landmarks"]:
			if mark.has("beside"):
				var ruler := DirectionalSprite.new()
				ruler.sprite_frames = frames
				ruler.offset = Vector2(0, -frames.get_frame_texture(&"idle_s", 0).get_height() / 2.0)
				ruler.position = Vector2(mark["beside"], mark["floor"])
				ruler.modulate.a = 0.85
				add_child(ruler)

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		for shape: Node in _level.get_node(^"World").find_children("*", "CollisionShape2D", true, false):
			var at: CollisionShape2D = shape
			if at.disabled or not at.get_parent() is StaticBody2D or not at.shape is RectangleShape2D:
				continue
			var rect: Rect2 = at.shape.get_rect()
			rect.position += at.global_position
			draw_rect(rect, Color(1, 0.2, 0.3, 0.14))
			draw_rect(rect, Color(1, 0.3, 0.4, 0.8), false, 1.0)
		for actor: Node in [_level.player] + _level.get_node(^"World").find_children("*", "Npc", false, false):
			var feet: Vector2 = (actor as Node2D).global_position
			draw_line(feet + Vector2(-5, 0), feet + Vector2(5, 0), Color.CYAN)
			draw_line(feet + Vector2(0, -5), feet + Vector2(0, 5), Color.CYAN)
		var rows: Array = load("res://tests/smoke/scale_capture_driver.gd").call(&"judge", _room, _data["standard"])
		var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
		var taken: Array[Rect2] = []
		for i: int in rows.size():
			var mark: Dictionary = _room["landmarks"][i]
			var row: Dictionary = rows[i]
			var color: Color = GOOD if row["verdict"] == "PASS" else BAD
			var x: float = mark["x"]
			var text: String = "%s %s (%d-%d) %s" % [mark["id"], row["observed"], row["expected"][0], row["expected"][1], row["verdict"]]
			var at: Vector2
			if mark.has("width"):
				var y: float = mark["edge"]
				var half: float = float(mark["width"]) / 2.0
				draw_line(Vector2(x - half, y), Vector2(x + half, y), color, 1.0)
				for end: float in [-half, half]:
					draw_line(Vector2(x + end, y - 4), Vector2(x + end, y + 4), color)
				at = Vector2(x - half, y - 6)
			else:
				var floor_y: float = mark["floor"]
				var edge_y: float = mark["edge"]
				draw_line(Vector2(x - 24, floor_y), Vector2(x + 24, floor_y), Color.YELLOW)
				draw_line(Vector2(x - 8, edge_y), Vector2(x + 8, edge_y), color)
				draw_line(Vector2(x, floor_y), Vector2(x, edge_y), color)
				at = Vector2(x + 3, (floor_y + edge_y) / 2.0)
			at += Vector2(mark["label"][0], mark["label"][1]) if mark.has("label") else Vector2.ZERO
			var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
			at.x = minf(at.x, view.end.x - size.x - 2.0)
			# Labels never cover one another: each moves down to the next free line.
			var plate := Rect2(at + Vector2(-1, -8), size + Vector2(2, 0))
			while taken.any(func(other: Rect2) -> bool: return other.intersects(plate)):
				plate.position.y += 2.0
				at.y += 2.0
			taken.append(plate)
			draw_rect(plate, Color(0, 0, 0, 0.75))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
