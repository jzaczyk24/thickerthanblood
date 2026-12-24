extends SceneTree
## The numbers in docs/LEVELING.md, from the live data: the curve, everyone's
## stats by level, and what levels do to damage and turn frequency.
##
##   godot --headless --path . -s res://tests/sim/leveling_sim.gd


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: RefCounted = (load("res://tests/sim/leveling_sim_driver.gd") as GDScript).new() as RefCounted
	driver.call(&"run")
	quit()
