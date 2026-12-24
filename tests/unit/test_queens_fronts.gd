extends TestCase


func test_street_fronts_and_steel_spans() -> void:
	var demo := preload("res://src/review/queens_walk.tscn").instantiate()
	scratch.add_child(demo)
	var seen := 0
	for i: int in demo.STOPS.size():
		demo.show_stop(i)
		await tree.physics_frame
		await tree.physics_frame
		var actor: Player = demo.world.get_node("Player")
		for piece: Node2D in demo.world.get_children():
			if piece == actor:
				continue
			seen += 1
			var art: Sprite2D = piece.get_node("Art")
			assert_true(art.position.y == -art.texture.get_height(), "art meets ground")
			var start := Transform2D(0, piece.global_position + Vector2(0, 32))
			var span := piece.name in [&"lic_gantry", &"elevated_bay"]
			assert_true(actor.test_move(start, Vector2(0, -54)) != span, str(piece.name))
			for base: CollisionShape2D in piece.get_node("Body").get_children():
				start.origin.x = base.global_position.x
				assert_true(actor.test_move(start, Vector2(0, -54)), "solid foot")
			for marker: Node in piece.get_children():
				if marker is Marker2D and marker.name.begins_with("Return"):
					start.origin = marker.global_position
					assert_true(not actor.test_move(start, Vector2.DOWN * 8), "clear exit")
					assert_true(actor.test_move(start, Vector2.UP * 54), "door meets wall")
	assert_true(seen == 16, "all pieces inspected")
