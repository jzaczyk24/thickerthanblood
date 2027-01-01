extends SceneTree
## The challenge art in engine (docs/bosses/CHALLENGES_ART.md): every bout, the
## gallery's preview of one, and the boxer speaking after the exhibition.
##
##   GALLIUM_DRIVER=softpipe xvfb-run -a godot --fixed-fps 60 --path . \
##       -s res://tools/capture_challenge_art.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_challenge_art_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
