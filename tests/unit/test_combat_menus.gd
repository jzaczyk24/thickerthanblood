extends TestCase
## Every command and contact can be scrolled into view in the combat menus, and
## Cancel steps back out of them.

const SCENE: PackedScene = preload("res://src/combat/combat_scene.tscn")


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _combat() -> CombatScene:
	GameState.reset()
	var alex := CharacterState.new(load("res://data/characters/alex.tres") as CharacterData)
	var inventory := Inventory.new()
	for id: String in ["spark_cola", "spark_orange", "spark_diet", "spark_citrus", "chillsteep_lemon",
			"chillsteep_peach", "slice"]:
		var path: String = "res://data/items/%s.tres" % id
		if ResourceLoader.exists(path):
			inventory.add(load(path) as ItemData)
	var foe: CharacterData = (load("res://data/enemies/placeholder_enemy.tres") as CharacterData).duplicate() as CharacterData
	foe.base_stats = StatBlock.make(5000, 10, 1, 4, 1, 1, 1)
	var combat: CombatScene = SCENE.instantiate()
	combat.turn_delay = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	combat.setup([foe] as Array[CharacterData], alex, inventory, rng)
	scratch.add_child(combat)
	return combat


## Walks the open menu from top to bottom, returning every row that was drawn.
func _scroll_through(combat: CombatScene) -> PackedStringArray:
	var seen := PackedStringArray()
	for i: int in combat.get_options().size():
		for row: Node in combat.get(&"_menu").get_children():
			var text: String = (row as Label).text.substr(2)
			if not seen.has(text):
				seen.append(text)
		await _press(&"move_down")
	return seen


func test_every_command_and_contact_scrolls_into_view_and_cancel_returns() -> void:
	var combat: CombatScene = _combat()
	for i: int in 120:
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.COMMAND:
			break
		await tree.process_frame
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	await physics_frames(20)
	var commands: PackedStringArray = combat.get_options()
	assert_eq(await _scroll_through(combat), commands, "commands")
	for index: int in [1, 3, 4]:
		combat.choose(index)
		if combat.mode == CombatScene.Mode.COMMAND:
			continue
		var opened: CombatScene.Mode = combat.mode
		await physics_frames(20)
		var options: PackedStringArray = combat.get_options()
		var seen: PackedStringArray = await _scroll_through(combat)
		for option: String in options:
			assert_true(seen.has(option), "%s: %s never drawn" % [CombatScene.Mode.keys()[opened], option])
		await _press(&"cancel")
		await physics_frames(3)
		assert_eq(combat.mode, CombatScene.Mode.COMMAND, "Cancel out of %s" % CombatScene.Mode.keys()[opened])
		await physics_frames(20)
	assert_eq((combat.battle.party[0].kit as AlexKit).kit().get_equipped().size() > 4, true,
			"more contacts than rows, so the contact list really scrolls")
