extends TestCase
const IDS: Array[String] = ["mastery_flushing_1","mastery_flushing_2","mastery_flushing_3","mastery_flushing_4","mastery_jackson_heights","mastery_jamaica","mastery_lic","mastery_whitestone","retired_boxer","sparring_partner","wrestler_1","wrestler_2","wrestler_3","wrestling_champion"]
const SIGNATURES: Array[String] = ["side_kick","body_hook","roundhouse","knee","hammer","uppercut","shove","overhand","hook","cross","tackle","clothesline","elbow","bear_hug"]


func test_each_challenge_sheet_has_seven_distinct_left_facing_poses() -> void:
	assert_eq(IDS.size(), BossArt.CHALLENGE.size())
	for i: int in IDS.size():
		assert_true(BossArt.CHALLENGE.has(StringName(IDS[i])))
		var boss := load("res://data/enemies/challenges/%s.tres" % IDS[i]) as CharacterData
		var sheet: SpriteFrames = BossArt.frames_for(boss)
		assert_true(BossArt.faces_left(sheet))
		assert_eq(BossArt.face_for(boss).get_size(), Vector2(32, 32))
		var sprite := DirectionalSprite.new()
		sprite.map_scaled = false
		sprite.sprite_frames = sheet
		sprite.show_state(Direction8.EAST, false)
		var idle := sheet.get_frame_texture(&"idle_e", 0) as AtlasTexture
		var used: Dictionary = {idle.get_image().get_data(): true}
		assert_eq(idle.get_image().get_used_rect().end.y, BossArt.height_for(boss) - 1)
		for pose: String in ["guard", "strike", "hit", "windup", "winded", "down", SIGNATURES[i]]:
			assert_true(sprite.set_pose(StringName(pose)), pose)
			assert_eq(sprite.animation, StringName("pose_" + pose))
			assert_true(not sprite.flip_h)
			var tex := sheet.get_frame_texture(sprite.animation, 0) as AtlasTexture
			assert_eq(tex.get_size(), Vector2(128, BossArt.height_for(boss)))
			var box: Rect2i = tex.get_image().get_used_rect()
			assert_true(box.size.y >= 25 and box.end.y == BossArt.height_for(boss) - 1, pose + str(box))
			used[tex.get_image().get_data()] = true
			sprite.clear_pose()
			assert_eq(sprite.animation, &"idle_e")
		assert_eq(used.size(), 8)
		sprite.free()
