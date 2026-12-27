extends SceneTree
## Check staged deliveries without changing any existing scene or test.
const ROOMS := "res://assets/environment/pt06/"
const SPRITES := "res://assets/sprites/pt06/"
const DOCS := "res://docs/pt06/"
var errors: int = 0

func check(ok: bool, where: String) -> void:
	if not ok:
		push_error(where)
		errors += 1

func _initialize() -> void:
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DOCS+"rooms.json"))
	var count := 0
	var edges := 0
	var in_range := 0
	var sheets := 0
	var cells := 0
	check(rooms.size() == 14,"Room count")
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var back: Texture2D = load(ROOMS+id+"/back.png")
		check(back.get_size() == Vector2(room.canvas[0],room.canvas[1]),id+" background")
		for key: String in ["before","after","contact","measured"]:
			var picture := Image.load_from_file(ProjectSettings.globalize_path(DOCS+id+"/"+key+".png"))
			check(picture.get_size() == Vector2i(640,360),id+" "+key)
		for obj: Dictionary in room.objects:
			var tex: Texture2D = load(ROOMS+id+"/"+obj.id+".png")
			check(tex.get_size() == Vector2(obj.size[0],obj.size[1]),id+" "+obj.id)
			count += 1
		for mark: Dictionary in room.landmarks:
			var fits: bool = mark.px >= mark.limits[0] and mark.px <= mark.limits[1]
			check(fits == (mark.status == "PASS"), id+" "+mark.id)
			var start: float = mark.x if mark.type == "width" else mark.floor
			check(absf(mark.edge-start) == mark.px,id+" "+mark.id+" endpoints")
			edges += 1
			if fits:
				in_range += 1
	for file: String in DirAccess.get_files_at(SPRITES):
		if not file.ends_with(".frames.tres"):
			continue
		sheets += 1
		var resource: SpriteFrames = load(SPRITES+file)
		for anim: StringName in resource.get_animation_names():
			for i: int in resource.get_frame_count(anim):
				var cell := resource.get_frame_texture(anim,i).get_image()
				check(cell.get_size() == Vector2i(48,64) and cell.get_used_rect().has_area(),"%s %s frame %d" % [file,anim,i])
				cells += 1
	check(sheets == 20,"Expected all 20 staged sheets")
	print("%d rooms, %d props, %d/%d edges in range, %d sheets, %d cells, %d errors" % [rooms.size(),count,in_range,edges,sheets,cells,errors])
	quit(1 if errors else 0)
