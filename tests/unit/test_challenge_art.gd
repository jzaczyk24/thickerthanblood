extends TestCase
## Challenges 01 and 02 (docs/bosses/CHALLENGES_ART.md): all fourteen
## opponents' renders in their real bouts, started the way the map starts them, with the rules,
## rewards and rematches as they were.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const Preview: GDScript = preload("res://src/dev/boss_preview.gd")
const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const CHAIR: EquipmentData = preload("res://data/equipment/weapons/grails/fold_the_world.tres")
const GLOVES: EquipmentData = preload("res://data/equipment/weapons/grails/the_golden_gloves.tres")
const LOCK: EquipmentData = preload("res://data/equipment/weapons/ordinary/steering_wheel_lock.tres")
const LADDER: Array[StringName] = [&"wrestling_bout_1", &"wrestling_bout_2", &"wrestling_bout_3",
		&"wrestling_championship"]

var _real_save: String
var _combat: CombatScene


func before_each() -> void:
	_real_save = SaveGame.path
	SaveGame.path = "user://test_challenge_art.json"
	DevBuild.leave()
	GameState.reset()
	GameState.set_location(WEST, &"car_west")


func after_each() -> void:
	_close()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	DevBuild.leave()
	SaveGame.delete()
	SaveGame.path = _real_save
	MusicManager.stop(0.0)
	GameState.reset()


func _close() -> void:
	if _combat != null:
		_combat.free()
		_combat = null


## The bout as the map starts it.
func _fight(id: StringName) -> CombatScene:
	_close()
	assert_true(Challenges.begin(id, Vector2(100, 200), Vector2.UP), "%s: %s %s" % [id,
			Challenges.why_locked(id), Challenges.why_not_ready(id)])
	_combat = COMBAT.instantiate() as CombatScene
	_combat.turn_delay = 0.0
	tree.root.add_child(_combat)
	await physics_frames(5)
	return _combat


func _win(counters: int = 0) -> void:
	_combat.battle.counters_landed = counters
	for enemy: Combatant in _combat.battle.enemies:
		enemy.state.health = 0
	_combat.battle._check_end()
	for i: int in 60:
		if _combat.mode == CombatScene.Mode.ENDED:
			break
		await tree.process_frame
	assert_eq(_combat.mode, CombatScene.Mode.ENDED)


func _check_render(enemy: Combatant, context: String) -> void:
	var sprite: AnimatedSprite2D = _combat._sprites[enemy]
	var id: StringName = enemy.state.data.id
	assert_true(enemy.state.data.battle_frames == null, "%s: the data is the builder's" % context)
	assert_eq(sprite.sprite_frames, BossArt.frames_for(enemy.state.data), context)
	assert_true(BossArt.faces_left(sprite.sprite_frames), context)
	assert_true(sprite.position.x > 320.0 and sprite.scale.x > 0.0 and not sprite.flip_h,
			"%s: on the right, never mirrored" % context)
	var size: Vector2 = sprite.sprite_frames.get_frame_texture(&"idle_e", 0).get_size()
	assert_eq(sprite.offset.y, -size.y / 2.0, "%s: feet on the ground" % context)
	assert_true(sprite.position.x + size.x / 2.0 <= 640.0, "%s: on screen" % context)
	assert_eq(BossArt.face_for(enemy.state.data).get_size(), Vector2(32, 32), context)
	assert_eq(sprite.modulate, Color.WHITE, context)


func test_all_fourteen_have_a_sheet_a_face_and_a_preview() -> void:
	assert_eq(BossArt.CHALLENGE.size(), 14)
	for id: StringName in BossArt.CHALLENGE:
		var data: CharacterData = load("res://data/enemies/challenges/%s.tres" % id) as CharacterData
		assert_eq(data.id, id)
		assert_true(data.portrait == null, "%s: portrait art stays out of the turn order" % id)
		assert_true(BossArt.faces_left(BossArt.frames_for(data)), String(id))
		assert_eq(BossArt.preview_portrait(id).get_size(), Vector2(160, 160), String(id))


func test_the_wrestling_ladder_and_its_rematches() -> void:
	for i: int in LADDER.size():
		var id: StringName = LADDER[i]
		await _fight(id)
		_check_render(_combat.battle.enemies[0], String(id))
		assert_eq(_combat.battle.party.size(), 1, "one on one")
		var money: int = GameState.money
		await _win()
		assert_true(Challenges.is_done(id), String(id))
		assert_eq(GameState.money, money + Challenges.find(id).reward_money, String(id))
	assert_true(GameState.party.owns(CHAIR), "Fold the World")
	for id: StringName in LADDER:
		await _fight(id)
		_check_render(_combat.battle.enemies[0], "%s rematch" % id)
		var money: int = GameState.money
		await _win()
		assert_eq(GameState.money, money + Challenges.find(id).rematch_money, String(id))
		assert_eq(Challenges.wins(id), 2)


func test_both_astoria_fights() -> void:
	GameState.progression.set_training(&"astoria", 2)
	await _fight(&"astoria_mastery")
	_check_render(_combat.battle.enemies[0], "counter trial")
	await _win(2)
	assert_true(GameState.progression.is_trained(&"astoria"))
	for round_: int in 2:
		await _fight(&"astoria_exhibition")
		_check_render(_combat.battle.enemies[0], "exhibition")
		assert_true(_combat._no_items and _combat.battle.party.size() == 1, "solo, no items")
		await _win()
	assert_true(GameState.party.owns(GLOVES))
	assert_eq(Challenges.wins(&"astoria_exhibition"), 2, "rematch")


func test_whitestone_wants_the_improvised_weapon_still() -> void:
	GameState.progression.set_training(&"whitestone", 2)
	assert_true(not Challenges.begin(&"whitestone_mastery", Vector2.ZERO, Vector2.UP))
	GameState.party.acquire(LOCK)
	GameState.player.equip(LOCK)
	await _fight(&"whitestone_mastery")
	_check_render(_combat.battle.enemies[0], "garage")
	await _win()
	assert_true(Challenges.is_done(&"whitestone_mastery"))


func test_flushing_all_four_on_the_right_and_targetable() -> void:
	GameState.progression.set_training(&"flushing", 2)
	await _fight(&"flushing_mastery")
	var enemies: Array[Combatant] = _combat.battle.enemies
	assert_eq(enemies.size(), 4)
	for i: int in 4:
		assert_eq(enemies[i].state.data.id, StringName("mastery_flushing_%d" % (i + 1)))
		_check_render(enemies[i], "of four, %d" % i)
	var seen: Array[Vector2] = []
	for i: int in enemies.size():
		var sprite: AnimatedSprite2D = _combat._sprites[enemies[i]]
		assert_true(sprite.position.x > 320.0 and sprite.position.x < 620.0 and not seen.has(sprite.position))
		seen.append(sprite.position)
	assert_true(await _poll_command(), "Sergio's turn")
	_combat.choose(0)
	assert_eq(_combat.mode, CombatScene.Mode.TARGET)
	assert_eq(_combat.get_options().size(), 4, "%s" % _combat.get_options())
	for i: int in 4:
		_combat.highlight(i)
		assert_true(Rect2(0, 0, 640, 255).has_point(_combat._cursor.position), "cursor %d" % i)
	for i: int in 4:
		assert_eq(_combat._enemy_label(enemies[i]), "Row %d" % (i + 1))
	await _win()
	assert_true(GameState.progression.is_trained(&"flushing"))


func _poll_command() -> bool:
	for i: int in 240:
		_combat.fast_forward()
		if _combat.mode == CombatScene.Mode.COMMAND:
			return true
		await tree.process_frame
	return false


func test_jackson_heights_wants_food_or_drink() -> void:
	GameState.progression.set_training(&"jackson_heights", 2)
	await _fight(&"jackson_heights_mastery")
	_check_render(_combat.battle.enemies[0], "kitchen")
	var money: int = GameState.money
	await _win()
	assert_true(not Challenges.is_done(&"jackson_heights_mastery"), "no food used, no mastery")
	await _fight(&"jackson_heights_mastery")
	_combat.battle.items_used = 1
	await _win()
	assert_true(Challenges.is_done(&"jackson_heights_mastery"))
	assert_true(GameState.progression.is_trained(&"jackson_heights"))
	assert_eq(GameState.money, money + Challenges.find(&"jackson_heights_mastery").reward_money)


func test_jamaica_and_lic_mastery_and_rewards() -> void:
	for area: StringName in [&"jamaica", &"lic"]:
		var id := StringName("%s_mastery" % area)
		GameState.progression.set_training(area, 2)
		await _fight(id)
		_check_render(_combat.battle.enemies[0], String(id))
		var money: int = GameState.money
		await _win(3)
		assert_true(Challenges.is_done(id), String(id))
		assert_true(GameState.progression.is_trained(area), String(id))
		assert_eq(GameState.money, money + Challenges.find(id).reward_money, String(id))
		for item: Resource in Challenges.find(id).reward_items:
			if item is EquipmentData:
				assert_true(GameState.party.owns(item as EquipmentData), "%s reward" % id)


func test_only_the_boxer_speaks_with_an_opponents_face() -> void:
	var box: DialogueBox = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	tree.root.add_child(box)
	box.portraits = DialoguePortraits.PARTY_2002
	var face: Texture2D = box.find_portrait("BOXER", "")
	assert_true(face != null, "after the exhibition")
	assert_eq(face.resource_path, "res://assets/portraits/npc/boxer_neutral.png")
	for speaker: String in ["PROMOTER", "BOUNCER"]:
		assert_true(box.find_portrait(speaker, "") == null, speaker)
	var own: Dictionary[String, String] = DialoguePortraits.for_conversation("res://data/dialogue/queens_boxer.txt")
	assert_eq(own["boxer"], "res://assets/portraits/npc/boxer_")
	box.free()


func test_gallery_previews_keep_the_weapon_rules() -> void:
	Preview.set(&"turn_delay", 0.0)
	for id: StringName in [&"bp_astoria_exhibition", &"bp_whitestone_mastery"]:
		var path: String = Slices.start_boss(id)
		tree.change_scene_to_file(path)
		for i: int in 240:
			if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
				break
			await tree.process_frame
		await physics_frames(5)
		var combat: CombatScene = tree.current_scene.get(&"combat")
		var weapon: EquipmentData = combat.battle.party[0].state.get_equipped(EquipmentData.Slot.WEAPON)
		if id == &"bp_astoria_exhibition":
			assert_true(weapon == null, "bare hands")
		else:
			assert_eq(weapon, LOCK, "improvised")
		tree.current_scene.free()
		tree.current_scene = null
	Preview.set(&"turn_delay", 0.9)
