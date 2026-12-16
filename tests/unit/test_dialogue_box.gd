extends TestCase
## Task 8: the dialogue box UI and the movement lock.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const BoxScene: PackedScene = preload("res://src/ui/dialogue_box.tscn")
const PIZZERIA: PackedScene = preload("res://src/levels/pizzeria/pizzeria.tscn")

const SCRIPT_TEXT: String = """
== start
A: First line.
B: Second line.
~ do wave
* Yes -> yes
* No -> no
== yes
A: Said yes.
== no
A: Said no.
"""

var player: Player
var box: DialogueBox
var events: Array[StringName] = []
var closed_count: int = 0


func before_each() -> void:
	player = PlayerScene.instantiate()
	scratch.add_child(player)
	box = BoxScene.instantiate()
	box.player = player
	box.reveal_speed = 0.0
	scratch.add_child(box)
	events.clear()
	closed_count = 0
	box.event_raised.connect(func(event_name: StringName) -> void: events.append(event_name))
	box.closed.connect(func() -> void: closed_count += 1)
	await tree.physics_frame


func after_each() -> void:
	GameState.reset()


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func _text() -> String:
	return (box.get_node("%Text") as Label).text


func _speaker() -> String:
	return (box.get_node("%Speaker") as Label).text


func _open() -> void:
	box.play(DialogueScript.parse(SCRIPT_TEXT))
	await physics_frames(2)


func test_opens_on_first_line() -> void:
	await _open()
	assert_true(box.visible, "visible")
	assert_true(box.is_open(), "open")
	assert_eq(_speaker(), "A")
	assert_eq(_text(), "First line.")


func test_player_cannot_move_while_open() -> void:
	await _open()
	Input.action_press(&"move_right")
	await physics_frames(10)
	assert_eq(player.velocity, Vector2.ZERO, "locked")
	assert_eq(player.position, Vector2.ZERO, "didn't move")


func test_interact_advances_and_menu_picks() -> void:
	await _open()
	await _press(&"interact")
	assert_eq(_text(), "Second line.")
	await _press(&"interact")
	assert_eq(events, [&"wave"] as Array[StringName], "event passed on")
	assert_true(box.is_choosing(), "menu open")
	assert_eq(box.get_selected(), 0)
	await _press(&"move_down")
	assert_eq(box.get_selected(), 1, "moved down")
	await _press(&"move_down")
	assert_eq(box.get_selected(), 0, "wraps around")
	await _press(&"move_up")
	assert_eq(box.get_selected(), 1, "wraps up")
	await _press(&"interact")
	assert_eq(_text(), "Said no.")
	await _press(&"interact")
	assert_true(not box.is_open(), "closed")
	assert_true(not box.visible, "hidden")
	assert_eq(closed_count, 1)


func test_controls_come_back_after_closing() -> void:
	box.play(DialogueScript.parse("== start\nA: Only line.\n"))
	await physics_frames(2)
	await _press(&"interact")
	assert_true(not box.is_open(), "closed")
	assert_true(player.controls_enabled, "controls restored")
	Input.action_press(&"move_right")
	await physics_frames(5)
	assert_true(player.position.x > 0.0, "moves again")


func test_closing_press_does_not_interact_again() -> void:
	var area := Interactable.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 24)
	shape.shape = rect
	area.add_child(shape)
	area.position = Vector2(0, 16)
	scratch.add_child(area)
	var hits: Array[int] = [0]
	area.interacted.connect(func(_by: Node2D) -> void: hits[0] += 1)
	box.play(DialogueScript.parse("== start\nA: Only line.\n"))
	await physics_frames(2)
	await _press(&"interact")
	assert_eq(hits[0], 0, "no interaction from the closing press")


func test_opening_press_is_not_read_twice() -> void:
	Input.action_press(&"interact")
	box.play(DialogueScript.parse(SCRIPT_TEXT))
	await tree.physics_frame
	Input.action_release(&"interact")
	await physics_frames(2)
	assert_eq(_text(), "First line.", "still on the first line")


func test_text_reveals_then_advances() -> void:
	box.reveal_speed = 10.0
	await _open()
	var label: Label = box.get_node("%Text")
	assert_true(box.is_revealing(), "revealing")
	await _press(&"interact")
	assert_eq(label.visible_ratio, 1.0, "first press shows the whole line")
	assert_eq(_text(), "First line.", "same line")
	await _press(&"interact")
	assert_eq(_text(), "Second line.", "second press advances")


func test_invalid_script_does_not_open() -> void:
	box.play(DialogueScript.parse("no section"))
	assert_true(not box.is_open(), "refused")
	assert_true(player.controls_enabled, "controls untouched")


func test_levels_have_a_wired_dialogue_box() -> void:
	var level: Level = PIZZERIA.instantiate()
	scratch.add_child(level)
	assert_true(level.dialogue_box != null, "pizzeria has a dialogue box")
	assert_eq(level.dialogue_box.player, level.player, "wired to the player")


func test_tap_released_before_the_box_runs_is_not_read_twice() -> void:
	# A quick tap: let go in the same physics frame the box opens, before the
	# box's own physics step, while the press still counts as "just pressed".
	Input.action_press(&"interact")
	await tree.physics_frame
	Input.action_release(&"interact")
	box.play(DialogueScript.parse(SCRIPT_TEXT))
	await physics_frames(3)
	assert_eq(_text(), "First line.", "still on the first line")
