extends SceneTree
## Checks every neighborhood table and the scenes it names (ADR 0031):
##
##   godot --headless --path . -s res://tools/validate_world.gd
##
## Exit code 1 if anything is wrong. See [WorldValidator] for what it checks.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded at run time: scenes use autoloads, which -s scripts compile before.
	var script: GDScript = load("res://src/neighborhood/world_validator.gd")
	var found: int = 0
	for file: String in DirAccess.get_files_at("res://data/neighborhoods/"):
		if not file.ends_with(".tres"):
			continue
		var validator: Object = script.new(self)
		var problems: PackedStringArray = await validator.call(&"validate", load("res://data/neighborhoods/" + file))
		print("%s: %d problems" % [file.get_basename(), problems.size()])
		for problem: String in problems:
			print("  ", problem)
		found += problems.size()
	quit(1 if found > 0 else 0)
