extends SceneTree
## The neighborhood map at native size, for the art owner: the whole screen,
## the exact crop of the drawn neighborhood, the tile to page transform and a
## mask of ground nobody can walk:
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://tools/capture_map_page.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_map_page_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
