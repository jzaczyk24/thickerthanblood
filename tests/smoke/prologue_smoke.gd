extends SceneTree
## Rendered playthrough of the 1990 prologue: New Game to 150th Street 2002,
## through the real scenes and dialogue (tests/support/prologue_walkthrough.gd),
## saving a screenshot at each beat, the transcript, and both kitchens
## (1990 evening, 2002) from the same camera. Needs a display (xvfb-run).
##
##   xvfb-run godot --path . -s res://tests/smoke/prologue_smoke.gd -- <output dir> [wait]
##
## The optional second argument plays the other branch (wait in the car,
## socks first, leave the tape, follow Alex).


func _initialize() -> void:
	# Loaded at run time: -s scripts compile before autoloads exist.
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/prologue_smoke_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
