extends TestCase
## The signature poses are bound to moves the fighter really has, and a
## handgun pose only ever comes from a draw or a shot.


func _data(id: StringName) -> CharacterData:
	var name: String = String(id)
	var folders: Array[String] = ["", "dev/", "dev/ai/", "challenges/"]
	for folder: String in folders:
		for file: String in [name, name.trim_prefix("dev_")]:
			var path: String = "res://data/enemies/%s%s.tres" % [folder, file]
			if ResourceLoader.exists(path) and (load(path) as CharacterData).id == id:
				return load(path) as CharacterData
	return null


func test_every_signature_has_art_and_a_move_of_its_own() -> void:
	# The 14 challenge opponents and 13 of the 15 ordinary records; the other
	# two are the armed pair, bound to their handguns.
	assert_eq(EnemyPoses.SIGNATURES.size() + EnemyPoses.FIREARM.size(), 29)
	for id: StringName in EnemyPoses.SIGNATURES.keys() + EnemyPoses.FIREARM.keys():
		var data: CharacterData = _data(id)
		assert_true(data != null, String(id))
		if data == null:
			continue
		var entry: Array = EnemyPoses.SIGNATURES.get(id, [EnemyPoses.FIREARM.get(id), []])
		assert_true(BossArt.frames_for(data).has_animation(StringName("pose_%s" % entry[0])), String(id))
		var moves: Array[StringName] = []
		if data.special != null:
			moves.append(data.special.id)
		for move: AbilityData in data.skills:
			moves.append(move.id)
		for move: StringName in entry[1]:
			assert_true(moves.has(move), "%s has no %s" % [id, move])


func test_a_handgun_shows_only_on_a_draw_or_a_shot() -> void:
	for id: StringName in EnemyPoses.FIREARM:
		var actor := Combatant.new(CharacterState.new(_data(id)), false, 0)
		var action := BattleAction.new(BattleAction.Kind.ATTACK, actor, null)
		assert_eq(EnemyPoses.for_action(action), &"")
		action = BattleAction.new(BattleAction.Kind.FIREARM, actor, null)
		action.firearm = &"hesitate"
		assert_eq(EnemyPoses.for_action(action), &"guard")
		for quiet: StringName in [&"reload", &"holster", &"flee", &"surrender"]:
			action.firearm = quiet
			assert_eq(EnemyPoses.for_action(action), &"")
		for shown: StringName in [&"draw", &"fire"]:
			action.firearm = shown
			assert_eq(EnemyPoses.for_action(action), EnemyPoses.FIREARM[id])
