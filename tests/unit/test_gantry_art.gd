extends TestCase
## Gantry Plaza's battlefield art (polish pass, 2026-12-20): James's night
## stage under the gantries, Volkov's three phase sheets in place of the red
## placeholder, and Sergio settling as Volkov comes apart.

const PHASES: Array[String] = ["volkov_i", "volkov_ii", "volkov_iii"]


func test_each_movement_wears_its_own_sheet() -> void:
	var seen: Dictionary[SpriteFrames, bool] = {}
	for id_: String in PHASES:
		var data: CharacterData = load("res://data/bosses/volkov/%s.tres" % id_)
		assert_true(data.battle_frames != null, "%s has battle art" % id_)
		assert_eq(data.battle_sprite_height, 64, "%s at the party's 48 x 64 scale" % id_)
		if data.battle_frames == null:
			continue
		seen[data.battle_frames] = true
		for anim: StringName in [&"idle_e", &"idle_s", &"pose_guard", &"pose_strike", &"pose_hit"]:
			assert_true(data.battle_frames.has_animation(anim), "%s: %s" % [id_, anim])
		var frame: Texture2D = data.battle_frames.get_frame_texture(&"idle_e", 0)
		assert_eq(Vector2i(frame.get_size()), Vector2i(48, 64))
	assert_eq(seen.size(), 3, "three different sheets")
	var opener: CharacterData = load("res://data/bosses/volkov/volkov.tres")
	assert_eq(opener.battle_frames, (load("res://data/bosses/volkov/volkov_i.tres") as CharacterData).battle_frames,
			"the fight opens in I's sheet")


func test_iii_has_winded_and_down_for_the_end() -> void:
	var iii: SpriteFrames = (load("res://data/bosses/volkov/volkov_iii.tres") as CharacterData).battle_frames
	assert_true(iii.has_animation(&"pose_winded") and iii.has_animation(&"pose_down"))


func test_baked_sheets_are_hard_edged_and_transparent() -> void:
	for id_: String in PHASES:
		var image: Image = (load("res://assets/combat/enemies/volkov/%s_battle.png" % id_) as Texture2D).get_image()
		assert_eq(image.get_size(), Vector2i(192, 128), id_)
		image.decompress()
		var soft: int = 0
		var clear: int = 0
		for y: int in range(0, 128, 2):
			for x: int in range(0, 192, 2):
				var a: float = image.get_pixel(x, y).a
				if a > 0.02 and a < 0.98:
					soft += 1
				elif a <= 0.02:
					clear += 1
		assert_eq(soft, 0, "%s: no half-transparent pixels" % id_)
		assert_true(clear > 192 * 128 / 8, "%s: a transparent surround" % id_)


func test_encounter_and_finale_use_the_night_stage() -> void:
	var encounter: EncounterData = load(GantrySetup.ENCOUNTER)
	assert_true(encounter.backdrop != null and encounter.backdrop.resource_path.ends_with("lic_gantry_final.png"))
	assert_eq(Vector2i(encounter.backdrop.get_size()), Vector2i(640, 260), "fills the battlefield above the menu")


func _finale(preset: StringName) -> GantryFinale:
	MusicManager.set_process(false)
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(preset)
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	finale.combat.boss_hud.drive_music = false
	return finale


func _sergio(combat: CombatScene) -> Combatant:
	for member: Combatant in combat.battle.party:
		if member.kit is SergioKit:
			return member
	return null


func test_finale_shows_the_stage_volkov_and_a_tense_sergio() -> void:
	var finale: GantryFinale = await _finale(&"main_story")
	var combat: CombatScene = finale.combat
	assert_true(combat._background.texture.resource_path.ends_with("gantry/battle/01_just_business.png"), "GP01 movement I plate, not 150th St")
	var boss: Combatant = combat.battle.enemies[0]
	var sprite: AnimatedSprite2D = combat._sprites[boss]
	assert_eq(sprite.sprite_frames, BossArt.frames_for(load("res://data/bosses/volkov/volkov_i.tres") as CharacterData), "the approved render")
	assert_eq(sprite.modulate, Color.WHITE, "no red placeholder tint on real art")
	var sergio: Combatant = _sergio(combat)
	assert_eq(combat.get_rest_pose(sergio), &"guard", "I: guard up at rest")
	finale.queue_free()
	MusicManager.set_process(true)


func test_movements_change_volkov_and_settle_sergio() -> void:
	var finale: GantryFinale = await _finale(&"main_story")
	var combat: CombatScene = finale.combat
	var boss: Combatant = combat.battle.enemies[0]
	var kit: BossKit = boss.kit as BossKit
	var sergio: Combatant = _sergio(combat)
	var sprite: AnimatedSprite2D = combat._sprites[boss]
	for index: int in [1, 2]:
		kit._enter(index, null)
		var expected: SpriteFrames = BossArt.frames_for(load("res://data/bosses/volkov/%s.tres" % PHASES[index]) as CharacterData)
		assert_eq(sprite.sprite_frames, expected, "movement %d sheet" % (index + 1))
		assert_eq(sprite.animation, &"idle_e", "back to his stance")
		assert_eq(combat.get_rest_pose(sergio), &"", "Sergio's guard comes down after I")
		assert_true(combat._breaths[sergio].is_valid(), "breathing")
	finale.queue_free()
	MusicManager.set_process(true)


func test_placeholder_enemies_keep_their_tint() -> void:
	var combat: CombatScene = load("res://src/combat/combat_scene.tscn").instantiate()
	var bare: CharacterData = (load("res://data/enemies/placeholder_enemy.tres") as CharacterData).duplicate() as CharacterData
	bare.battle_frames = null
	combat.setup([bare] as Array[CharacterData], CharacterState.new(load("res://data/characters/player.tres")), Inventory.new())
	scratch.add_child(combat)
	await tree.process_frame
	var enemy: Combatant = combat.battle.enemies[0]
	if enemy.state.data.battle_frames == null:
		assert_eq((combat._sprites[enemy] as CanvasItem).modulate, CombatScene.ENEMY_TINT)
	combat.queue_free()
