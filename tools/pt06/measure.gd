extends SceneTree
## Export the actual character cells at field scale for the PT06 review rig.
## Run with --headless -s tools/pt06/measure.gd -- <directory>
func _initialize() -> void:
	var dest: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	var measurements: Dictionary = {}
	for id: String in ["sergio","alex","sergio_1990","alex_1990","mom","dad","ettore_1990","ettore_2002","baker","pizza_counter_guy","mrs_russo","driveway_old_man","bodega_clerk","seller","lou","juniper_counter"]:
		var dir: String = id if id in ["sergio","alex"] else "prologue"
		if id in ["pizza_counter_guy","mrs_russo","driveway_old_man","bodega_clerk"]:
			dir = "townsfolk"
		var frames: SpriteFrames = load("res://assets/sprites/pt06/juniper_counter.frames.tres") if id == "juniper_counter" else load("res://assets/characters/%s/%s_frames.tres" % [dir,id])
		var sprite := DirectionalSprite.new()
		sprite.sprite_frames = frames
		sprite.offset = Vector2(0, -32)
		sprite._ready()
		assert(sprite.scale == Vector2(1.25,1.25))
		measurements[id] = {}
		for anim: StringName in frames.get_animation_names():
			for i: int in frames.get_frame_count(anim):
				var cell: Texture2D = frames.get_frame_texture(anim,i)
				var im: Image = cell.get_image()
				var h: int = im.get_used_rect().size.y
				var label: String = "%s_%d" % [anim,i]
				im.resize(roundi(im.get_width()*sprite.scale.x),roundi(im.get_height()*sprite.scale.y),Image.INTERPOLATE_NEAREST)
				measurements[id][label] = [h,im.get_used_rect().size.y,cell.resource_path]
				im.save_png(dest.path_join("%s_%s.png" % [id,label]))
		print(id, " ", measurements[id].get("idle_s_0"))
		sprite.free()
	var out := FileAccess.open(dest.path_join("actors.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(measurements,"\t"))
	quit()
