extends TestCase
## No scene or resource points at a file that isn't there.

const ROOTS: Array[String] = ["res://data", "res://src", "res://assets"]


func _files(dir: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_files(dir.path_join(sub), out)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in ["tres", "tscn"]:
			out.append(dir.path_join(file))


func test_every_dependency_of_every_scene_and_resource_exists() -> void:
	var files := PackedStringArray()
	for root_dir: String in ROOTS:
		_files(root_dir, files)
	assert_true(files.size() > 100, "found the project's resources")
	var missing := PackedStringArray()
	for path: String in files:
		for dependency: String in ResourceLoader.get_dependencies(path):
			# "uid://x::Type::res://path", or a plain path.
			var parts: PackedStringArray = dependency.split("::")
			var target: String = parts[parts.size() - 1]
			if not ResourceLoader.exists(target):
				missing.append("%s -> %s" % [path, target])
	assert_eq(Array(missing), [])
