extends SceneTree
## Screenshot evidence of representative Whitestone scenes (ADR 0031):
##
##   xvfb-run -a godot --path . -s res://tools/capture_whitestone.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_whitestone_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
