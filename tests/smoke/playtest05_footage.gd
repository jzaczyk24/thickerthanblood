extends SceneTree
## Playtest 05 footage: the first loop played on a gamepad at normal speed, from
## the clean 2002 arrival (prologue skipped) to Continue. Record with Godot's
## movie writer, on a throwaway profile:
##
##   XDG_DATA_HOME=/tmp/p05/data xvfb-run -s "-screen 0 1280x720x24" godot \
##       --rendering-driver opengl3 --path . --fixed-fps 30 --write-movie /tmp/p05/raw.avi \
##       -s res://tests/smoke/playtest05_footage.gd
##
## It prints "MARK <frame> <label>" lines; walk_start/walk_end pairs are the
## dead walking an edit can trim. It overwrites the profile's save.


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/playtest05_footage_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
