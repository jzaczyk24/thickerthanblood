extends TestCase
## Nothing a player can reach in the playtest slice (the prologue, Whitestone
## and what the menus list) shows a placeholder prefix or a developer note.
## Out of scope: comments, debug-only labels, developer-menu content, the
## Gantry finale and the Queens dialogue (the drive there is closed in
## exported builds, see [member WhitestoneStreet.queens_open]).

const UNREACHABLE_DIALOGUE: Array[String] = ["queens_", "gantry_", "memory_"]
const UNREACHABLE_DATA: Array[String] = ["/bosses/", "/dev/"]
const UNREACHABLE_SCENES: Array[String] = ["/queens/", "/test_street/", "/gantry/", "/fathers_hands"]

var _marker := RegEx.create_from_string("PLACEHOLDER|\\bTODO\\b|\\bTBD\\b|\\bFIXME\\b|\\bWIP\\b")


func test_dialogue_and_hints() -> void:
	var found := PackedStringArray()
	for path: String in _files("res://data/dialogue", "txt"):
		if UNREACHABLE_DIALOGUE.any(func(p: String) -> bool: return path.get_file().begins_with(p)):
			continue
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if not line.strip_edges().begins_with("#") and _marker.search(line) != null:
				found.append("%s: %s" % [path.get_file(), line])
	assert_eq(found, PackedStringArray())


func test_names_descriptions_and_objectives() -> void:
	var found := PackedStringArray()
	var quoted := RegEx.create_from_string("\"[^\"]*\"")
	for path: String in _files("res://data", "tres"):
		if UNREACHABLE_DATA.any(func(p: String) -> bool: return path.contains(p)):
			continue
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			for hit: RegExMatch in quoted.search_all(line):
				if _marker.search(hit.get_string()) != null:
					found.append("%s: %s" % [path, hit.get_string()])
	assert_eq(found, PackedStringArray())


func test_scene_text() -> void:
	var found := PackedStringArray()
	for path: String in _files("res://src/levels", "tscn"):
		if UNREACHABLE_SCENES.any(func(p: String) -> bool: return path.contains(p)):
			continue
		var debug_node: bool = false
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("[node"):
				debug_node = line.contains("debug_only") or line.contains("name=\"Debug")
			# label_text only ever fills a hidden debug label.
			elif not debug_node and not line.begins_with("label_text") and _marker.search(line) != null:
				found.append("%s: %s" % [path, line])
	assert_eq(found, PackedStringArray())


func test_script_strings() -> void:
	var found := PackedStringArray()
	var quoted := RegEx.create_from_string("\"[^\"]*\"")
	# Code that strips or hides a marker, and labels for the debug overlay.
	var handling: Array[String] = ["begins_with(\"PLACEHOLDER", "trim_prefix(\"PLACEHOLDER", "label_text ="]
	for path: String in _files("res://src", "gd"):
		if path.contains("/debug/") or path.contains("/review/"):
			continue
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#") or handling.any(func(h: String) -> bool: return line.contains(h)):
				continue
			for hit: RegExMatch in quoted.search_all(line):
				if _marker.search(hit.get_string()) != null:
					found.append("%s: %s" % [path, line.strip_edges()])
	assert_eq(found, PackedStringArray())


func _files(dir: String, extension: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub), extension))
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == extension:
			out.append(dir.path_join(file))
	return out
