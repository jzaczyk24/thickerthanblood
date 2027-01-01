extends TestCase
## The Boss Gallery (docs/bosses/BOSS_ART.md): development builds only, every
## boss a press away with a pad, retry and back, and never the player's save.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const Preview: GDScript = preload("res://src/dev/boss_preview.gd")
const SELECT: String = "res://src/dev/dev_select.tscn"
const PRODUCTION: String = "user://test_boss_gallery_production.json"

var _real_save: String


func before_each() -> void:
	_real_save = SaveGame.path
	DevBuild.leave()
	GameState.reset()
	SaveGame.path = PRODUCTION
	SaveGame.delete()
	Preview.set(&"turn_delay", 0.0)
	Slices.set(&"gallery_return", false)


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	tree.paused = false
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	Preview.set(&"turn_delay", 0.9)
	Slices.set(&"gallery_return", false)
	DevBuild.leave()
	SaveGame.path = PRODUCTION
	SaveGame.delete()
	SaveGame.path = _real_save
	MusicManager.stop(0.0)
	GameState.reset()


func _wait_for(path: String) -> Node:
	for i: int in 300:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


## A real pad press, through the input map.
func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frames(3)


func _labels(menu: Node) -> Array:
	return (menu.get(&"rows") as Array).map(func(r: Dictionary) -> String: return r["label"])


func _down_to(menu: Node, label: String) -> void:
	var at: int = _labels(menu).find(label)
	assert_true(at >= 0, "no row %s" % label)
	while int(menu.call(&"get_selected")) != at and at >= 0:
		await _pad(JOY_BUTTON_DPAD_DOWN)


func test_gallery_lists_every_boss() -> void:
	assert_eq(Slices.boss_entries().size(), 8)
	assert_true(Slices.challenge_entries().size() >= 11, "the existing bouts")
	for entry: Dictionary in Slices.boss_entries() + Slices.challenge_entries():
		assert_eq(Slices.start_boss(entry["id"]), Slices.PREVIEW_SCENE, String(entry["id"]))
		assert_true(SaveGame.path != PRODUCTION, "its own slot")
		DevBuild.leave()
	assert_eq(Slices.start_boss(&"bp_nobody"), "")


func test_a_pad_reaches_a_boss_and_back_again() -> void:
	tree.change_scene_to_file(SELECT)
	var menu: Node = await _wait_for(SELECT)
	await _down_to(menu, "Boss Gallery / Battle Preview")
	await _pad(JOY_BUTTON_A)
	await _down_to(menu, "Chapter boss 2 (boxer)")
	await _pad(JOY_BUTTON_A)
	var preview: Node = await _wait_for(Slices.PREVIEW_SCENE)
	var combat: CombatScene = preview.get(&"combat")
	assert_eq(combat.battle.enemies[0].get_display_name(), "Boss 2")
	assert_true(combat.mirrored_field and combat._stage.mirrored, "the boss stands on the right")
	assert_true(combat.battle.enemies[0].state.data.portrait != null)
	var boss: AnimatedSprite2D = combat._sprites[combat.battle.enemies[0]]
	assert_true(boss.position.x > 320.0 and boss.scale.x > 0.0 and not boss.flip_h, "never mirrored")
	for member: Combatant in combat.battle.party:
		assert_true(combat._sprites[member].position.x < 320.0 and combat._sprites[member].scale.x < 0.0)

	preview.call(&"_ask")
	await physics_frames(3)
	await _pad(JOY_BUTTON_A)
	await physics_frames(10)
	var again: Node = await _wait_for(Slices.PREVIEW_SCENE)
	assert_true(again != preview and again.get(&"combat") != null, "retry")
	again.call(&"_ask")
	await physics_frames(3)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	menu = await _wait_for(SELECT)
	assert_true(_labels(menu).has("Chapter boss 1 (pipe wrench)"), "back on the gallery")
	await _pad(JOY_BUTTON_B)
	assert_true(_labels(menu).has("Soundtrack"), "then the whole selector")
	assert_eq(SaveGame.path, PRODUCTION)
	assert_true(not SaveGame.exists(), "the player's save is untouched")


func test_viktor_movements_and_a_bout_open() -> void:
	for id: StringName in [&"bp_viktor_i", &"bp_viktor_ii", &"bp_viktor_iii", &"bp_lic_mastery"]:
		tree.change_scene_to_file(Slices.start_boss(id))
		var preview: Node = await _wait_for(Slices.PREVIEW_SCENE)
		await physics_frames(10)
		var finale: GantryFinale = preview.get(&"finale")
		var combat: CombatScene = finale.combat if finale != null else preview.get(&"combat")
		var foe: Combatant = combat.battle.enemies[0]
		var sprite: AnimatedSprite2D = combat._sprites[foe]
		if finale != null:
			var movement: int = Slices.VIKTOR_MOVEMENTS.find(id)
			assert_eq((foe.kit as BossKit).phase, movement, String(id))
			assert_eq(sprite.sprite_frames, BossArt.frames_for(foe.state.data), String(id))
			assert_true(combat.mirrored_field and sprite.position.x > 320.0, String(id))
		else:
			assert_true(not combat.mirrored_field and sprite.position.x < 320.0, "a bout without new art stays as it was")
		tree.current_scene.free()
		tree.current_scene = null
	assert_true(not SaveGame.path == PRODUCTION or not SaveGame.exists())


func test_the_bouts_page_previews_every_challenge_01_opponent() -> void:
	var seen: Array[StringName] = []
	for entry: Dictionary in Slices.challenge_entries():
		var foe: CharacterData = entry["foe"]
		if BossArt.CHALLENGE.has(foe.id):
			seen.append(foe.id)
	assert_eq(seen.size(), 8, "%s" % [seen])
	tree.change_scene_to_file(SELECT)
	var menu: Node = await _wait_for(SELECT)
	await _down_to(menu, "Boss Gallery / Battle Preview")
	await _pad(JOY_BUTTON_A)
	await _down_to(menu, "Challenge bouts")
	await _pad(JOY_BUTTON_A)
	await _down_to(menu, "Wrestling Bout 2")
	await _pad(JOY_BUTTON_A)
	var preview: Node = await _wait_for(Slices.PREVIEW_SCENE)
	assert_eq((preview.get(&"combat") as CombatScene).battle.enemies[0].state.data.id, &"wrestler_2")


func test_the_complete_encounter_opens_on_the_conversation() -> void:
	tree.change_scene_to_file(Slices.start_boss(Slices.VIKTOR_FULL))
	var preview: Node = await _wait_for(Slices.PREVIEW_SCENE)
	var finale: GantryFinale = preview.get(&"finale")
	assert_true(finale != null and not finale.skip_dialogue and finale.combat == null)
