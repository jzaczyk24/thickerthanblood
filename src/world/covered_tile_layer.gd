@tool
class_name CoveredTileLayer
extends TileMapLayer
## A solid tile layer whose art can be hidden where hand-drawn decoration
## covers it, such as a building's artwork. Hidden cells keep their tiles and
## collision; only their drawing is turned off.

## Cell rectangles whose tile art is hidden (collision stays).
@export var covered_rects: Array[Rect2i] = []:
	set(value):
		covered_rects = value
		notify_runtime_tile_data_update()


func is_covered(coords: Vector2i) -> bool:
	for rect: Rect2i in covered_rects:
		if rect.has_point(coords):
			return true
	return false


func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	return is_covered(coords)


func _tile_data_runtime_update(_coords: Vector2i, tile_data: TileData) -> void:
	tile_data.modulate = Color(1.0, 1.0, 1.0, 0.0)
