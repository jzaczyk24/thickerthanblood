extends TestCase
## Task 7: the plain-text dialogue format, its parser and the runner.

const DIALOGUE_DIR: String = "res://data/dialogue/"

const SAMPLE: String = """
# comment
== start
NARRATOR: Hello.
A line with no speaker.
[if met] -> again
~ set met
~ set count = 3
~ do wave
* Option one -> one
* [if count = 3] Option two -> two
* [if not met] Hidden -> END

== again
NARRATOR: Again.
-> END

== one
ONE: Picked one.
~ clear met

== two
TWO: Picked two.
-> END
"""

var state: GameStateNode
var lines: Array[Array] = []
var menus: Array[PackedStringArray] = []
var events: Array[StringName] = []
var finished: int = 0


func before_each() -> void:
	state = GameStateNode.new()
	scratch.add_child(state)
	lines.clear()
	menus.clear()
	events.clear()
	finished = 0


func _runner(text: String) -> DialogueRunner:
	var dialogue: DialogueScript = DialogueScript.parse(text, "sample")
	assert_true(dialogue.is_valid(), "parses: %s" % "; ".join(dialogue.errors))
	var runner := DialogueRunner.new(dialogue, state)
	runner.line_shown.connect(func(speaker: String, text_shown: String) -> void: lines.append([speaker, text_shown]))
	runner.choices_shown.connect(func(options: PackedStringArray) -> void: menus.append(options))
	runner.event_raised.connect(func(event_name: StringName) -> void: events.append(event_name))
	runner.finished.connect(func() -> void: finished += 1)
	return runner


func test_parses_sections_and_steps() -> void:
	var dialogue: DialogueScript = DialogueScript.parse(SAMPLE)
	assert_true(dialogue.is_valid(), "valid")
	assert_eq(dialogue.sections.keys(), [&"start", &"again", &"one", &"two"] as Array[StringName])
	# start: 2 lines, goto, set, set, do, one menu of three options
	assert_eq(dialogue.sections[&"start"].size(), 7, "steps in start")
	assert_eq((dialogue.sections[&"start"][6]["options"] as Array).size(), 3, "options merged into one menu")


func test_first_branch_lines_flags_event_and_menu() -> void:
	var runner: DialogueRunner = _runner(SAMPLE)
	runner.start()
	assert_eq(lines, [["NARRATOR", "Hello."]] as Array[Array])
	runner.advance()
	assert_eq(lines[1], ["", "A line with no speaker."])
	runner.advance()
	assert_true(state.is_flag_set(&"met"), "set met")
	assert_eq(state.get_flag(&"count"), 3, "set count")
	assert_eq(events, [&"wave"] as Array[StringName])
	assert_eq(menus, [PackedStringArray(["Option one", "Option two"])] as Array[PackedStringArray], "hidden option filtered out")
	assert_true(runner.is_waiting_for_choice(), "waiting")
	runner.advance()
	assert_eq(lines.size(), 2, "advance does nothing while a menu is open")


func test_choice_one_then_falls_off_the_end() -> void:
	var runner: DialogueRunner = _runner(SAMPLE)
	runner.start()
	runner.advance()
	runner.advance()
	runner.choose(0)
	assert_eq(lines[-1], ["ONE", "Picked one."])
	runner.advance()
	assert_true(not state.is_flag_set(&"met"), "cleared met")
	assert_eq(finished, 1, "end of section ends the conversation")
	assert_true(not runner.is_running())


func test_choice_two_jumps_to_end() -> void:
	var runner: DialogueRunner = _runner(SAMPLE)
	runner.start()
	runner.advance()
	runner.advance()
	runner.choose(1)
	assert_eq(lines[-1], ["TWO", "Picked two."])
	runner.advance()
	assert_eq(finished, 1)


func test_condition_takes_other_branch_on_second_visit() -> void:
	state.set_flag(&"met")
	var runner: DialogueRunner = _runner(SAMPLE)
	runner.start()
	runner.advance()
	runner.advance()
	assert_eq(lines[-1], ["NARRATOR", "Again."])
	runner.advance()
	assert_eq(finished, 1)
	assert_eq(events.size(), 0, "skipped the rest of start")


func test_out_of_range_choice_is_ignored() -> void:
	var runner: DialogueRunner = _runner(SAMPLE)
	runner.start()
	runner.advance()
	runner.advance()
	runner.choose(5)
	assert_true(runner.is_waiting_for_choice(), "still waiting")


func test_errors_name_the_line() -> void:
	var dialogue: DialogueScript = DialogueScript.parse("Hello\n== start\n-> nowhere\n* no target\n~ dance\n== start\n", "bad.txt")
	assert_eq(dialogue.errors.size(), 5, "errors: %s" % "; ".join(dialogue.errors))
	assert_true(dialogue.errors[0].begins_with("bad.txt:1:"), "outside a section")
	var joined: String = "\n".join(dialogue.errors)
	assert_true("bad.txt:3: jumps to section 'nowhere'" in joined, "missing target")
	assert_true("bad.txt:4:" in joined, "choice without target")
	assert_true("bad.txt:5: unknown command" in joined, "bad command")
	assert_true("bad.txt:6: section 'start' is defined twice" in joined, "duplicate section")


func test_windows_line_endings() -> void:
	var dialogue: DialogueScript = DialogueScript.parse("== start\r\nA: one\r\n-> END\r\n")
	assert_true(dialogue.is_valid(), "valid")
	assert_eq(dialogue.sections[&"start"][0]["text"], "one")


func test_every_dialogue_file_is_valid() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(DIALOGUE_DIR)
	var count: int = 0
	var read: Array[StringName] = []
	var written: Array[StringName] = []
	for file: String in files:
		if not file.ends_with(".txt"):
			continue
		count += 1
		var dialogue: DialogueScript = DialogueScript.load_file(DIALOGUE_DIR + file)
		assert_true(dialogue.is_valid(), "\n".join(dialogue.errors))
		assert_true(dialogue.sections.has(DialogueScript.START), "%s has == start" % file)
		read.append_array(dialogue.get_flags_read())
		written.append_array(dialogue.get_flags_set())
	assert_true(count > 0, "found dialogue files")
	for flag: StringName in read:
		# Some flags only code sets (quest stages, item checks): WorldEvents lists them.
		assert_true(written.has(flag) or WorldEvents.is_code_flag(flag), "flag %s is read but never set" % flag)


func test_pizzeria_counter_placeholder_plays_to_the_shop() -> void:
	var dialogue: DialogueScript = DialogueScript.load_file(DIALOGUE_DIR + "pizzeria_counter.txt")
	var runner := DialogueRunner.new(dialogue, state)
	runner.event_raised.connect(func(event_name: StringName) -> void: events.append(event_name))
	runner.start()
	runner.advance()
	runner.advance()
	assert_true(runner.is_waiting_for_choice(), "menu")
	runner.choose(0)
	assert_eq(events, [&"open_shop"] as Array[StringName])
	assert_true(not runner.is_running(), "conversation over")
	assert_true(state.is_flag_set(&"sub_pizzeria_met"), "first visit remembered")
