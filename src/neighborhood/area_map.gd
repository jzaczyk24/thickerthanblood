class_name AreaMap
extends NeighborhoodMap
## The map button where there is no street table ([MapAreas]): the same
## buttons, holds and paper as [NeighborhoodMap], showing only where this is.
## No streets, no markers, no corner tag, and it leaves the Whitestone map's
## first-time hint alone.


func setup_area(for_level: Level) -> void:
	level = for_level


func area() -> String:
	return MapAreas.area_of(level.scene_file_path)


func place() -> String:
	return MapAreas.place_of(level.scene_file_path)


func _make_page() -> NeighborhoodMapPage:
	return AreaMapPage.new()


func _mark_opened() -> void:
	pass


func _process(_delta: float) -> void:
	if _open:
		_page.queue_redraw()


func _notice_places() -> void:
	pass
