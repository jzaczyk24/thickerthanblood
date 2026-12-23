extends SceneTree
## Minimal headless test runner, so the project needs no test addon.
##
##   godot --headless --path . -s res://tests/run_tests.gd
##   godot --headless --path . -s res://tests/run_tests.gd -- prologue   (one file)
##
## Runs every tests/unit/test_*.gd. Exits with code 1 if any test fails.

const TEST_DIR: String = "res://tests/unit/"


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var passed: int = 0
	var failed: int = 0
	var files: PackedStringArray = DirAccess.get_files_at(TEST_DIR)
	files.sort()
	# Optional: only files whose name contains this, e.g. `-- prologue`.
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	# And a second one for test names, e.g. `-- prologue come_up`.
	var only_test: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for file: String in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")) or (not only.is_empty() and not only in file):
			continue
		var script: GDScript = load(TEST_DIR + file)
		print("\n", file)
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_") or (not only_test.is_empty() and not only_test in method_name):
				continue
			var case: TestCase = script.new()
			case.tree = self
			case.scratch = Node2D.new()
			root.add_child(case.scratch)
			await case.before_each()
			await case.call(method_name)
			await case.after_each()
			case.scratch.free()
			_release_all_actions()
			# Static, so it would carry one test's gamepad into the next.
			load("res://src/ui/interact_prompt.gd").set(&"using_gamepad", false)
			var failures: PackedStringArray = case.get_failures()
			if failures.is_empty():
				passed += 1
				print("  PASS ", method_name)
			else:
				failed += 1
				print("  FAIL ", method_name)
				for message: String in failures:
					print("       ", message)
	print("\n%d passed, %d failed" % [passed, failed])
	# Stop the music autoload and give the audio thread a moment to let go
	# of its streams, so quitting doesn't report them as leaked.
	var music: Node = root.get_node_or_null(^"MusicManager")
	if music != null:
		music.call(&"stop", 0.0)
		await create_timer(0.2).timeout
	quit(1 if failed > 0 else 0)


func _release_all_actions() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
