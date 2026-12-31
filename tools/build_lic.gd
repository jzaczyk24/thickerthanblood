extends "res://tools/queens_shop_builder.gd"
## Long Island City field locations. No combat or story triggers at the overlook.
const AREA := "long_island_city"
const CUE := &"eminent_domain"


func _initialize() -> void:
	_shop("vernon_jackson_diner", AREA, CUE, "rooms", 0, 222, 50)
	_shop("tio_pepes", AREA, CUE, "truck", 1, 206, 43)
	_shop("distefano_office", AREA, &"imported_goods", "rooms", 2, 236, 56)
	_shop("lic_works", AREA, CUE, "rooms", 3, 233, 42)
	_overlook()
	quit(0 if _ok else 1)


func _overlook() -> void:
	var size := Vector2i(30, 12)
	_begin("GantryPlaza", ROOM_SCRIPT, size)
	_root.set(&"music_cue", CUE)
	var view := Sprite2D.new()
	view.name = "EastRiver"
	view.texture = load("res://assets/environment/long_island_city/overlook.png")
	view.centered = false
	view.scale = Vector2(960, 384) / view.texture.get_size()
	view.z_index = -2
	Parts.own(_root, _root, view)
	Parts.add_feet(_root, _world, "Railing", Rect2(0, 0, 960, 203))
	Parts.add_feet(_root, _world, "SouthWest", Rect2(0, 370, 448, 14))
	Parts.add_feet(_root, _world, "SouthEast", Rect2(512, 370, 448, 14))
	var arrow := Polygon2D.new()
	arrow.name = "ReturnTo48th"
	arrow.polygon = PackedVector2Array([Vector2(464, 366), Vector2(480, 374), Vector2(496, 366),
			Vector2(496, 372), Vector2(480, 380), Vector2(464, 372)])
	arrow.color = Color("f8cd86")
	arrow.z_index = -1
	Parts.own(_root, _root, arrow)
	Parts.add_door(_root, _world, "ExitDoor", Rect2(448, 372, 64, 12),
			VENUE_DIR + "streets/long_island_city.tscn", &"gantry_plaza")
	Parts.add_spawn(_root, _world, &"entrance", Vector2(480, 328), Vector2.UP)
	_finish_level(size)
	_player.position = Vector2(480, 328)
	_world.get_node(^"Alex").position = Vector2(480, 288)
	_save(VENUE_DIR + "gantry_plaza.tscn")
