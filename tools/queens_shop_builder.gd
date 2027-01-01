extends "res://tools/build_whitestone.gd"
## Shared walk-in room shell. Dimensions and collision limits are in game pixels.
const VENUE_DIR := "res://src/levels/queens/"
const SHOP_DATA: String = "res://tools/data/queens_shops.json"
const QUEENS_CAST: String = "res://assets/characters/queens/%s_frames.tres"
const COUNTER_SCRIPT: String = "res://src/levels/queens/queens_counter_room.gd"


func _shop(id: String, area: String, cue: StringName, atlas: String, tile: int,
		counter: float, side: float) -> void:
	var texture: Texture2D = load("res://assets/environment/%s/%s.png" % [area, atlas])
	var cell := texture.get_size() / Vector2(2, 1 if atlas == "truck" else 2)
	# Keep the entrance aligned to two full tiles and preserve the painted aspect.
	var size := Vector2i(2 * roundi(6.0 * cell.aspect()), 12)
	var width: int = size.x * TILE
	var center: int = width / 2
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHOP_DATA))
	var spec: Dictionary = all.get(id, {})
	_begin(id.to_pascal_case(), ROOM_SCRIPT if spec.is_empty() else COUNTER_SCRIPT, size)
	if not spec.is_empty():
		_root.set(&"shop", _stock(id, spec))
		_root.set(&"staff_frames", load(QUEENS_CAST % id))
		_root.set(&"staff_at", Vector2(spec["x"], spec["top"]))
		_root.set(&"counter_y", counter)
	_root.set(&"music_cue", cue)
	Parts.add_room_surround(_root, id, Vector2(size * TILE))
	var art := Sprite2D.new()
	art.name = "DiningRoom"
	art.texture = texture
	art.region_enabled = true
	art.region_rect = Rect2(Vector2(tile % 2, tile / 2) * cell, cell).grow(-4)
	art.scale = Vector2(width, 384) / art.region_rect.size
	art.position = Vector2(center, 192)
	art.z_index = -1
	Parts.own(_root, _root, art)
	Parts.add_feet(_root, _world, "Counter", Rect2(0, 0, width, counter))
	Parts.add_feet(_root, _world, "LeftSeats", Rect2(0, counter, side, 384 - counter))
	Parts.add_feet(_root, _world, "RightSeats", Rect2(width - side, counter, side, 384 - counter))
	Parts.add_feet(_root, _world, "LeftWall", Rect2(0, 370, center - 32, 14))
	Parts.add_feet(_root, _world, "RightWall", Rect2(center + 32, 370, center - 32, 14))
	var mat := Polygon2D.new()
	mat.name = "ExitMat"
	mat.polygon = PackedVector2Array([Vector2(center - 32, 368), Vector2(center + 32, 368), Vector2(center + 32, 384), Vector2(center - 32, 384)])
	mat.color = Color("652638")
	mat.z_index = -1
	Parts.own(_root, _root, mat)
	Parts.add_door(_root, _world, "ExitDoor", Rect2(center - 32, 372, 64, 12), VENUE_DIR + "streets/" + area + ".tscn", StringName(id))
	Parts.add_spawn(_root, _world, &"entrance", Vector2(center, 330), Vector2.UP)
	_finish_level(size)
	_player.position = Vector2(center, 330)
	_world.get_node(^"Alex").position = Vector2(center, 290)
	_save(VENUE_DIR + id + ".tscn")


## An existing shop table, or a short list of existing items, under this
## room's own name.
func _stock(id: String, spec: Dictionary) -> Resource:
	var shop: Resource = load("res://src/items/shop_data.gd").new()
	if spec.has("catalog"):
		shop = load("res://data/shops/%s.tres" % spec["catalog"]).duplicate()
	else:
		for item: String in spec["items"]:
			shop.stock.append(load("res://data/items/%s.tres" % item))
	shop.id = StringName(id)
	shop.display_name = spec["name"]
	return shop
