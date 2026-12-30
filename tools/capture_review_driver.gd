extends Node
## See tools/capture_review.gd.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")

var _out: String = ""


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var only: PackedStringArray = args.slice(1)
	var crowds: bool = only.has("crowds")
	if crowds:
		only.remove_at(only.find("crowds"))
	for hood: Neighborhood in Neighborhood.get_all():
		if not only.is_empty() and not only.has(String(hood.id)):
			continue
		if hood.id == &"whitestone":
			continue
		if crowds:
			await _crowds(hood)
		else:
			await _hood(hood)
	get_tree().quit()


## Every street of [param hood] whole, then each interior whole, as the four
## walk in, then the view at each street door.
func _hood(hood: Neighborhood) -> void:
	_fresh()
	for map_id: String in hood.maps:
		var scene: String = hood.maps[map_id]["scene"]
		var level: Level = await _enter(scene, &"")
		if level == null:
			continue
		for place: Dictionary in hood.places:
			if place["map"] != map_id:
				continue
			var at: Vector2 = (Vector2(place["cell"] as Vector2i) + Vector2(0.5, 1.5)) * Neighborhood.TILE
			level.player.global_position = at
			level.player.reset_physics_interpolation()
			level.camera.snap_to_target()
			await _frames(8)
			_save("%s_door_%s" % [hood.id, place["id"]], get_tree().root.get_texture().get_image())
		await _whole("%s_street_%s" % [hood.id, map_id], level)
	var rooms: Array[String] = []
	for place: Dictionary in hood.places:
		var interior: String = place["interior"]
		if interior == "":
			# Story venues keep their scene out of the street table.
			var venue: String = "res://src/levels/queens/%s.tscn" % place["id"]
			interior = venue if ResourceLoader.exists(venue) else ""
		if interior != "" and not rooms.has(interior):
			rooms.append(interior)
	for room: String in hood.interiors:
		if not rooms.has(room):
			rooms.append(room)
	for room: String in rooms:
		var level: Level = await _enter(room, &"")
		if level == null:
			print("MISSING ", room)
			continue
		var stem: String = "%s_room_%s" % [hood.id, room.get_file().get_basename()]
		_save(stem, get_tree().root.get_texture().get_image())
		await _whole(stem + "_whole", level)


## Street-level views of the sidewalks in use: the arrival, a stair, a bus
## queue, a conversation and a shop door, each after a few seconds of life.
func _crowds(hood: Neighborhood) -> void:
	_fresh()
	for map_id: String in hood.maps:
		var level: Level = await _enter(hood.maps[map_id]["scene"], &"car")
		var crowd: PedestrianDirector = level.get_node_or_null(^"World/Pedestrians")
		if crowd == null:
			continue
		var spots: Dictionary[String, Vector2] = {"arrival": level.player.global_position}
		if not crowd.subway.is_empty():
			spots["subway"] = crowd.subway[0] + Vector2(90, 0)
		if not crowd.waits.is_empty():
			spots["busstop"] = crowd.waits[0] + Vector2(140, 0)
		if not crowd.groups.is_empty():
			spots["talking"] = crowd.groups[0] + Vector2(100, 30)
		for i: int in mini(2, crowd.doors.size()):
			spots["door%d" % i] = crowd.doors[i][1] + Vector2(60, 10)
		for spot: String in spots:
			level.player.global_position = spots[spot]
			level.player.reset_physics_interpolation()
			level.field_party.place(spots[spot], [Vector2(-48, 4), Vector2(48, 4), Vector2(-96, 0)])
			level.camera.snap_to_target()
			await _frames(240)
			_save("%s_%s" % [hood.id, spot], get_tree().root.get_texture().get_image())


func _fresh() -> void:
	Slices.start_custom(&"whitestone", [&"player", &"alex", &"tina", &"darius"], &"player")
	GameState.set_flag(NeighborhoodMap.OPENED_FLAG)


func _enter(scene: String, spawn: StringName) -> Level:
	if not ResourceLoader.exists(scene):
		return null
	GameState.set_location(scene, spawn)
	get_tree().change_scene_to_file(scene)
	await _frames(40)
	return get_tree().current_scene as Level


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw


## Renders the whole level into its own viewport, sharing this world.
func _whole(stem: String, level: Level) -> void:
	var bounds: Rect2 = Rect2(level.camera.limit_left, level.camera.limit_top,
			level.camera.limit_right - level.camera.limit_left, level.camera.limit_bottom - level.camera.limit_top)
	if bounds.size.x <= 0 or bounds.size.x > 40000:
		return
	var view := SubViewport.new()
	var shrink: float = minf(1.0, 8192.0 / maxf(bounds.size.x, bounds.size.y))
	view.size = Vector2i(bounds.size * shrink)
	view.world_2d = get_tree().root.world_2d
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.canvas_transform = Transform2D(0.0, Vector2(shrink, shrink), 0.0, -bounds.position * shrink)
	await _frames(4)
	_save(stem, view.get_texture().get_image())
	view.queue_free()


func _save(stem: String, image: Image) -> void:
	image.save_png("%s/%s.png" % [_out, stem])
	print("shot ", stem, " ", image.get_size())
