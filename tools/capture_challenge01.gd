extends SceneTree
## Challenge 01 in engine (docs/bosses/CHALLENGE_01.md): the eight bouts, the
## gallery's preview of one, and the boxer speaking after the exhibition.
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_challenge01.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_challenge01_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
