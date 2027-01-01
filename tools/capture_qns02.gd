extends SceneTree
## QNS02 review shots of the four polished neighborhoods: street spots
## (entrances, bus poles, upper storeys) and every counter and cast room.
##
##   xvfb-run -a godot --path . -s res://tools/capture_qns02.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	root.add_child((load("res://tools/capture_qns02_driver.gd") as GDScript).new() as Node)
