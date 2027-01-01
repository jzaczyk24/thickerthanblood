extends SceneTree
## The seven boss presentations and the gallery menu, in engine
## (docs/bosses/BOSS_ART.md).
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_bosses.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_bosses_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
