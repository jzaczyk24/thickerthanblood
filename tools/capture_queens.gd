extends SceneTree
## Screenshots of every neighborhood outside Whitestone (ADR 0038):
##
##   xvfb-run -a godot --path . -s res://tools/capture_queens.gd -- <dir>


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	# Loaded at run time: it uses autoloads, which -s scripts compile before.
	var driver: Node = (load("res://tools/capture_queens_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
