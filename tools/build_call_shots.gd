extends SceneTree
## Writes data/kits/calls/<contact>.tres (CallShot) from the finished calls
## in the art manifest, docs/art05/manifest.json ("backup"). Rerun it when
## the art owner adds a contact to "backup.seq": nothing else changes.
##
##   godot --headless --path . -s res://tools/build_call_shots.gd

const MANIFEST: String = "res://docs/art05/manifest.json"


func _initialize() -> void:
	var shot_script: GDScript = load("res://src/combat/calls/call_shot.gd")
	var out: String = shot_script.get_script_constant_map()["DATA"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var backup: Dictionary = manifest["backup"]
	var failed: bool = false
	for id: String in backup["seq"]:
		var seq: Dictionary = backup["seq"][id]
		var shot: Resource = shot_script.new()
		var pivots: Dictionary[StringName, Vector2] = {}
		var frames: Array[Dictionary] = []
		for frame: Dictionary in seq["frames"]:
			var ops: Array[Dictionary] = []
			for op: Dictionary in frame["ops"]:
				var key := StringName(op["key"] as String)
				pivots[key] = _vec(backup["pivots"][op["key"]])
				ops.append({"key": key, "anchor": StringName(op["anchor"] as String), "offset": _vec(op["offset"])})
			var event: Variant = frame["event"]
			frames.append({"ms": int(frame["ms"] as float), "ops": ops,
					"event": StringName(event as String) if event != null else &"",
					"target_offset": _vec(frame.get("previewTargetOffset", [0, 0]))})
		shot.set(&"id", StringName(id))
		shot.set(&"frames", frames)
		shot.set(&"short", PackedInt32Array(seq["short"] as Array))
		shot.set(&"pivots", pivots)
		if not shot.call(&"is_sound"):
			printerr("%s: needs one connected, one later impact and an empty clear frame, short list included" % id)
			failed = true
			continue
		var path: String = out + id + ".tres"
		if ResourceSaver.save(shot, path) != OK:
			printerr("can't write " + path)
			failed = true
	print("call shots written")
	quit(1 if failed else 0)


func _vec(pair: Array) -> Vector2:
	return Vector2(pair[0] as float, pair[1] as float)
