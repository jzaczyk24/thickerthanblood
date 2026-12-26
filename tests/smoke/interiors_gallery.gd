extends SceneTree
## Native 640x360 screenshots of every playable interior, with Sergio at the
## arrival spot and beside the furniture (friends-and-family playtest).
## Needs a display.
##
##   xvfb-run godot --path . -s res://tests/smoke/interiors_gallery.gd -- <output dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/interiors_gallery_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
