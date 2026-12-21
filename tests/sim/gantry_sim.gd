extends SceneTree
## Gantry Plaza balance simulation (docs/GANTRY_BALANCE.md): plays the
## finale with each GantryPolicy over the same seeds (paired), through the
## real Battle rules and Volkov's mind, and writes a report.
##
##   godot --headless --path . -s res://tests/sim/gantry_sim.gd -- <out dir> [seeds] [policies] [label]
##
## seeds: how many paired seeds (default 500). policies: comma-separated
## names (default basic,aggressive,competent,coordinated,optimized).
## Writes <out>/gantry_<label>.txt and <out>/gantry_<label>.json.
## Report-only: it changes nothing in the game.


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var driver: Node = (load("res://tests/sim/gantry_sim_driver.gd") as GDScript).new() as Node
	root.add_child(driver)
