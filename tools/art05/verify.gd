extends SceneTree

func _initialize() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/art05/manifest.json"))
	var textures := 0
	for style: String in ["party","raised","plaque","track"]:
		var box: StyleBoxTexture = load("res://assets/ui/field/" + style + ".tres")
		assert(box.texture != null and box.texture_margin_left > 0)
	var frames := 0
	assert(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter") == 0)
	for path: String in m.files:
		if not path.begins_with("assets/"):
			continue
		var texture: Texture2D = load("res://" + path)
		assert(texture is Texture2D, path)
		var dims: Array = m.files[path]
		assert(texture.get_width() == dims[0] and texture.get_height() == dims[1], path)
		var im: Image = texture.get_image()
		if path.ends_with("/back.png"):
			assert(im.detect_alpha() == Image.ALPHA_NONE, path)
		if path.contains("/npc/") or path.contains("/townsfolk/"):
			assert(im.get_pixel(0,0).a == 0, path)
		textures += 1
	for id: String in m.actors:
		var anim: SpriteFrames = load("res://assets/characters/townsfolk/" + id + "_frames.tres")
		assert(anim is SpriteFrames, id)
		for key: String in m.actors[id].frames:
			var coords: Array = m.actors[id].frames[key]
			assert(anim.has_animation(key) and anim.get_frame_count(key) == coords.size(), id)
			for i: int in coords.size():
				var im: Image = anim.get_frame_texture(key, i).get_image()
				var box: Rect2i = im.get_used_rect()
				assert(im.get_size() == Vector2i(48,64) and box.end.y == 64 and box.position.x > 0 and box.end.x < 48, id + key + str(box))
				frames += 1
	assert(m.actors.size() == 25)
	print("Checked ", textures, " textures and ", frames, " map frames.")
	quit()
