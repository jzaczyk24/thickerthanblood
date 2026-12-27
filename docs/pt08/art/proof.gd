extends "res://tests/smoke/scale_capture_driver.gd"
## Native software proof. Replays visible texture layers only. Excludes shaders, HUD, polygons.
func _shot(shot_name: String) -> void:
	await get_tree().process_frame
	var level := get_tree().current_scene
	var layers := []
	var canvas := Image.create_empty(640, 360, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("181520"))
	for n in level.find_children("*", "Node2D", true, false):
		if n.get_parent() is MirrorReflection: continue
		if not n.is_visible_in_tree() or not (n is Sprite2D or n is AnimatedSprite2D): continue
		var tex: Texture2D
		if n is Sprite2D: tex = n.texture
		elif n.sprite_frames and n.sprite_frames.has_animation(n.animation):
			tex = n.sprite_frames.get_frame_texture(n.animation, n.frame)
		if not tex: continue
		var t: Transform2D = n.get_global_transform_with_canvas()
		var point: Vector2 = t * (n.offset - (tex.get_size() / 2 if n.centered else Vector2.ZERO))
		var p: Node = n
		var z := 0
		var y := -1000.0
		while p is Node2D:
			z += p.z_index
			if p.get_parent().name == &"World": y = p.global_position.y
			p = p.get_parent()
		layers.append([z * 10000 + y, tex, point, t.get_scale(), n.flip_h])
	layers.sort_custom(func(a: Array,b: Array) -> bool: return a[0] < b[0])
	for layer: Array in layers:
		var im: Image = layer[1].get_image()
		if not im: continue
		im.convert(Image.FORMAT_RGBA8)
		if layer[4]: im.flip_x()
		var size := Vector2i((Vector2(im.get_size()) * layer[3]).round())
		if size.x < 1 or size.y < 1: continue
		im.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
		canvas.blend_rect(im, Rect2i(Vector2i.ZERO, size), Vector2i(layer[2].round()))
	canvas.save_png(_out.path_join(shot_name + ".png"))


func _room(id: String, room: Dictionary) -> void:
	await super._room(id, room)
	get_tree().root.get_node(^"MusicManager").call(&"stop", 0.0)
	await get_tree().create_timer(0.2).timeout
