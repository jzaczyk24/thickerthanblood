extends SceneTree
## Headless runner for the encounter laboratory (tools/sim/run.sh).
##
##   godot --headless --path . -s res://tools/sim/run_scenario.gd -- <scenario.json> <out dir> [runs]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("usage: -- <scenario.json> <out dir> [runs]")
		quit(2)
		return
	# Loaded now, not preloaded: combat scripts need the autoloads in place.
	var sim: RefCounted = (load("res://tools/sim/encounter_sim.gd") as GDScript).new()
	var scenario: Dictionary = sim.call(&"load_scenario", args[0])
	if scenario.has("error"):
		printerr(scenario["error"])
		quit(1)
		return
	var results: Array[Dictionary] = []
	results.assign(sim.call(&"run", scenario, int(args[2]) if args.size() > 2 else 0))
	var error: Error = sim.call(&"write", scenario, results, args[1])
	if error != OK:
		printerr("could not write %s: %s" % [args[1], error_string(error)])
		quit(1)
		return
	print(sim.call(&"summary", scenario, results))
	print("wrote %s/{runs.csv,runs.json,summary.md}" % args[1])
	quit(0)
