extends SceneTree
## Rendered contextual interact prompts (polish pass, 2026-12-20): the 1990
## kitchen with nothing targeted, facing the board (keyboard and gamepad),
## and turned away from it. Needs a display.
##
##   xvfb-run godot --path . -s res://tests/smoke/prompt_smoke.gd -- <output dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/prompt_smoke_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
