extends TestCase
## Dialogic timelines (.dtl) through the same [DialogueBox] as James's scripts.

const SAMPLE: String = "res://tests/fixtures/dialogic_sample.dtl"

var box: DialogueBox
var events: Array[StringName] = []
var closed: int = 0


func before_each() -> void:
	events.clear()
	closed = 0
	box = load("res://src/ui/dialogue_box.tscn").instantiate()
	scratch.add_child(box)
	box.event_raised.connect(func(event_name: StringName) -> void: events.append(event_name))
	box.closed.connect(func() -> void: closed += 1)


func after_each() -> void:
	tree.root.get_node(^"GameState").call(&"clear_flag", &"test_dialogic_seen")


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await tree.process_frame
	await tree.process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _wait(0.4)


func test_a_missing_timeline_is_reported() -> void:
	assert_true(not DialogueScript.load_file("res://tests/fixtures/none.dtl").is_valid())


func test_a_timeline_plays_to_the_end() -> void:
	box.play(DialogueScript.load_file(SAMPLE))
	assert_true(box.is_open(), "open")
	await _wait(1.0)
	var layout: Node = Dialogic.Styles.get_layout_node()
	assert_true(layout != null, "our layout is up")
	if layout == null:
		return
	assert_eq(str(layout.name), "DialogicLayout_ThickerThanBlood")
	assert_eq((layout.find_child("Speaker", true, false) as Label).text, "Sergio")
	assert_eq((layout.find_child("Text", true, false) as RichTextLabel).text, "PLACEHOLDER first line.")
	assert_true((layout.find_child("Portrait", true, false) as TextureRect).texture != null, "portrait")
	await _press(&"interact")
	var choices: Array[Node] = tree.get_nodes_in_group(&"dialogic_choice_button").filter(
		func(node: Node) -> bool: return (node as Button).visible)
	assert_eq(choices.size(), 2, "choices")
	await _press(&"interact")
	await _wait(0.5)
	assert_eq(events, [&"open_shop"] as Array[StringName], "signal event")
	assert_eq(closed, 1, "closed once")
	assert_true(not box.is_open(), "shut")
	assert_true(tree.root.get_node(^"GameState").call(&"get_flag", &"test_dialogic_seen"), "flag")
