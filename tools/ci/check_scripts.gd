extends SceneTree
## Loads every GDScript in the project so CI catches parse and type errors quickly.
## Neither `--import` nor the test runner exits non-zero for a script that won't compile.
##
##   godot --headless --path . -s res://tools/ci/check_scripts.gd

const ROOTS: Array[String] = ["res://src", "res://tests", "res://tools"]


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var paths: PackedStringArray = PackedStringArray()
	for root_dir: String in ROOTS:
		_collect(root_dir, paths)
	var failed: PackedStringArray = PackedStringArray()
	for path: String in paths:
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			failed.append(path)
	for path: String in failed:
		print("FAIL ", path)
	print("%d scripts checked, %d failed" % [paths.size(), failed.size()])
	quit(1 if failed.size() > 0 or paths.is_empty() else 0)


func _collect(dir: String, into: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			into.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(sub), into)
