extends SceneTree
## Review shots of the Stag Lodge, the EMS station and the Flushing club.
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_venues.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	root.add_child((load("res://tools/capture_venues_driver.gd") as GDScript).new() as Node)
