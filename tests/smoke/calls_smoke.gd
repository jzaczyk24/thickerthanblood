extends SceneTree
## Alex's calls mid-playback in the real battle screen: request, words,
## arrival and impact for the finished calls, and every other contact's
## impact. Needs a display (xvfb-run).
##
##   xvfb-run godot --rendering-driver opengl3 --path . -s res://tests/smoke/calls_smoke.gd -- <output dir> [contact ids]


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/calls_smoke_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
