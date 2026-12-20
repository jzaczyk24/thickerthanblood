extends SceneTree
## Rendered Gantry Plaza battlefield (polish pass, 2026-12-20): one screenshot
## per movement, opened straight on it through the finale with dialogue
## skipped. Needs a display (xvfb-run).
##
##   xvfb-run godot --path . -s res://tests/smoke/gantry_smoke.gd -- <output dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/gantry_smoke_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
