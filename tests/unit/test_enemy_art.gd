extends TestCase
## Playtest 06: the first street fight and the driveway fight have art, bound
## to the existing enemy ids, in the field and in battle. Rules and rewards
## are unchanged.

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const DRIVEWAY: EncounterData = preload("res://data/encounters/pinche_gato_tough_guys.tres")


func before_each() -> void:
	GameState.reset()


func _combat(fight: EncounterData) -> CombatScene:
	var combat: CombatScene = load("res://src/combat/combat_scene.tscn").instantiate()
	combat.turn_delay = 0.0
	combat.setup(fight.enemies, CharacterState.new(load("res://data/characters/player.tres")), Inventory.new())
	scratch.add_child(combat)
	await tree.process_frame
	await tree.process_frame
	return combat


func test_ids_and_rewards_are_unchanged() -> void:
	assert_eq(STREET.enemies[0].id, &"placeholder_enemy")
	assert_eq(DRIVEWAY.enemies.map(func(e: CharacterData) -> StringName: return e.id), [&"tough_guy_a", &"tough_guy_b"])
	assert_eq([STREET.xp_reward, STREET.reward_money, DRIVEWAY.xp_reward], [40, 500, 60])


func test_every_enemy_has_art_and_a_face_facing_the_party() -> void:
	for data: CharacterData in STREET.enemies + DRIVEWAY.enemies:
		assert_true(data.battle_frames != null and data.portrait != null, String(data.id))
		assert_eq(data.battle_sprite_height, 64)
		for pose: StringName in [&"idle_e", &"pose_windup", &"pose_strike", &"pose_hit", &"pose_defeat"]:
			assert_true(data.battle_frames.has_animation(pose), "%s: %s" % [data.id, pose])


func test_names_and_bars_stay_clear_of_both_men() -> void:
	var combat: CombatScene = await _combat(DRIVEWAY)
	for enemy: Combatant in combat.battle.enemies:
		enemy.exposed = true
		enemy.commitment = {"kind": &"test"}
	combat._refresh()
	var bodies: Array[Rect2] = []
	var names: Array[Rect2] = []
	for enemy: Combatant in combat.battle.enemies:
		var sprite: AnimatedSprite2D = combat._sprites[enemy]
		var used: Rect2i = sprite.sprite_frames.get_frame_texture(&"idle_e", 0).get_image().get_used_rect()
		bodies.append(Rect2(sprite.position + Vector2(-24, -64) + Vector2(used.position), used.size))
		var label: Label = combat._enemy_names[enemy]
		assert_true(label.text.contains("OPEN") and label.text.contains("!"), label.text)
		names.append(Rect2(label.position, label.get_combined_minimum_size()))
		assert_true(label.position.x >= 0.0, "on screen")
	assert_true(not names[0].intersects(names[1]), "names apart: %s" % [names])
	for body: Rect2 in bodies:
		for box: Rect2 in names:
			assert_true(not body.grow(-1.0).intersects(box.grow(-2.0)), "%s across %s" % [box, body])
		for enemy: Combatant in combat.battle.enemies:
			var bar: Control = combat._enemy_bars[enemy]
			assert_true(not body.intersects(Rect2(bar.position, bar.size)), "bar across a body")
	combat.queue_free()
	await tree.process_frame


func test_a_beaten_man_drops_where_he_stood() -> void:
	var combat: CombatScene = await _combat(DRIVEWAY)
	for enemy: Combatant in combat.battle.enemies:
		enemy.state.take_damage(enemy.state.health)
		combat._refresh()
		var sprite: AnimatedSprite2D = combat._sprites[enemy]
		assert_eq(sprite.animation, &"pose_defeat")
		assert_eq(sprite.modulate.a, 1.0)
	combat.queue_free()
	await tree.process_frame


func test_battle_draws_the_art_with_portraits_in_the_strip() -> void:
	for fight: EncounterData in [STREET, DRIVEWAY]:
		var combat: CombatScene = await _combat(fight)
		for enemy: Combatant in combat.battle.enemies:
			var sprite: AnimatedSprite2D = combat._sprites[enemy]
			assert_eq(sprite.sprite_frames, enemy.state.data.battle_frames)
			assert_eq(sprite.animation, &"idle_e")
			assert_eq(sprite.modulate.r, 1.0, "no red tint")
			assert_eq(sprite.modulate.g, 1.0)
		combat._show_order(combat.battle.enemies, false)
		var face: TextureRect = combat._queue_panels[0].get_node(^"Face")
		assert_eq(face.texture, combat.battle.enemies[0].state.data.portrait)
		combat.queue_free()
		await tree.process_frame


func test_the_field_trigger_wears_the_same_art() -> void:
	var trigger := EncounterTrigger.new()
	trigger.encounter = STREET
	scratch.add_child(trigger)
	var sprite: AnimatedSprite2D = trigger.get_node(^"Sprite")
	assert_eq(sprite.sprite_frames, STREET.enemies[0].battle_frames)
	assert_eq(sprite.modulate, Color.WHITE)
	trigger.queue_free()
	var street: String = FileAccess.get_file_as_string("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")
	assert_true(street.contains("street_guy_field.frames.tres"), "outside Jimmy's")
	var bare := EncounterData.new()
	bare.id = &"no_art"
	trigger = EncounterTrigger.new()
	trigger.encounter = bare
	scratch.add_child(trigger)
	sprite = trigger.get_node(^"Sprite")
	assert_true(sprite.modulate.r < sprite.modulate.b, "a slate placeholder, not red")
	trigger.queue_free()
