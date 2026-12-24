extends Node
## See tools/capture_map_page.gd.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameState.reset()
	GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
	var hood: Neighborhood = Neighborhood.for_level(STREET)
	for place: Dictionary in hood.places:
		GameState.set_flag(NeighborhoodMap.found_flag(place["id"]))
	GameState.set_location(STREET, &"arrival")
	get_tree().change_scene_to_file(STREET)
	for i: int in 40:
		await get_tree().physics_frame
	var level: Level = get_tree().current_scene as Level
	level.neighborhood_map.open()
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screen: Image = get_tree().root.get_texture().get_image()
	var page: NeighborhoodMapPage = level.neighborhood_map.get_node(^"Page") as NeighborhoodMapPage
	var bounds: Rect2 = hood.bounds()
	var exact := Rect2(page.to_page(bounds.position), bounds.size * (page.to_page(Vector2.ONE) - page.to_page(Vector2.ZERO)))
	var crop := Rect2i(Vector2i(exact.position.floor()), Vector2i(exact.end.ceil() - exact.position.floor()))
	screen.save_png(out + "/map_page.png")
	screen.get_region(crop).save_png(out + "/map_crop.png")
	_mask(hood, page, crop).save_png(out + "/map_mask.png")
	var scale_: float = page.to_page(Vector2.RIGHT).x - page.to_page(Vector2.ZERO).x
	var origin: Vector2 = page.to_page(Vector2.ZERO)
	var file := FileAccess.open(out + "/transform.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"screen": [screen.get_width(), screen.get_height()],
		"tile_metres": 2.0,
		"page_from_tile": {"scale": scale_, "offset": [origin.x, origin.y],
			"formula": "page = offset + tile * scale; north is up"},
		"bounds_tiles": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y],
		"bounds_page_exact": [exact.position.x, exact.position.y, exact.size.x, exact.size.y],
		"crop_page": [crop.position.x, crop.position.y, crop.size.x, crop.size.y],
		"crop_from_tile": {"scale": scale_, "offset": [origin.x - crop.position.x, origin.y - crop.position.y]},
		"mask": "map_mask.png, same size as map_crop.png: white = nobody can walk there, black = walkable",
	}, "  "))
	file.close()
	print("wrote ", out, " crop ", crop, " scale ", scale_, " offset ", origin)
	get_tree().quit()


## Walkable is every cell of the maps' blockouts reachable on foot from the
## arrival point; street furniture is ignored.
func _mask(hood: Neighborhood, page: NeighborhoodMapPage, crop: Rect2i) -> Image:
	var open: Dictionary[Vector2i, bool] = WalkableGround.cells(hood)
	var mask := Image.create_empty(crop.size.x, crop.size.y, false, Image.FORMAT_L8)
	var origin: Vector2 = page.to_page(Vector2.ZERO)
	var scale_: float = page.to_page(Vector2.RIGHT).x - origin.x
	for y: int in crop.size.y:
		for x: int in crop.size.x:
			var tile: Vector2 = (Vector2(crop.position) + Vector2(x + 0.5, y + 0.5) - origin) / scale_
			mask.set_pixel(x, y, Color.BLACK if open.has(Vector2i(tile.floor())) else Color.WHITE)
	return mask
