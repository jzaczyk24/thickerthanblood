extends SceneTree
## Rendered scale proof for each room in tools/data/scale/landmarks.json
## (Playtest 06, docs/production/scale.md): the same standing places every
## time, a clean frame and an annotated one at 640 x 360 (and the clean one at
## 2x), and a table of what was actually measured. Needs a display (xvfb-run).
##
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 \
##       -s res://tests/smoke/scale_capture.gd -- <output dir> [room ...]
##
## Exits 1 if an actor's height differs by more than one pixel between rooms.


func _initialize() -> void:
	# Loaded at run time: -s scripts compile before autoloads exist.
	_start.call_deferred()


func _start() -> void:
	root.add_child((load("res://tests/smoke/scale_capture_driver.gd") as GDScript).new() as Node)
