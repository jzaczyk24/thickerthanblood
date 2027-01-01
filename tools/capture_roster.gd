extends SceneTree
## Every fight with drawn enemies, played in engine, with the sprites checked
## each frame and a shot kept the first time each pose shows.
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_roster.gd -- <dir> [only]


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_roster_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
