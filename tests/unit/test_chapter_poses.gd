extends TestCase
## Exercise the resource path used by the DEV gallery, including the portrait crop.

const Preview: GDScript = preload("res://src/dev/boss_preview.gd")
const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const SIGNATURES: Array[String] = ["hard_hat", "uppercut", "cuff", "lean"]


func test_each_chapter_sheet_has_seven_distinct_left_facing_poses() -> void:
	for i: int in BossArt.CHAPTER.size():
		var encounter: EncounterData = Preview.encounter_for(Slices.CHAPTER_PREVIEWS[i])
		var boss: CharacterData = encounter.enemies[0]
		var sheet: SpriteFrames = BossArt.frames_for(boss)
		assert_true(BossArt.faces_left(sheet))
		assert_eq(boss.portrait.get_size(), Vector2(24, 24))
		var sprite := DirectionalSprite.new()
		sprite.map_scaled = false
		sprite.sprite_frames = sheet
		sprite.show_state(Direction8.EAST, false)
		var idle := sheet.get_frame_texture(&"idle_e", 0) as AtlasTexture
		var used: Dictionary = {idle.region.position: true}
		for pose: String in ["guard", "strike", "hit", "windup", "winded", "down", SIGNATURES[i]]:
			assert_true(sprite.set_pose(StringName(pose)), pose)
			assert_eq(sprite.animation, StringName("pose_" + pose))
			assert_true(not sprite.flip_h)
			var tex := sheet.get_frame_texture(sprite.animation, 0) as AtlasTexture
			assert_eq(tex.get_size(), Vector2(128, 64))
			var box: Rect2i = tex.get_image().get_used_rect()
			assert_true(box.size.y >= 25 and box.end.y == 63, pose + str(box))
			used[tex.region.position] = true
			sprite.clear_pose()
			assert_eq(sprite.animation, &"idle_e")
		assert_eq(used.size(), 8)
		sprite.free()
