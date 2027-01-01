extends TestCase
## The approved boss renders (docs/bosses/BOSS_ART.md): extracted sheets face
## left and are never mirrored, the fight puts the boss on the right, and
## Volkov keeps every animation he had.

const PHASES: Array[String] = ["volkov_i", "volkov_ii", "volkov_iii"]


func test_chapter_sheets_exist_and_face_left() -> void:
	for id: StringName in BossArt.CHAPTER:
		var frames: SpriteFrames = BossArt.chapter_frames(id)
		assert_true(frames != null, String(id))
		assert_true(BossArt.faces_left(frames), String(id))
		assert_eq(frames.get_frame_texture(&"idle_e", 0).get_size(), Vector2(48, 64), String(id))


func test_volkov_keeps_every_animation_in_each_movement() -> void:
	for phase: String in PHASES:
		var data: CharacterData = load("res://data/bosses/volkov/%s.tres" % phase) as CharacterData
		var sheet: SpriteFrames = BossArt.frames_for(data)
		assert_true(BossArt.faces_left(sheet), phase)
		assert_true(sheet != data.battle_frames, "%s wears the new render" % phase)
		for anim: StringName in data.battle_frames.get_animation_names():
			assert_true(sheet.has_animation(anim), "%s: %s" % [phase, anim])


func test_other_characters_keep_their_own_frames() -> void:
	var tough: CharacterData = load("res://data/enemies/tough_guy_a.tres") as CharacterData
	assert_eq(BossArt.frames_for(tough), tough.battle_frames)
	assert_true(not BossArt.faces_left(tough.battle_frames))
