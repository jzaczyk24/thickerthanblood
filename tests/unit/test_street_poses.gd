extends TestCase

const IDS: Array[String] = ["placeholder_enemy","tough_guy_a","tough_guy_b","dev_heavy","dev_shot_caller","dev_heckler","dev_punk","dev_quick","armed_punk","armed_thug"]
const SIGNATURES: Array[String] = ["shoulder","backhand","side_kick","slam","command","taunt","haymaker","knee","draw","aim"]


func test_street_roster_poses() -> void:
	for i: int in IDS.size():
		var id: String = IDS[i]
		var file: String = id if i < 3 else "dev/" + id.trim_prefix("dev_")
		var data := load("res://data/enemies/%s.tres" % file) as CharacterData
		assert_eq(data.id, StringName(id))
		var frames := BossArt.frames_for(data)
		assert_true(not BossArt.faces_left(frames))
		assert_eq(BossArt.height_for(data), 64)
		var sprite := DirectionalSprite.new()
		sprite.map_scaled = false
		sprite.sprite_frames = frames
		sprite.show_state(Direction8.EAST, false)
		var idle := frames.get_frame_texture(&"idle_e", 0).get_image()
		assert_eq(idle.get_size(), Vector2i(48, 64))
		assert_eq(idle.get_used_rect().end.y, 63)
		var seen: Dictionary = {idle.get_data(): true}
		for key: String in ["guard", "strike", "hit", "windup", "winded", "defeat", SIGNATURES[i]]:
			assert_true(sprite.set_pose(StringName(key)), id + key)
			assert_true(not sprite.flip_h)
			var image := frames.get_frame_texture(sprite.animation, 0).get_image()
			assert_eq(image.get_size(), Vector2i(128, 64))
			var box := image.get_used_rect()
			assert_true(box.size.y >= 25 and box.end.y == 63, id + key)
			seen[image.get_data()] = true
			sprite.clear_pose()
			assert_eq(sprite.animation, &"idle_e")
		assert_eq(seen.size(), 8, id)
		sprite.free()


func test_ai_variants_use_their_street_sheets() -> void:
	var variants: Array[String] = ["street_punk", "thug", "enforcer", "lieutenant", "professional"]
	var art: Array[String] = ["dev_punk", "tough_guy_b", "dev_heavy", "dev_shot_caller", "tough_guy_a"]
	for i: int in variants.size():
		var data := load("res://data/enemies/dev/ai/ai_%s.tres" % variants[i]) as CharacterData
		assert_eq(data.battle_frames, load("res://assets/combat/enemies/street/%s.tres" % art[i]))
		assert_eq(BossArt.height_for(data), 64)


func test_flushing_four_can_strike_and_return_to_idle() -> void:
	GameState.reset()
	var fight := load("res://data/dev/flushing/four.tres") as EncounterData
	var combat: CombatScene = load("res://src/combat/combat_scene.tscn").instantiate()
	combat.turn_delay = 0.0
	combat.setup(fight.enemies, CharacterState.new(load("res://data/characters/player.tres")), Inventory.new())
	scratch.add_child(combat)
	await tree.process_frame
	await tree.process_frame
	assert_true(not combat.mirrored_field)
	assert_eq(combat.battle.enemies.size(), 4)
	for enemy: Combatant in combat.battle.enemies:
		var sprite: AnimatedSprite2D = combat._sprites[enemy]
		assert_eq(sprite.modulate, Color.WHITE)
		assert_true(sprite.position.x < 320 and not sprite.flip_h)
		assert_true(combat._pose(enemy, &"strike", 0.0))
		assert_eq(sprite.animation, &"pose_strike")
		combat._rest(enemy)
		assert_eq(sprite.animation, &"idle_e")
	combat.queue_free()
	await tree.process_frame
	GameState.reset()
