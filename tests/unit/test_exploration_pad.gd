extends TestCase
## The exploration loop end to end with a gamepad (ADR 0031): every exit in
## Whitestone walked through with the left stick and back, and Pinche Gato
## from Mrs. Russo's porch to Pippo coming home, with its fight, a save from
## the menu and Continue from the title. Input is simulated: joypad events
## through [method Input.parse_input_event], not a physical controller.

const QUEST: StringName = &"substory_01_pinche_gato"
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"

var _old_path: String
var _old_hold: float


func before_each() -> void:
	GameState.reset()
	WorldEvents.requested_fight = null
	_old_hold = TitleCard.hold_time
	TitleCard.hold_time = 0.0
	_old_path = SaveGame.path
	SaveGame.path = "user://test_exploration_pad.json"
	SaveGame.delete()


func after_each() -> void:
	_stick(Vector2.ZERO)
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	TitleCard.hold_time = _old_hold
	SaveGame.delete()
	SaveGame.path = _old_path
	WorldEvents.requested_fight = null
	MusicManager.stop(0.0)
	GameState.reset()


# --- Pad ---

func _button(index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(index: JoyButton) -> void:
	_button(index, true)
	await physics_frames(2)
	_button(index, false)
	await physics_frames(2)


func _stick(direction: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_LEFT_X, direction.x], [JOY_AXIS_LEFT_Y, direction.y]]:
		var event := InputEventJoypadMotion.new()
		event.device = 0
		event.axis = axis[0]
		event.axis_value = axis[1]
		Input.parse_input_event(event)
	Input.flush_buffered_events()


# --- Scenes ---

func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


func _await_scene(path: String, frames: int = 240) -> Level:
	for i: int in frames:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.physics_frame
	fail("never reached %s" % path.get_file())
	return null


func _doors(level: Node) -> Array[Door]:
	var out: Array[Door] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is Door:
			out.append(node)
	return out


func _door_center(door: Door) -> Vector2:
	return (door.get_child(0) as CollisionShape2D).global_position


# --- Every exit ---

func test_every_whitestone_exit_walks_there_and_back_with_the_stick() -> void:
	var hood: Neighborhood = Neighborhood.for_level(STREET)
	var scenes := PackedStringArray()
	for map_id: String in hood.maps:
		scenes.append(hood.maps[map_id]["scene"])
	var walked: int = 0
	for from: String in scenes:
		var level: Level = await _go(from)
		if level == null:
			return
		var exits: Array = []
		for door: Door in _doors(level):
			exits.append({"name": String(door.name), "to": door.target_level,
					"spawn": door.target_spawn, "at": _door_center(door)})
		for exit: Dictionary in exits:
			walked += 1
			await _walk_exit(from, exit)
	assert_true(walked >= 20, "walked %d exits" % walked)


## Starts where the way back would put him, pushes toward the exit, and
## checks he lands at its spawn and stays there with the stick still held.
func _walk_exit(from: String, exit: Dictionary) -> void:
	var label: String = "%s %s" % [from.get_file().get_basename(), exit["name"]]
	var there: Level = await _go(exit["to"])
	var back_spawn: StringName = &""
	var best: float = INF
	var candidates: Array[StringName] = []
	for door: Door in _doors(there):
		if door.target_level == from:
			candidates.append(door.target_spawn)
	var level: Level = await _go(from)
	for id: StringName in candidates:
		var spawn: SpawnPoint = level.find_spawn(id)
		if spawn != null and spawn.global_position.distance_to(exit["at"]) < best:
			best = spawn.global_position.distance_to(exit["at"])
			back_spawn = id
	if back_spawn == &"":
		fail("%s has no way back" % label)
		return
	level = await _go(from, back_spawn)
	# Up or down the way he came out, then across to the door: the shops on
	# the east walls are entered from the side, as a player does it.
	var spawn_at: SpawnPoint = level.find_spawn(back_spawn)
	var vertical: bool = absf(spawn_at.facing.y) > 0.5
	var center: Vector2 = exit["at"]
	for leg: int in 2:
		var along_y: bool = vertical if leg == 0 else not vertical
		for i: int in 150:
			if tree.current_scene != level:
				break
			var feet: Vector2 = level.player.global_position + Vector2(0, -8)
			var gap: float = (center - feet).y if along_y else (center - feet).x
			if leg == 0 and absf(gap) < 4.0:
				break
			_stick(Vector2(0, signf(gap)) if along_y else Vector2(signf(gap), 0))
			await tree.physics_frame
	var arrived: Level = await _await_scene(exit["to"], 60)
	if arrived == null:
		fail("%s: the stick never got him through" % label)
		_stick(Vector2.ZERO)
		return
	await physics_frames(30)
	assert_eq(tree.current_scene.scene_file_path, exit["to"], "%s bounced back" % label)
	var landed: SpawnPoint = arrived.find_spawn(exit["spawn"])
	assert_true(landed != null and arrived.player.global_position.distance_to(landed.global_position) < 140.0,
			"%s landed away from its spawn" % label)
	_stick(Vector2.ZERO)
	await physics_frames(3)


# --- Pinche Gato ---

func _stage() -> int:
	return Quests.stage(QUEST)


## The person or pet in [param level] who speaks [param file].
func _find_speaker(level: Level, file: String) -> Node2D:
	for node: Node in level.find_children("*", "Node2D", true, false):
		if (node is Npc or node is Pet) and String(node.get(&"dialogue_path")).ends_with(file) \
				and (node as CanvasItem).visible:
			return node
	return null


## Stands where the facing probe finds them, facing them.
func _face_up_to(level: Level, who: Node2D) -> bool:
	var space: PhysicsDirectSpaceState2D = level.get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = 9.5
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = 0b101
	for reach: float in [30.0, 36.0, 24.0, 42.0, 52.0]:
		for facing: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			var at: Vector2 = who.global_position - facing * reach
			query.transform = Transform2D(0.0, at + Vector2(0, -8))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			level.player.global_position = at
			level.player.facing = facing
			await physics_frames(2)
			var target: Interactable = level.player.find_interact_target()
			if target != null and target.get_parent() == who:
				return true
	return false


## Presses A on [param file]'s speaker and reads to the end.
func _talk_to(level: Level, file: String) -> void:
	var who: Node2D = _find_speaker(level, file)
	if who == null:
		fail("nobody here says %s" % file)
		return
	if not await _face_up_to(level, who):
		fail("can't stand facing %s" % who.name)
		return
	await _tap(JOY_BUTTON_A)
	assert_true(level.dialogue_box.is_open(), "A starts talking to %s" % who.name)
	await _read_through(level)


func _read_through(level: Level) -> void:
	for i: int in 120:
		if not is_instance_valid(level) or not level.dialogue_box.is_open():
			await physics_frames(4)
			if not is_instance_valid(level) or not level.dialogue_box.is_open():
				return
		await _tap(JOY_BUTTON_A)
	fail("the conversation never ended")


## Start, down to "Save game", A, then B out.
func _save_from_the_menu(level: Level) -> void:
	await _tap(JOY_BUTTON_START)
	assert_true(level.item_menu.is_open(), "Start opens the menu")
	var at: int = level.item_menu.get_options().find("Save game")
	assert_true(at >= 0, "the menu offers Save game")
	for i: int in at:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_B)
	await physics_frames(4)
	assert_true(not level.item_menu.is_open(), "B closes it")
	assert_true(SaveGame.exists(), "saved")


## Attacks with A until the fight is over. Sergio is kept standing: this
## checks the way in and out of a fight, not its balance.
func _fight_with_a() -> void:
	var arena: Node = null
	for i: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == GameState.COMBAT_SCENE:
			arena = tree.current_scene
			break
		await tree.physics_frame
	if arena == null:
		fail("the fight never started")
		return
	for i: int in 900:
		if tree.current_scene == null or tree.current_scene.scene_file_path != GameState.COMBAT_SCENE:
			if tree.current_scene != null:
				return
		for member: CharacterState in GameState.party.members:
			member.heal(member.get_max_health())
		await _tap(JOY_BUTTON_A)
		await physics_frames(20)
	fail("the fight never ended")


func test_pinche_gato_with_a_gamepad_from_the_porch_to_home() -> void:
	var level: Level = await _go(ROAD)
	var money: int = GameState.money
	await _talk_to(level, "pinche_gato_russo.txt")
	assert_eq(_stage(), 1, "Mrs. Russo asks")
	level = await _go(STREET)
	await _talk_to(level, "pinche_gato_pizza_man.txt")
	assert_eq(_stage(), 2, "the man with the slice points the way")
	level = await _go(ROAD)
	await _talk_to(level, "pinche_gato_driveway.txt")
	Engine.time_scale = 4.0
	await _fight_with_a()
	Engine.time_scale = 1.0
	level = await _await_scene(ROAD)
	await physics_frames(6)
	await _read_through(level)
	assert_eq(_stage(), 3, "back on 12th Road after the fight")
	await _save_from_the_menu(level)
	var saved_at: Vector2 = level.player.global_position

	await _talk_to(level, "pinche_gato_pippo.txt")
	assert_eq(_stage(), 4, "Pippo won't come")
	level = await _go(BODEGA, &"entrance")
	await _talk_to(level, "bodega_counter.txt")
	assert_eq(_stage(), 5, "the clerk has the tuna")
	assert_true(GameState.inventory.has(ItemCatalog.find(&"can_of_tuna")))
	level = await _go(ROAD)
	await _talk_to(level, "pinche_gato_pippo.txt")
	assert_eq(_stage(), 6)
	await _talk_to(level, "pinche_gato_russo.txt")
	assert_true(Quests.is_done(QUEST), "Pippo is home")
	assert_eq(GameState.money, money - 100, "a dollar for the tuna, no cash reward")
	# Leaving, coming back and talking again changes nothing.
	level = await _go(STREET)
	level = await _go(ROAD)
	var flags: Dictionary = GameState.get_flags()
	await _talk_to(level, "pinche_gato_russo.txt")
	assert_eq(GameState.get_flags(), flags, "nothing happens twice")

	# Continue from the title, on the pad, returns to the save.
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	for i: int in 30:
		await tree.physics_frame
	await _tap(JOY_BUTTON_A)
	level = await _await_scene(ROAD)
	assert_eq(_stage(), 3, "as saved")
	assert_true(not Quests.is_done(QUEST))
	assert_vec_almost_eq(level.player.global_position, saved_at, 2.0)
	assert_true(GameState.party.get_member(&"alex") != null, "Alex is still along")
