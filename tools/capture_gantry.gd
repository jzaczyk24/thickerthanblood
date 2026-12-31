extends SceneTree
## Gantry Plaza screenshots (GP01): every screen at every hour with all four,
## the point of no return, the three movements and the storyboard.
##
##   xvfb-run -a godot --path . -s res://tools/capture_gantry.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_gantry_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
