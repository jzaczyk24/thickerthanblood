extends TestCase
## The painted shop interiors (art 05, Playtest 05 section 6): props stand on
## the footprints that stay solid, and everyone behind them can still be
## talked to.

const ROOMS: Dictionary[String, String] = {
	"clothing_shop": "res://src/levels/clothing_shop/clothing_shop.tscn",
	"pizzeria": "res://src/levels/pizzeria/pizzeria.tscn",
	"bodega": "res://src/levels/bodega/bodega.tscn",
	"deli": "res://src/levels/whitestone/deli.tscn",
	"barber_shop": "res://src/levels/whitestone/barber_shop.tscn",
	"electronics_shop": "res://src/levels/whitestone/electronics_shop.tscn",
}
const CLERKS: Dictionary[String, String] = {
	"clothing_shop": "Clerk", "pizzeria": "CounterGuy", "bodega": "Clerk",
	"deli": "Counter", "barber_shop": "Barber", "electronics_shop": "Clerk",
}


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func test_every_prop_stands_on_a_solid_footprint_and_nothing_is_drawn_twice() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/art05/manifest.json"))
	var scaled: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pt06/rooms.json"))
	for room: String in ROOMS:
		var level: Node = (load(ROOMS[room]) as PackedScene).instantiate()
		scratch.add_child(level)
		var back: Sprite2D = level.get_node(^"RoomArt")
		assert_eq(back.texture.get_size(), _vec(manifest["rooms"][room]["size"]), room)
		assert_eq(back.position, Vector2.ZERO)
		assert_true(not (level.get_node(^"Shell") as CanvasItem).visible, "%s: shell hidden" % room)
		var blocks: Array[Node] = level.get_node(^"World").get_children().filter(
				func(n: Node) -> bool: return n is PlaceholderBlock)
		for block: PlaceholderBlock in blocks:
			assert_true(not block.visible, "%s/%s drawn twice" % [room, block.name])
		# All shops now use measured bases, including clothing.
		var size_table: Array = scaled[room]["objects"]
		for prop: Dictionary in size_table:
			var at: Vector2 = _vec(prop["base"])
			var pivot: Vector2 = _vec(prop["pivot"])
			if prop.has("sort_y"):
				pivot.y += float(prop["sort_y"]) - at.y
				at.y = float(prop["sort_y"])
			var art: StreetProp = null
			for node: Node in level.get_node(^"World").get_children():
				if node is StreetProp and (node as StreetProp).position == at:
					art = node
			assert_true(art != null, "%s: no prop at %s" % [room, at])
			if art != null:
				assert_eq(Vector2(art.base), pivot, "%s: %s" % [room, prop["id"]])
			if (prop["footprint"] as Array).is_empty():
				continue
			var print_rect := Rect2(prop["footprint"][0], prop["footprint"][1], prop["footprint"][2], prop["footprint"][3])
			var solid: bool = false
			for block: PlaceholderBlock in blocks:
				var collision: CollisionShape2D = block.get_node(^"Collision")
				var size: Vector2 = (collision.shape as RectangleShape2D).size
				if Rect2(block.position + collision.position - size / 2.0, size) == print_rect and not collision.disabled:
					solid = true
			# A piece with no block of its own stands on bare feet.
			for feet: Node in level.get_node(^"World").get_children():
				if feet is StaticBody2D and feet.has_node(^"Shape"):
					var shape: CollisionShape2D = feet.get_node(^"Shape")
					if shape.shape is RectangleShape2D and Rect2((feet as Node2D).position + shape.position - shape.shape.get_rect().size / 2.0, shape.shape.get_rect().size) == print_rect:
						solid = true
			assert_true(solid, "%s: footprint %s not solid" % [room, print_rect])
		level.free()


## Walking up to whoever serves, from the middle of the floor, is close enough
## to talk.
func test_everyone_behind_the_art_can_still_be_talked_to() -> void:
	for room: String in ROOMS:
		GameState.reset()
		tree.change_scene_to_file(ROOMS[room])
		for i: int in 180:
			await tree.process_frame
			if tree.current_scene != null and tree.current_scene.scene_file_path == ROOMS[room]:
				break
		await physics_frames(3)
		var level: Level = tree.current_scene as Level
		var clerk: Npc = level.get_node("World/" + CLERKS[room])
		level.player.global_position = clerk.global_position + Vector2(0, 90)
		level.player.reset_physics_interpolation()
		Input.action_press(&"move_up")
		await physics_frames(90)
		Input.action_release(&"move_up")
		await physics_frames(3)
		Input.action_press(&"interact")
		await physics_frames(3)
		Input.action_release(&"interact")
		await physics_frames(3)
		assert_true(level.dialogue_box.is_open(), "%s: stopped at %s, clerk at %s" % [room,
				level.player.global_position, clerk.global_position])
		level.free()
		tree.current_scene = null


func _vec(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func test_full_court_press_counter_and_sightline() -> void:
	var room: Node = (load(ROOMS["clothing_shop"]) as PackedScene).instantiate()
	scratch.add_child(room)
	var clerk: Npc = room.get_node(^"World/Clerk")
	var counter: StreetProp = room.get_node(^"World/CounterArt")
	assert_eq(clerk.shop.display_name, "Full Court Press")
	var frame: Texture2D = clerk.frames.get_frame_texture(&"idle_s", 0)
	var height: float = frame.get_image().get_used_rect().size.y * MapScale.CHARACTER
	var back_edge: float = counter.position.y - counter.base.y + 37
	assert_true(back_edge - (clerk.position.y - height) >= 48, "face and shoulders above worktop")
	room.free()
