extends SceneTree
## Native 640x360 screenshots of the arrival, map, party menu, equipment,
## Phonebook, victory and level-up (friends-and-family playtest). Needs a
## display.
##
##   xvfb-run godot --path . --resolution 640x360 -s res://tests/smoke/menus_gallery.gd -- <output dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/menus_gallery_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
