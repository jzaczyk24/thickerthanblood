extends TestCase
## Playtest 06 prologue repairs: people walk where they used to jump, second
## conversations have an answer, and one press never does two things.

const P := preload("res://src/levels/prologue/prologue_scene.gd")
const Walkthrough: GDScript = preload("res://tests/support/prologue_walkthrough.gd")
## More than anyone covers in one physics frame on foot.
const JUMP: float = 6.0


func before_each() -> void:
	super()
	GameState.reset()


func after_each() -> void:
	GameState.reset()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	super()


func test_dad_walks_round_the_board_to_measure_the_other_end() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE, [&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked"])
	var dad: Npc = level.get_node(^"%Dad")
	var board: StoryProp = level.get_node(^"%Board")
	var board_at: Vector2 = board.global_position
	var planks := Rect2(board_at - Vector2(board.size.x / 2.0, board.size.y), board.size)
	level.player.global_position = Walkthrough.GARAGE_DOOR
	var last: Vector2 = dad.global_position
	var arrived: bool = false
	for i: int in 900:
		await tree.physics_frame
		assert_true(dad.global_position.distance_to(last) < JUMP, "no jump from %s to %s" % [last, dad.global_position])
		assert_true(not planks.has_point(dad.global_position), "never through the board: %s" % dad.global_position)
		last = dad.global_position
		# In and out of the garage while he's on his way: he keeps going.
		if i == 40:
			level.player.global_position = Vector2(90, 230)
		elif i == 60:
			level.player.global_position = Walkthrough.GARAGE_DOOR
		if dad.global_position.distance_to(level.get_script().get_script_constant_map()["RIGHT_END"]) < 0.5:
			arrived = true
			break
	assert_true(arrived, "he got there: %s" % dad.global_position)
	assert_eq(board.global_position, board_at, "the board stayed on its chairs")
	await physics_frames(3)
	assert_eq(dad.facing, Direction8.WEST, "measuring back along it")


func test_continue_finds_dad_where_he_got_to() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE,
			[&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked", &"pro_garage_checked"])
	assert_vec_almost_eq((level.get_node(^"%Dad") as Npc).global_position,
			level.get_script().get_script_constant_map()["RIGHT_END"], 0.5, "already at the far end")


func test_mom_answers_again_after_the_shoes_but_the_hand_truck_comes_first() -> void:
	var level: PrologueScene = await _open(P.MORALES_HOUSE, [&"pro_dad_asked", &"pro_board_carried", &"pro_hand_truck_asked"])
	var mom: Npc = level.get_node(^"%Mom")
	assert_eq(await _said_by(level, mom), &"shoes", "the shoes, once")
	assert_true(GameState.is_flag_set(&"pro_shoes_seen"))
	for i: int in 2:
		assert_eq(await _said_by(level, mom), &"mom_again", "her second word, every time after")
	GameState.set_flag(&"pro_garage_checked")
	assert_eq(await _said_by(level, mom), &"mom_hand_truck", "the way on beats small talk")
	assert_true(GameState.is_flag_set(&"pro_mom_hint"))
	assert_eq(await _said_by(level, mom), &"mom_again")


## Talks to [param who] and plays the conversation out; returns its section.
func _said_by(level: PrologueScene, who: Npc) -> StringName:
	who.talk_to(level.player)
	await physics_frames(2)
	var said: String = (level.dialogue_box.get_node(^"%Text") as Label).text if level.dialogue_box.is_open() else ""
	await _finish_talk(level)
	var sections: Dictionary = DialogueScript.load_file(level.dialogue_path).sections
	for section: StringName in sections:
		if str(sections[section][0].get("text", "")) == said:
			return section
	return StringName(said)


func _finish_talk(level: PrologueScene) -> void:
	for i: int in 200:
		if not level.dialogue_box.is_open():
			break
		await _tap(&"interact")
		await physics_frames(3)
	await physics_frames(4)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _open(path: String, flags: Array[StringName], stage: String = "", spawn: StringName = &"") -> PrologueScene:
	for flag: StringName in flags:
		GameState.set_flag(flag)
	if not stage.is_empty():
		GameState.set_flag(&"pro_stage", stage)
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 600:
		await tree.physics_frame
		var level: PrologueScene = tree.current_scene as PrologueScene
		if level != null and level.is_node_ready() and level.player.controls_enabled:
			return level
	assert_true(false, "%s never gave control" % path)
	return tree.current_scene as PrologueScene
