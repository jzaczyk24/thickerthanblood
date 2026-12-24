class_name WalkableGround
extends RefCounted
## The cells of a neighborhood a player can reach on foot, in shared tiles,
## read from the blockouts the street scenes are built from. For the map
## mask and its tests; props and people are ignored.


static func cells(hood: Neighborhood) -> Dictionary[Vector2i, bool]:
	var free: Dictionary[Vector2i, bool] = {}
	var start := Vector2i.ZERO
	for map_id: String in hood.maps:
		var path: String = "res://tools/data/%s_blockout.json" % hood.maps[map_id]["blockout"]
		var blockout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var origin: Vector2i = hood.maps[map_id]["origin"]
		var size: Vector2i = hood.maps[map_id]["size"]
		for y: int in size.y:
			for x: int in size.x:
				free[origin + Vector2i(x, y)] = true
		for solid: Array in blockout["solids"]:
			free.erase(origin + Vector2i(int(solid[0]), int(solid[1])))
		if map_id == String(hood.arrival().get("map", "")):
			var spawn: Array = blockout["player_spawn"]
			start = origin + Vector2i(int(spawn[0]), int(spawn[1])) / int(Neighborhood.TILE)
	var reached: Dictionary[Vector2i, bool] = {}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		if reached.has(at) or not free.has(at):
			continue
		reached[at] = true
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(at + way)
	return reached
