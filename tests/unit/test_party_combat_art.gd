extends TestCase
## Party Combat 02 (PR 130): the four members' battle sheets in every fight,
## and Darius's swapped-field jersey.

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const IDS: Array[String] = ["player", "alex", "darius", "tina"]
const SPECIALS: Dictionary[String, Array] = {"player": ["watch", "intercept"],
		"alex": ["call", "command"], "darius": ["knee", "hold_this"], "tina": ["first_aid", "intervene"]}
const POSES: Array[String] = ["guard", "windup", "strike", "hit", "winded", "down"]


func _member(id: String) -> CharacterData:
	return load("res://data/characters/%s.tres" % id) as CharacterData


func _fight(enemy: CharacterData) -> CombatScene:
	var states: Array[CharacterState] = []
	for id: String in IDS:
		states.append(CharacterState.new(_member(id)))
	var combat: CombatScene = COMBAT.instantiate() as CombatScene
	combat.turn_delay = 0.0
	combat.setup([enemy] as Array[CharacterData], states[0], Inventory.new())
	combat.setup_party(states.slice(1))
	scratch.add_child(combat)
	await physics_frames(5)
	return combat


func test_every_sheet_has_every_pose_at_64_square() -> void:
	for id: String in IDS:
		var frames: SpriteFrames = _member(id).battle_frames
		for pose: String in POSES + SPECIALS[id]:
			assert_true(frames.has_animation("pose_" + pose), "%s: %s" % [id, pose])
		for anim: StringName in frames.get_animation_names():
			for i: int in frames.get_frame_count(anim):
				assert_eq(Vector2i(frames.get_frame_texture(anim, i).get_size()), Vector2i(64, 64),
						"%s %s" % [id, anim])


func test_both_orientations_wear_the_right_sheets_and_stand_down_and_up() -> void:
	var swapped: CharacterData = load("res://data/enemies/challenges/mastery_lic.tres")
	var ordinary: CharacterData = load("res://data/enemies/tough_guy_a.tres")
	var seen: Dictionary[bool, bool] = {}
	for enemy: CharacterData in [swapped, ordinary]:
		var combat: CombatScene = await _fight(enemy)
		seen[combat.mirrored_field] = true
		for member: Combatant in combat.battle.party:
			var id: String = IDS[member.slot]
			var sprite: AnimatedSprite2D = combat._sprites[member]
			var expected: SpriteFrames = member.state.data.battle_frames
			if combat.mirrored_field and id == "darius":
				expected = load("res://assets/combat/party/darius_mirrored_battle.tres")
			assert_eq(sprite.sprite_frames, expected, "%s mirrored=%s" % [id, combat.mirrored_field])
			assert_eq(sprite.scale.x, -1.0 if combat.mirrored_field else 1.0, id)
			assert_eq(sprite.offset.y, -32.0, "%s: feet on the spot" % id)
			for pose: String in POSES + SPECIALS[id]:
				assert_true(sprite.call(&"set_pose", pose), "%s: %s" % [id, pose])
				assert_eq(sprite.animation, StringName("pose_" + pose), id)
			sprite.call(&"clear_pose")
			var health: int = member.state.health
			member.state.health = 0
			combat._refresh()
			assert_eq(sprite.animation, &"pose_down", "%s: out" % id)
			member.state.health = health
			combat._refresh()
			assert_true(sprite.animation != &"pose_down", "%s: back up" % id)
		assert_eq(_member("darius").battle_frames.resource_path,
				"res://assets/combat/party/darius_battle.tres", "shared data untouched")
		combat.free()
	assert_eq(seen.size(), 2, "ordinary and swapped fields")
