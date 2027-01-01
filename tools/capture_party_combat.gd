extends SceneTree
## All four party members fighting, both ways round and at Gantry
## (docs/PARTY_COMBAT_02.md).
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_party_combat.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	root.add_child((load("res://tools/capture_party_combat_driver.gd") as GDScript).new() as Node)
