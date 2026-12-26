extends SceneTree
## Isolated walkable scale stage, no story, music or save writes.
## godot --path . -s tools/pt06/walk.gd -- pizzeria
## Left/right bracket cycles rooms. Space compares the previous painting.
const PATH := "res://assets/environment/pt06/"
var rooms: Dictionary
var ids: Array
var index := 0
var level: Node2D
var prior: Sprite2D
var art: Node2D
var player: CharacterBody2D
var failures := 0

func _initialize() -> void:
	rooms = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pt06/rooms.json"))
	ids = rooms.keys()
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		index = maxi(0,ids.find(args[0]))
	_start.call_deferred()

func _start() -> void:
	if DisplayServer.get_name() != "headless":
		stage()
		return
	for i: int in ids.size():
		index = i
		stage()
		await physics_frame
		await physics_frame
		var route: Array = rooms[ids[index]].walk
		var clear := true
		for j: int in range(1,route.size()):
			var a := Vector2(route[j-1][0],route[j-1][1])
			var b := Vector2(route[j][0],route[j][1])
			var contact := KinematicCollision2D.new()
			if player.test_move(Transform2D(0,level.to_global(a)),b-a,contact,0.08,true):
				print(ids[i]," segment ",j," ",a," -> ",b," blocked at ",contact.get_position())
				clear = false
		if not clear:
			failures += 1
		var sprite: AnimatedSprite2D = player.get_node("Sprite")
		assert(sprite.global_scale == Vector2(1.25,1.25))
		assert(sprite.offset == Vector2(0,-32))
		print(ids[i]," ",sprite.animation," ",sprite.global_scale," route ",clear)
	level.free()
	root.get_node("MusicManager").call("stop",0.0)
	await create_timer(0.25).timeout
	quit(1 if failures else 0)

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo() or not is_instance_valid(prior):
		return
	match (e as InputEventKey).keycode:
		KEY_SPACE:
			prior.visible = not prior.visible
			for n: Node in art.get_children():
				if n is Sprite2D:
					n.visible = not prior.visible
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			index = posmod(index + (1 if (e as InputEventKey).keycode == KEY_BRACKETRIGHT else -1),ids.size())
			stage.call_deferred()
		KEY_ESCAPE:
			quit()

func block(r: Array) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(r[2],r[3])
	shape.shape = rect
	body.position = Vector2(r[0],r[1])+rect.size*0.5
	body.add_child(shape)
	level.add_child(body)

func stage() -> void:
	if is_instance_valid(level):
		level.free()
	var id: String = ids[index]
	var info: Dictionary = rooms[id]
	var path := PATH+id+"/"
	level = Node2D.new()
	level.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(level)
	var w: int = info.canvas[0]
	var h: int = info.canvas[1]
	level.position = Vector2(maxi(0,(640-w)/2),maxi(0,(360-h)/2))
	var back := Sprite2D.new()
	back.centered = false
	back.texture = load(path+"back.png")
	level.add_child(back)
	prior = Sprite2D.new()
	prior.centered = false
	prior.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://docs/pt06/"+id+"/prior_base.png")))
	prior.visible = false
	level.add_child(prior)
	art = Node2D.new()
	art.y_sort_enabled = true
	level.add_child(art)
	for r: Array in info.get("solids",[]):
		block(r)
	for r: Array in [[-24,0,24,h],[w,0,24,h],[0,h,w,24],[0,-24,w,24]]:
		block(r)
	if w < 640 or id == "pizzeria":
		block([0,0,w,96])
		block([0,96,32,h-96])
		block([w-32,96,32,h-96])
	for prop: Dictionary in info.objects:
		if not prop.visible:
			continue
		var obj := Sprite2D.new()
		obj.name = prop.id
		obj.texture = load(path+str(prop.id)+".png")
		obj.centered = false
		obj.position = Vector2(prop.base[0],prop.sort_y)
		obj.offset = Vector2(-prop.pivot[0],prop.base[1]-prop.sort_y-prop.pivot[1])
		art.add_child(obj)
		if prop.footprint.size() == 4:
			block(prop.footprint)
	for actor: Array in info.casts:
		var key: String = actor[0]
		var dir := "prologue"
		if key in ["alex","sergio"]:
			dir = key
		elif key in ["pizza_counter_guy","bodega_clerk"]:
			dir = "townsfolk"
		var frames: SpriteFrames = load("res://assets/sprites/pt06/juniper_counter.frames.tres") if key == "juniper_counter" else load("res://assets/characters/%s/%s_frames.tres" % [dir,key])
		if key.begins_with("sergio"):
			player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate()
			var ps: AnimatedSprite2D = player.get_node("Sprite")
			ps.sprite_frames = frames
			player.position = Vector2(info.walk[0][0],info.walk[0][1])
			art.add_child(player)
			if h > 360:
				var cam := Camera2D.new()
				cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
				cam.limit_left = 0
				cam.limit_right = 640
				cam.limit_top = 0
				cam.limit_bottom = h
				player.add_child(cam)
		else:
			var npc := DirectionalSprite.new()
			npc.sprite_frames = frames
			npc.offset = Vector2(0,-32)
			npc.position = Vector2(actor[1],actor[2])
			art.add_child(npc)
			if actor[3] == "mom_contact:2":
				npc.sprite_frames = load("res://assets/sprites/pt06/mom_contact.frames.tres")
				npc.play(&"pose_dishes")
				npc.pause()
				npc.frame = 2
			else:
				npc.play(actor[3])
	DisplayServer.window_set_title("PT06 | "+id+" | [ ] room | Space compare")
