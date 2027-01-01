extends SceneTree
## Transit 02 review shots: every plate of every ride insert with its UI, the
## far end of a few real rides, and the DEV preview page.
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_transit.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	root.add_child((load("res://tools/capture_transit_driver.gd") as GDScript).new() as Node)
