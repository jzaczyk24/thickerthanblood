extends SceneTree
## Command line of the sprite pipeline. Use tools/ttb.sh aseprite <cmd>.
##
##   create [--force]  build each missing .aseprite from its "import_sheet" (needs Aseprite)
##   export            export every source with the Aseprite CLI (needs Aseprite)
##   frames            build .frames.tres and palette variants from the exports
##   validate          check every spec and its exports
## A trailing word limits any of these to specs whose path contains it.

const Pipeline := preload("res://tools/aseprite/sprite_pipeline.gd")
const MAC_PATHS: Array[String] = [
	"/Applications/Aseprite.app/Contents/MacOS/aseprite",
	"Library/Application Support/Steam/steamapps/common/Aseprite/Aseprite.app/Contents/MacOS/aseprite",
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var command: String = args[0] if not args.is_empty() else "validate"
	var force: bool = args.has("--force")
	var only: String = ""
	for arg: String in args.slice(1):
		if not arg.begins_with("--"):
			only = arg
	var aseprite: String = _find_aseprite()
	if command in ["create", "export"] and aseprite.is_empty():
		printerr("Aseprite not found. Set ASEPRITE to its executable.")
		quit(1)
		return
	var failed: int = 0
	var seen: int = 0
	for spec_path: String in Pipeline.find_specs():
		if not only.is_empty() and not only in spec_path:
			continue
		seen += 1
		var spec: Dictionary = Pipeline.read_json(spec_path)
		var problems := PackedStringArray()
		match command:
			"create": problems = _create(aseprite, spec_path, spec, force)
			"export": problems = _export(aseprite, spec_path, spec)
			"frames": problems = _frames(spec)
			"validate": problems = Pipeline.check_spec(spec_path)
			_: problems.append("unknown command " + command)
		print("%s %s %s" % ["FAIL" if problems else "ok  ", command, spec_path])
		for problem: String in problems:
			print("       ", problem)
		failed += 1 if problems else 0
	print("%d sprite specs, %d failed" % [seen, failed])
	quit(1 if failed > 0 else 0)


func _find_aseprite() -> String:
	var from_env: String = OS.get_environment("ASEPRITE")
	if not from_env.is_empty():
		return from_env
	for path: String in MAC_PATHS:
		var full: String = path if path.begins_with("/") else OS.get_environment("HOME").path_join(path)
		if FileAccess.file_exists(full):
			return full
	return ""


func _run(aseprite: String, args: PackedStringArray) -> PackedStringArray:
	var output: Array = []
	var code: int = OS.execute(aseprite, args, output, true)
	return PackedStringArray() if code == 0 else PackedStringArray(["Aseprite exit %d: %s" % [code, "".join(output)]])


func _create(aseprite: String, spec_path: String, spec: Dictionary, force: bool) -> PackedStringArray:
	var source: String = Pipeline.source_path(spec_path, spec)
	if not spec.has("import_sheet") or (FileAccess.file_exists(source) and not force):
		return PackedStringArray()
	var params: Dictionary = {
		"sheet": ProjectSettings.globalize_path(String(spec["import_sheet"])),
		"out": ProjectSettings.globalize_path(source),
		"width": int(spec["cell"][0]),
		"height": int(spec["cell"][1]),
		"walk_ms": roundi(1000.0 / float(spec.get("walk_fps", 8))),
		"idle_ms": roundi(1000.0 / float(spec.get("idle_fps", 5))),
	}
	var args := PackedStringArray(["-b"])
	for key: String in params:
		args.append_array(["--script-param", "%s=%s" % [key, params[key]]])
	args.append_array(["--script", ProjectSettings.globalize_path("res://tools/aseprite/import_sheet.lua")])
	var problems: PackedStringArray = _run(aseprite, args)
	if problems.is_empty() and not FileAccess.file_exists(source):
		problems.append("Aseprite wrote no file")
	return problems


func _export(aseprite: String, spec_path: String, spec: Dictionary) -> PackedStringArray:
	var source: String = Pipeline.source_path(spec_path, spec)
	var base: String = Pipeline.export_base(spec)
	if not FileAccess.file_exists(source):
		return PackedStringArray(["missing " + source])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base.get_base_dir()))
	var args := PackedStringArray(["-b"])
	for layer: String in spec.get("ignore_layers", []):
		args.append_array(["--ignore-layer", layer])
	args.append_array([
		ProjectSettings.globalize_path(source),
		"--sheet", ProjectSettings.globalize_path(base + ".png"),
		"--sheet-type", "rows",
		"--sheet-columns", str(int(spec.get("columns", 5))),
		"--data", ProjectSettings.globalize_path(base + ".json"),
		"--format", "json-array",
		"--list-tags",
	])
	var problems: PackedStringArray = _run(aseprite, args)
	if not problems.is_empty():
		return problems
	var lock := FileAccess.open(base + ".lock.json", FileAccess.WRITE)
	lock.store_string(JSON.stringify({
		"source_sha256": FileAccess.get_sha256(source),
		"sheet_sha256": FileAccess.get_sha256(base + ".png"),
	}, "\t") + "\n")
	lock.close()
	return Pipeline.check_spec(spec_path)


func _frames(spec: Dictionary) -> PackedStringArray:
	var base: String = Pipeline.export_base(spec)
	var data: Dictionary = Pipeline.read_json(base + ".json")
	if data.is_empty() or not ResourceLoader.exists(base + ".png"):
		return PackedStringArray(["export first, then tools/ttb.sh import"])
	var err: Error = ResourceSaver.save(Pipeline.build_frames(data, load(base + ".png")), base + ".frames.tres")
	var variants: Dictionary = spec.get("recolors", {})
	for variant: String in variants:
		var sheet := Image.load_from_file(ProjectSettings.globalize_path(base + ".png"))
		var saved: Error = Pipeline.recolor(sheet, variants[variant]).save_png(
				ProjectSettings.globalize_path("%s_%s.png" % [base, variant]))
		err = saved if err == OK else err
	return PackedStringArray() if err == OK else PackedStringArray([error_string(err)])
