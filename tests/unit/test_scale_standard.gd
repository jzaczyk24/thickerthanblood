extends TestCase
## Playtest 06 scale standard (docs/production/scale.md): the measured
## landmarks in tools/data/scale/landmarks.json hold, people are the same size
## in every room, and what each room is for can still be reached and used.

const STANDARD: String = "res://tools/data/scale/landmarks.json"
const Capture: GDScript = preload("res://tests/smoke/scale_capture_driver.gd")
## Visible rows of each standing idle frame, and so its height at 1.25x.
const CAST: Dictionary[String, int] = {
	"res://assets/characters/sergio/sergio_frames.tres": 63,
	"res://assets/characters/alex/alex_frames.tres": 63,
	"res://assets/characters/prologue/sergio_1990_frames.tres": 61,
	"res://assets/characters/prologue/alex_1990_frames.tres": 62,
	"res://assets/characters/prologue/mom_frames.tres": 62,
	"res://assets/characters/prologue/dad_frames.tres": 63,
	"res://assets/characters/prologue/ettore_1990_frames.tres": 63,
}

var _data: Dictionary


func before_each() -> void:
	super()
	GameState.reset()
	_data = JSON.parse_string(FileAccess.get_file_as_string(STANDARD))


func after_each() -> void:
	GameState.reset()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	super()


func test_the_cast_stands_as_tall_as_the_ruler_says() -> void:
	for path: String in CAST:
		var frames: SpriteFrames = load(path)
		var rows: int = frames.get_frame_texture(&"idle_s", 0).get_image().get_used_rect().size.y
		assert_eq(rows, CAST[path], path.get_file())
	assert_almost_eq(CAST[_data["ruler"]["frames"]] * MapScale.CHARACTER, float(_data["ruler"]["height"]), 0.5, "the ruler")


func test_every_finished_landmark_is_in_range() -> void:
	for id: String in _data["rooms"]:
		var room: Dictionary = _data["rooms"][id]
		for row: Dictionary in Capture.judge(room, _data["standard"]):
			# A room still waiting for art says so, landmark by landmark.
			if room.get("open", false):
				continue
			assert_eq(row["verdict"], "PASS", "%s, %s: %s px, wants %s" % [id, row["id"], row["observed"], row["expected"]])


func test_no_room_resizes_people_or_zooms() -> void:
	for id: String in _data["rooms"]:
		var level: Level = await _open(_data["rooms"][id])
		assert_eq(level.camera.zoom, Vector2.ONE, "%s: normal camera" % id)
		for sprite: Node in level.find_children("Sprite", "DirectionalSprite", true, false):
			assert_vec_almost_eq((sprite as Node2D).global_scale, Vector2.ONE * MapScale.CHARACTER, 0.001,
					"%s: %s" % [id, sprite.get_parent().name])


func test_standing_places_are_clear_and_what_is_there_can_be_used() -> void:
	for id: String in _data["rooms"]:
		var room: Dictionary = _data["rooms"][id]
		var level: Level = await _open(room)
		for spot: Dictionary in (room["spots"] as Array) + (room.get("uses", []) as Array):
			var at := Vector2(spot["at"][0], spot["at"][1])
			level.player.global_position = at
			level.player.facing = Vector2(spot["face"][0], spot["face"][1])
			level.player.reset_physics_interpolation()
			await physics_frames(4)
			assert_true(not level.player.test_move(level.player.global_transform, Vector2.ZERO), "%s: room to stand at %s" % [id, at])
			assert_vec_almost_eq(level.player.global_position, at, 1.0, "%s: not pushed off %s" % [id, at])
			if spot.has("prompt"):
				level.interact_prompt.refresh()
				assert_true(level.interact_prompt.get_text().ends_with(str(spot["prompt"])),
						"%s at %s: '%s'" % [id, at, level.interact_prompt.get_text()])


## The bases the art stands on are the ones that block the way: both come
## from docs/pt06/rooms.json.
func test_painted_pieces_stand_on_their_footprints() -> void:
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pt06/rooms.json"))
	for id: String in _data["rooms"]:
		var room: Node2D = (load(_data["rooms"][id]["scene"]) as PackedScene).instantiate()
		tree.root.add_child(room)
		var solids: Array[Rect2] = []
		for shape: Node in room.get_node(^"World").find_children("*", "CollisionShape2D", true, false):
			var at: CollisionShape2D = shape
			if at.get_parent() is StaticBody2D and at.shape is RectangleShape2D and not at.disabled:
				var rect: Rect2 = at.shape.get_rect()
				solids.append(Rect2(rect.position + at.global_position, rect.size))
		for piece: Dictionary in rooms[_data["rooms"][id].get("art", id)]["objects"]:
			var feet: Array = piece["footprint"]
			# The board starts on the floor and is carried to its place.
			if feet.is_empty() or not piece["visible"] or piece["id"] == "board":
				continue
			var want := Rect2(feet[0], feet[1], feet[2], feet[3])
			assert_true(solids.any(func(solid: Rect2) -> bool: return solid.grow(1.0).encloses(want)),
					"%s: %s has solid feet at %s" % [id, piece["id"], want])
		room.free()


func _open(room: Dictionary) -> Level:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()
	for flag: String in room.get("flags", []):
		GameState.set_flag(StringName(flag))
	if room.has("stage"):
		GameState.set_flag(&"pro_stage", room["stage"])
	GameState.set_location(room["scene"], StringName(str(room["spawn"])))
	tree.change_scene_to_file(room["scene"])
	for i: int in 400:
		await tree.physics_frame
		var level: Level = tree.current_scene as Level
		if level != null and level.is_node_ready() and level.player.controls_enabled:
			break
	return tree.current_scene as Level
