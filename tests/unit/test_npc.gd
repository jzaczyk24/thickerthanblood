extends TestCase
## Task 9: NPCs, and the counter guy in the pizzeria.

const NpcScene: PackedScene = preload("res://src/actors/npc/npc.tscn")
const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const BoxScene: PackedScene = preload("res://src/ui/dialogue_box.tscn")
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const COUNTER_DIALOGUE: String = "res://data/dialogue/pizzeria_counter.txt"


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func _text(box: DialogueBox) -> String:
	return (box.get_node("%Text") as Label).text


func test_npc_blocks_the_player() -> void:
	var npc: Npc = NpcScene.instantiate()
	npc.position = Vector2(0, -60)
	scratch.add_child(npc)
	var player: Player = PlayerScene.instantiate()
	scratch.add_child(player)
	await tree.physics_frame
	Input.action_press(&"move_up")
	await physics_frames(60)
	# Feet circles: player's top at y - 18, NPC's bottom at -60 + 2.
	assert_almost_eq(player.position.y, -60.0 + 2.0 + 18.0, 1.5, "stopped at the NPC")


func test_interacting_starts_dialogue_and_faces_player() -> void:
	var box: DialogueBox = BoxScene.instantiate()
	box.reveal_speed = 0.0
	scratch.add_child(box)
	var npc: Npc = NpcScene.instantiate()
	npc.dialogue_path = COUNTER_DIALOGUE
	npc.dialogue_box = box
	npc.start_facing = Direction8.NORTH
	npc.position = Vector2(30, 0)
	scratch.add_child(npc)
	var player: Player = PlayerScene.instantiate()
	box.player = player
	scratch.add_child(player)
	player.facing = Vector2.RIGHT
	await tree.physics_frame
	assert_eq(npc.facing, Direction8.NORTH, "starts facing north")
	await _press(&"interact")
	assert_true(box.is_open(), "dialogue open")
	assert_eq(npc.facing, Direction8.WEST, "turned to the player")
	assert_true(not player.controls_enabled, "player locked")


func test_talking_to_the_counter_guy_reaches_the_shop() -> void:
	GameState.set_location(PIZZERIA, &"entrance")
	tree.change_scene_to_file(PIZZERIA)
	for i: int in 10:
		await tree.process_frame
	var level: Level = tree.current_scene
	var box: DialogueBox = level.dialogue_box
	box.reveal_speed = 0.0
	var events: Array[StringName] = []
	box.event_raised.connect(func(event_name: StringName) -> void: events.append(event_name))
	# Walk from the doorway up to the counter.
	Input.action_press(&"move_up")
	await physics_frames(90)
	Input.action_release(&"move_up")
	await physics_frames(2)
	await _press(&"interact")
	assert_true(box.is_open(), "talking across the counter")
	assert_eq((box.get_node("%Speaker") as Label).text, "COUNTER GUY")
	assert_true(_text(box).begins_with("PLACEHOLDER"), "placeholder line")
	await _press(&"interact")
	await _press(&"interact")
	assert_true(box.is_choosing(), "menu")
	await _press(&"interact")
	assert_eq(events, [&"open_shop"] as Array[StringName], "asked for the shop")
	assert_true(not box.is_open(), "conversation over")
	assert_true(GameState.is_flag_set(&"sub_pizzeria_met"), "remembers the first visit")


func test_second_visit_skips_the_first_time_greeting() -> void:
	GameState.set_flag(&"sub_pizzeria_met")
	var box: DialogueBox = BoxScene.instantiate()
	box.reveal_speed = 0.0
	scratch.add_child(box)
	box.play(DialogueScript.load_file(COUNTER_DIALOGUE))
	assert_eq(_text(box), "PLACEHOLDER greeting for a returning customer.")
