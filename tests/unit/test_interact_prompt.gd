extends TestCase
## The contextual interact prompt that replaced the floating prop labels
## (polish pass, 2026-12-20): shown only for the thing a press would use.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")

var player: Player
var prompt: InteractPrompt


func before_each() -> void:
	player = PlayerScene.instantiate()
	player.position = Vector2(320, 200)
	scratch.add_child(player)
	prompt = InteractPrompt.new()
	prompt.player = player
	scratch.add_child(prompt)
	await tree.physics_frame


func _add_prop(offset: Vector2, verb: String = "") -> Interactable:
	var area := Interactable.new()
	area.prompt_verb = verb
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 12)
	shape.shape = box
	area.add_child(shape)
	area.position = player.position + Vector2(0, -4) + offset
	scratch.add_child(area)
	await tree.physics_frame
	return area


func test_hidden_with_nothing_in_reach() -> void:
	prompt.refresh()
	assert_true(not (prompt.is_showing()))


func test_shows_for_the_faced_object_and_names_the_key() -> void:
	await _add_prop(Vector2(0, 16))
	player.facing = Vector2.DOWN
	prompt.using_gamepad = false
	prompt.refresh()
	assert_true(prompt.is_showing(), "facing it, in reach")
	assert_eq(prompt.get_text(), "E Check", "keyboard key + default verb")


func test_gamepad_shows_the_face_button() -> void:
	await _add_prop(Vector2(0, 16))
	prompt.using_gamepad = true
	prompt.refresh()
	assert_true(prompt.glyph() in InteractPrompt.PAD_GLYPHS.values(), "a pad glyph")
	assert_true(prompt.glyph() != "E", "not the key")


func test_device_follows_last_input() -> void:
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	prompt._input(pad)
	assert_true(prompt.using_gamepad)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	prompt._input(key)
	assert_true(not (prompt.using_gamepad))


func test_disappears_when_he_turns_away() -> void:
	await _add_prop(Vector2(0, 16))
	player.facing = Vector2.DOWN
	prompt.refresh()
	assert_true(prompt.is_showing())
	player.facing = Vector2.UP
	prompt.refresh()
	assert_true(not (prompt.is_showing()), "not targeted any more")


func test_disappears_out_of_reach() -> void:
	var area: Interactable = await _add_prop(Vector2(0, 16))
	prompt.refresh()
	assert_true(prompt.is_showing())
	area.position.y += Player.INTERACT_REACH + 20.0
	await tree.physics_frame
	prompt.refresh()
	assert_true(not (prompt.is_showing()))


func test_point_blank_shows_like_the_button_works() -> void:
	await _add_prop(Vector2(0, 0))
	player.facing = Vector2.UP
	prompt.refresh()
	assert_true(prompt.is_showing(), "standing on it counts, as Interact does")
	assert_eq(prompt.target, player.find_interact_target())


func test_hidden_for_disabled_targets() -> void:
	var area: Interactable = await _add_prop(Vector2(0, 16))
	area.enabled = false
	prompt.refresh()
	assert_true(not (prompt.is_showing()), "a press would do nothing")


func test_hidden_while_controls_are_locked() -> void:
	await _add_prop(Vector2(0, 16))
	player.lock_controls(&"dialogue")
	prompt.refresh()
	assert_true(not (prompt.is_showing()), "dialogue, menus and cutscenes hide it")
	player.unlock_controls(&"dialogue")
	prompt.refresh()
	assert_true(prompt.is_showing())


func test_verb_override_and_npc_talk() -> void:
	await _add_prop(Vector2(0, 16), "Push")
	prompt.refresh()
	assert_true(prompt.get_text().ends_with("Push"))
	var npc: Npc = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate()
	scratch.add_child(npc)
	assert_eq((npc.get_node(^"%Interactable") as Interactable).get_prompt_verb(), "Talk")


func test_prompt_stays_on_screen_and_off_sergio() -> void:
	# An object just south of him: the prompt over it would sit on his body.
	await _add_prop(Vector2(0, 14))
	player.facing = Vector2.DOWN
	prompt.refresh()
	var panel: Control = prompt.get_node(^"Prompt")
	var rect := Rect2(panel.position, panel.get_combined_minimum_size())
	var to_screen: Transform2D = player.get_viewport().get_canvas_transform()
	var body := Rect2(to_screen * (player.global_position + InteractPrompt.PLAYER_BODY.position), InteractPrompt.PLAYER_BODY.size)
	assert_true(not (rect.intersects(body)), "moved above his head")
	var screen: Rect2 = player.get_viewport().get_visible_rect()
	assert_true(screen.encloses(rect), "on screen")


func test_story_props_wear_no_label_in_play() -> void:
	var prop: Node2D = (load("res://src/world/props/placeholder_block.tscn") as PackedScene).instantiate()
	prop.set_script(load("res://src/world/props/story_prop.gd"))
	prop.set(&"label_text", "COFFEE")
	prop.set(&"interactive", true)
	scratch.add_child(prop)
	var label: Label = prop.get_node(^"DebugLabel")
	assert_true(not (label.visible), "no floating label")
	assert_true(label.is_in_group(&"debug_only"), "F3 still shows it to reviewers")
	assert_eq(label.text, "COFFEE", "text kept for reviewers and tests")
	var anchor: Vector2 = (prop as StoryProp).interactable.get_prompt_anchor()
	assert_eq(anchor, prop.global_position + Vector2(0, -(prop as StoryProp).size.y), "prompt sits on the drawn top")
