extends "res://tools/build_whitestone.gd"
## Shared walk-in room shell. Dimensions and collision limits are in game pixels.
const VENUE_DIR := "res://src/levels/queens/"


func _shop(id: String, area: String, cue: StringName, atlas: String, tile: int,
		counter: float, side: float) -> void:
	var size := Vector2i(12, 12)
	_begin(id.to_pascal_case(), ROOM_SCRIPT, size)
	_root.set(&"music_cue", cue)
	Parts.add_room_surround(_root, id, Vector2(size * TILE))
	var art := Sprite2D.new()
	art.name = "DiningRoom"
	art.texture = load("res://assets/environment/%s/%s.png" % [area, atlas])
	art.region_enabled = true
	var cell := art.texture.get_size() / 2.0
	art.region_rect = Rect2(Vector2(tile % 2, tile / 2) * cell, cell).grow(-4)
	art.scale = Vector2(384, 384) / art.region_rect.size
	art.position = Vector2(192, 192)
	art.z_index = -1
	Parts.own(_root, _root, art)
	Parts.add_feet(_root, _world, "Counter", Rect2(0, 0, 384, counter))
	Parts.add_feet(_root, _world, "LeftSeats", Rect2(0, counter, side, 384 - counter))
	Parts.add_feet(_root, _world, "RightSeats", Rect2(384 - side, counter, side, 384 - counter))
	Parts.add_feet(_root, _world, "LeftWall", Rect2(0, 370, 160, 14))
	Parts.add_feet(_root, _world, "RightWall", Rect2(224, 370, 160, 14))
	var mat := Polygon2D.new()
	mat.name = "ExitMat"
	mat.polygon = PackedVector2Array([Vector2(160, 368), Vector2(224, 368), Vector2(224, 384), Vector2(160, 384)])
	mat.color = Color("652638")
	mat.z_index = -1
	Parts.own(_root, _root, mat)
	Parts.add_door(_root, _world, "ExitDoor", Rect2(160, 372, 64, 12), VENUE_DIR + "streets/" + area + ".tscn", StringName(id))
	Parts.add_spawn(_root, _world, &"entrance", Vector2(192, 330), Vector2.UP)
	_finish_level(size)
	_player.position = Vector2(192, 330)
	_world.get_node(^"Alex").position = Vector2(192, 290)
	_save(VENUE_DIR + id + ".tscn")
