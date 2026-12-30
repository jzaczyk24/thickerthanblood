extends "res://tools/build_whitestone.gd"
## Build Astoria interiors before running build_queens_streets.gd.
const VENUE_DIR := "res://src/levels/queens/"
const SHOPS := ["jupiter_diner", "taverna_athena", "prague_hall", "astoria_cafe"]


func _initialize() -> void:
	for i: int in SHOPS.size():
		_shop(SHOPS[i], i)
	quit(0 if _ok else 1)


func _shop(id: String, i: int) -> void:
	var size := Vector2i(12, 12)
	_begin(id.to_pascal_case(), ROOM_SCRIPT, size)
	_root.set(&"music_cue", &"last_stop_on_the_n")
	Parts.add_room_surround(_root, id, Vector2(size * TILE))
	var art := Sprite2D.new()
	art.name = "DiningRoom"
	art.texture = load("res://assets/environment/astoria/rooms.png")
	art.region_enabled = true
	art.region_rect = Rect2(4 + (i % 2) * 627, 4 + (i / 2) * 627, 619, 619)
	art.scale = Vector2.ONE * 384.0 / 619.0
	art.position = Vector2(192, 192)
	art.z_index = -1
	Parts.own(_root, _root, art)
	var counter: float = [178.0, 180.0, 190.0, 188.0][i]
	var side: float = [44.0, 42.0, 56.0, 42.0][i]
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
	Parts.add_door(_root, _world, "ExitDoor", Rect2(160, 372, 64, 12), VENUE_DIR + "streets/astoria.tscn", StringName(id))
	Parts.add_spawn(_root, _world, &"entrance", Vector2(192, 330), Vector2.UP)
	_finish_level(size)
	_player.position = Vector2(192, 330)
	_world.get_node(^"Alex").position = Vector2(192, 290)
	_save(VENUE_DIR + id + ".tscn")
