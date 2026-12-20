extends SceneTree
## Writes Viktor Volkov's decision traces (ADR 0023, docs/VOLKOV_MIND.md) for
## a few ways of playing the Gantry fight, plus timing. Not part of the unit
## suite. Same seed, same play: same trace (timings aside).
##
##   godot --headless --path . -s res://tests/smoke/volkov_traces.gd -- <output dir>
##
## Default output dir: res://docs/volkov_traces.


func _initialize() -> void:
	# Loaded at run time: -s scripts compile before autoloads exist.
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/smoke/volkov_traces_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
