extends SceneTree
## PT06 layout audition. Draws room-local layers with Godot Image, including
## the actual field animation cells. Never touches GameState or scenes on disk.
## --headless -s tools/pt06/review.gd -- <scratch with actors/> [clips]
const BASE := "res://assets/environment/pt06/"
var cache: Dictionary = {}
var dest: String

func picture(path: String) -> Image:
	if not cache.has(path):
		var im := Image.load_from_file(ProjectSettings.globalize_path(path))
		im.convert(Image.FORMAT_RGBA8)
		cache[path] = im
	return cache[path]

func put(bg: Image, im: Image, x: int, y: int) -> void:
	bg.blend_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(x,y))

func contact(id: String, cell: int) -> Image:
	var im := picture("res://assets/sprites/pt06/" + id + "_contact.png").get_region(Rect2i(48*cell,0,48,64))
	im.resize(60,80,Image.INTERPOLATE_NEAREST)
	return im

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	dest = args[0].trim_suffix("/") + "/"
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pt06/rooms.json"))
	for id: String in rooms:
		if args.size() > 2 and args[2] != id:
			continue
		var room: Dictionary = rooms[id]
		var dir: String = BASE + id + "/"
		var target: String = "res://docs/pt06/" + id + "/"
		DirAccess.make_dir_recursive_absolute(target)
		for i: int in range(-2,90 if args.size() > 1 else 0):
			var use: bool = i >= 36 and i < 54
			var prior: bool = i == -2
			var bg: Image = picture(target + "prior_base.png" if prior else dir + "back.png").duplicate()
			var draws: Array = []
			var cam: Vector2i = Vector2i((bg.get_width()-640)/2,mini(0,(bg.get_height()-360)/2))
			# Preserve the shop comparisons with the previous cast and counter overlap.
			if id in ["bodega", "juniper_valley"] and i < 0:
				continue
			if prior and id == "pizzeria":
				draws.append([148,picture("res://assets/environment/whitestone/interiors/"+id+"/foreground.png"),0,0])
			if not prior:
				for obj: Dictionary in room.objects:
					if not obj.visible and not (use and obj.id in ["drawer_open","top_drawer","drawer"]):
						continue
					draws.append([obj.sort_y, picture(dir+str(obj.id)+".png"),obj.base[0]-obj.pivot[0],obj.base[1]-obj.pivot[1]])
			for c: Array in room.casts:
				var x: int = int(c[1])
				var y: int = int(c[2])
				var sort_y: int = int(c[4])
				if prior:
					if id == "morales_house" and c[0] == "mom": y = 241
					if id == "malba_house": y += 68
					if id == "sergio_room": y += 58
					if id == "alex_room": y += 30
					if id == "bakery" and c[0] == "baker": y = 186
					sort_y = y
				var anim: String = "idle_n_0" if c[3] == "mom_contact:2" else str(c[3]) + "_0"
				if str(c[0]).begins_with("sergio") and i >= 0:
					var path: Array = room.walk
					var pos: float = i/89.0*(path.size()-1)
					var seg: int = mini(floori(pos),path.size()-2)
					var p := Vector2(path[seg][0],path[seg][1])
					var q := Vector2(path[seg+1][0],path[seg+1][1])
					var at := p.lerp(q,pos-seg)
					x = roundi(at.x)
					y = roundi(at.y)
					sort_y = y
					if p == q:
						anim = "idle_n_0"
					if p != q:
						anim = "walk_" + Direction8.name_of(Direction8.to_index(q-p)).to_lower() + "_" + str(floori(i*8.0/15.0)%4)
					if bg.get_height() > 360:
						cam.y = clampi(y-180,0,bg.get_height()-360)
				var art := picture(dest+"actors/%s_%s.png" % [c[0],anim])
				if id == "morales_house" and not prior and c[0] == "mom":
					art = contact("mom",2)
					if i >= 24 and i < 66:
						var step := mini(i-24,66-i)
						x += mini(57,step*5)
						var side := "e" if i < 36 else "w"
						art = contact("mom",1) if use else picture(dest+"actors/mom_walk_%s_%s.png" % [side,(i/2)%4])
				if id == "pizzeria" and use:
					if c[0] == "pizza_counter_guy":
						art = contact("counter_guy",0 if i < 40 else (1 if i < 48 else 2))
						sort_y = 149
						art = art.get_region(Rect2i(0,0,60,58))
						if i >= 40 and i < 48:
							var reach := art.get_region(Rect2i(0,32,60,26))
							reach.resize(60,33,Image.INTERPOLATE_NEAREST)
							art.crop(60,65)
							put(art,reach,0,32)
					if c[0] == "sergio":
						art = contact("sergio",0 if i < 40 else (1 if i < 48 else (2 if i < 51 else 3)))
				draws.append([sort_y,art,x-30,y-80])
			draws.sort_custom(func(l: Array,r: Array) -> bool: return l[0]<r[0])
			for d: Array in draws:
				put(bg,d[1],int(d[2]),int(d[3]))
			var frame := Image.create_empty(640,360,false,Image.FORMAT_RGBA8)
			frame.fill(Color("181520"))
			put(frame,bg,-cam.x,-cam.y)
			if i == 43:
				frame.save_png(target+"contact.png")
			var file: String = dest+"%s_%03d.png" % [id,i] if i>=0 else target+("before.png" if prior else "after.png")
			assert(frame.save_png(file)==OK)
		print("staged ",id)
	quit()
