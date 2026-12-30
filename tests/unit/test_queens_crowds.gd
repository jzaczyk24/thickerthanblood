extends TestCase

const Director := preload("res://src/world/pedestrians/pedestrian_director.gd")


func test_local_casts_cover_all_directions_and_roles() -> void:
	var seen: Dictionary[String, bool] = {}
	for area: String in ["astoria", "jackson_heights", "jamaica", "lic"]:
		var crowd := Director.new()
		crowd.neighborhood = area
		tree.root.add_child(crowd)
		assert_eq(crowd._frames.size(), 12, area)
		assert_eq(crowd._looks.size(), 11)
		assert_true(not crowd._looks.has(crowd._delivery))
		assert_eq(crowd._waiting.size(), 6)
		assert_eq(crowd._chatting.size(), 6)
		for look: String in crowd._waiting + crowd._chatting:
			assert_true(crowd._looks.has(look), look)
		for look: String in crowd._frames:
			var frames: SpriteFrames = crowd._frames[look]
			assert_true(not seen.has(frames.resource_path))
			seen[frames.resource_path] = true
			var modes := ["walk", "idle"]
			if look in crowd._waiting:
				modes.append("wait")
			if look in crowd._chatting:
				modes.append("chat")
			for index: int in Direction8.COUNT:
				for mode: String in modes:
					var tag := StringName(mode + "_" + Direction8.name_of(index).to_lower())
					assert_eq(frames.get_frame_count(tag), 8 if mode == "walk" else 4, look)
					assert_true(frames.get_animation_loop(tag), look)
					for frame: int in frames.get_frame_count(tag):
						assert_eq(frames.get_frame_texture(tag, frame).get_size(), Vector2(48, 64))
		crowd.free()
	assert_eq(seen.size(), 48)
