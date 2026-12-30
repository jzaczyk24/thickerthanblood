extends SceneTree
## Whole-map and doorway screenshots for a graphical review, four walking:
##
##   xvfb-run -a godot --path . -s res://tools/capture_review.gd -- <dir> [neighborhood ...]


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_review_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
