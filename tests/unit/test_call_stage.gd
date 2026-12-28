extends TestCase
## Alex's calls on screen (docs/BACKUP_PLAYBACK.md): one playback interface
## for all ten contacts and Everybody Eats, with the result shown once
## whether the reel plays, repeats or is skipped. The reels are stepped by
## hand; no test waits for real time.

const SCENE: PackedScene = preload("res://src/combat/combat_scene.tscn")
const ALEX: String = "res://data/characters/alex.tres"
const SERGIO: String = "res://data/characters/player.tres"
const STREET: String = "res://data/encounters/pizzeria_street.tres"
const FINISHED: Array[StringName] = [&"site_clearance", &"on_the_house", &"alternate_side_parking"]
const FRAME: float = 1.0 / 60.0
const MAX_FRAMES: int = 3000


func _foe(hp: int, boss: bool = false) -> CharacterData:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, 1, 0, 1, 40, 0)
	data.is_boss = boss
	return data


func _contacts() -> Array[ContactData]:
	return ((load(ALEX) as CharacterData).kit as AlexKitData).contacts


func _index(id: StringName) -> int:
	return _contacts().map(func(c: ContactData) -> StringName: return c.id).find(id)


## Alex (every contact in the book, [param influence] to start) and Sergio
## against [param foes], stepped by hand.
func _scene(foes: Array[CharacterData], influence: int = 6, funeral: bool = false, staged: bool = true) -> CombatScene:
	var alex: CharacterData = (load(ALEX) as CharacterData).duplicate() as CharacterData
	var kit: AlexKitData = alex.kit.duplicate() as AlexKitData
	alex.kit = kit
	alex.base_stats = StatBlock.make(400, 60, 10, 10, 30, 40, 0)
	kit.start_influence = influence
	kit.after_funeral = funeral
	kit.max_equipped = 10
	# A fresh array: the duplicate shares the resource's own, which the lab reads.
	# A fresh array: the duplicate shares the resource's own, which the lab reads.
	kit.equipped = [] as Array[StringName]
	kit.equipped.assign(kit.contacts.map(func(c: ContactData) -> StringName: return c.id))
	var states: Array[CharacterState] = [CharacterState.new(load(SERGIO) as CharacterData), CharacterState.new(alex)]
	for state: CharacterState in states:
		state.take_damage(30)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2002
	var combat: CombatScene = SCENE.instantiate()
	combat.turn_delay = 0.0
	combat.stage_calls = staged
	combat.settings.path = ""
	combat.setup_party([states[1]] as Array[CharacterState])
	combat.setup(foes, states[0], Inventory.new(), rng)
	scratch.add_child(combat)
	combat.set_physics_process(false)
	return combat


func test_the_fixture_leaves_the_shared_phonebook_alone() -> void:
	# Held, so the resource stays cached the way it does across the suite.
	var shared: AlexKitData = (load(ALEX) as CharacterData).kit as AlexKitData
	var before: Array[StringName] = shared.equipped.duplicate()
	_scene([_foe(100)])
	assert_eq(shared.equipped, before, "the data resource is unchanged")


func _alex(combat: CombatScene) -> Combatant:
	return combat.battle.party[1]


func _step(combat: CombatScene) -> void:
	combat._physics_process(FRAME)
	if not combat.is_clock_running():
		await tree.process_frame


## Steps until it is Alex's turn with nothing on screen; everyone else guards.
func _alex_turn(combat: CombatScene) -> bool:
	for i: int in MAX_FRAMES:
		if combat.mode == CombatScene.Mode.COMMAND:
			if combat.battle.get_current_actor() == _alex(combat):
				return true
			combat.battle.guard()
		await _step(combat)
	return false


## Steps until [param stop] says so.
func _until(combat: CombatScene, stop: Callable) -> bool:
	for i: int in MAX_FRAMES:
		if stop.call():
			return true
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.battle.guard()
		await _step(combat)
	return false


func _press(combat: CombatScene, action: StringName) -> void:
	Input.action_press(action)
	for i: int in 4:
		if i == 2:
			Input.action_release(action)
		await tree.physics_frame
		combat._physics_process(FRAME)


func _staging(combat: CombatScene) -> bool:
	return combat._stage.is_playing()


## Every action Alex resolves from now on, in order.
func _record(combat: CombatScene) -> Array[BattleAction]:
	var out: Array[BattleAction] = []
	combat.battle.action_resolved.connect(func(a: BattleAction) -> void:
			if a.actor == _alex(combat):
				out.append(a))
	return out


## Every event the stage reports from now on, in order.
func _events(combat: CombatScene) -> Array[StringName]:
	var out: Array[StringName] = []
	combat._stage.step_shown.connect(func(step: Dictionary) -> void:
			if step["event"] != &"":
				out.append(step["event"] as StringName))
	return out


func _bar(combat: CombatScene, foe: int) -> float:
	return combat._enemy_bars[combat.battle.enemies[foe]].value


# ---- data ----------------------------------------------------------------------

func test_every_contact_plays_through_one_interface() -> void:
	assert_eq(_contacts().size(), 10)
	for contact: ContactData in _contacts():
		var shot: CallShot = CallShot.for_contact(contact.id, contact.ability)
		assert_true(shot.is_sound(), "%s: request, one impact, empty end" % contact.id)
		assert_eq(shot.id, contact.id)
		assert_eq(ResourceLoader.exists(CallShot.DATA + contact.id + ".tres"), FINISHED.has(contact.id),
				"%s finished or placeholder" % contact.id)
		for quick: bool in [false, true]:
			assert_eq(shot.get_request(quick).size() + shot.get_arrival(quick).size(), shot.get_frames(quick).size(),
					"%s splits cleanly" % contact.id)


func test_finished_calls_match_the_art_manifest() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/art05/manifest.json"))
	var backup: Dictionary = manifest["backup"]
	for id: String in backup["seq"]:
		var seq: Dictionary = backup["seq"][id]
		var shot: CallShot = load(CallShot.DATA + id + ".tres")
		var frames: Array = seq["frames"]
		assert_eq(shot.frames.size(), frames.size(), id)
		assert_eq(Array(shot.short), (seq["short"] as Array).map(func(n: float) -> int: return int(n)), id)
		for i: int in frames.size():
			var frame: Dictionary = frames[i]
			assert_eq(shot.frames[i]["ms"], int(frame["ms"] as float), "%s %d" % [id, i])
			assert_eq((shot.frames[i]["ops"] as Array).size(), (frame["ops"] as Array).size(), "%s %d" % [id, i])
			for op: Dictionary in shot.frames[i]["ops"]:
				var key: String = op["key"] as StringName
				assert_true(ResourceLoader.exists(CallStage.ART + key + ".png"), key)
				var pivot: Array = backup["pivots"][key]
				assert_eq(shot.pivots[StringName(key)], Vector2(pivot[0] as float, pivot[1] as float), key)


# ---- playback ------------------------------------------------------------------

func test_a_heal_plays_request_words_arrival_then_shows_once() -> void:
	var combat: CombatScene = _scene([_foe(900)])
	assert_true(await _alex_turn(combat))
	var alex: Combatant = _alex(combat)
	var kit := alex.kit as AlexKit
	var events: Array[StringName] = _events(combat)
	var row: Dictionary = combat._party_rows[combat.battle.party[0]]
	var shown: float = (row["hp"] as ProgressBar).value
	var sprite: Node2D = combat._sprites[alex]
	combat.battle.use_signature(_index(&"on_the_house"))
	assert_eq(kit.influence, 4, "paid when it was made")
	var health: int = combat.battle.party[0].state.health
	assert_true(health > shown, "the battle has already healed him")
	assert_true(combat._stage.is_phone_up(), "the phone comes out first")
	assert_eq(sprite.self_modulate.a, 0.0, "in place of his pose")
	assert_true(not combat.is_clock_running(), "battle time is stopped")
	var gauge: float = combat.battle.get_gauge(combat.battle.enemies[0])
	assert_true(await _until(combat, func() -> bool: return combat._cut_in.visible))
	assert_eq(events, [&"connected"] as Array[StringName], "someone picked up before he talks")
	assert_eq(combat._cut_in_text.text, "It's me. My father needs a favor.")
	assert_true(await _until(combat, func() -> bool: return not combat._cut_in.visible))
	assert_eq((row["hp"] as ProgressBar).value, shown, "nothing shows before the coffee lands")
	assert_true(await _until(combat, func() -> bool: return events.has(&"impact")))
	assert_eq((row["hp"] as ProgressBar).value, float(health))
	assert_true(combat.get_message().contains("recovers"), combat.get_message())
	var rings: Array[Dictionary] = combat._stage.get_layers().filter(
			func(l: Dictionary) -> bool: return l["key"] == &"heal0")
	assert_eq(rings.size(), 2, "one ring each for the two who are here, none for empty places")
	assert_eq(combat.battle.get_gauge(combat.battle.enemies[0]), gauge, "the reel cost no battle time")
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_eq(events, [&"connected", &"impact", &"clear"] as Array[StringName])
	assert_true(not combat._stage.is_phone_up())
	assert_eq(sprite.self_modulate.a, 1.0, "his own sprite is back")
	assert_eq(kit.influence, 4, "and nothing was charged again")


func test_a_charged_group_call_keeps_its_wait_between_phone_and_arrival() -> void:
	var combat: CombatScene = _scene([_foe(900), _foe(900)])
	assert_true(await _alex_turn(combat))
	var alex: Combatant = _alex(combat)
	var kit := alex.kit as AlexKit
	var actions: Array[BattleAction] = _record(combat)
	var events: Array[StringName] = _events(combat)
	combat.battle.use_signature(_index(&"site_clearance"))
	assert_true(combat._stage.is_phone_up())
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_eq(events, [&"connected", &"clear"] as Array[StringName], "the request is all that plays")
	assert_eq(combat.get_cut_in_log(), PackedStringArray(["Alex: It's me. My father needs a favor."]))
	assert_eq(kit.influence, 6, "a charge pays when it goes off, as before")
	assert_true(combat.battle.is_charging(alex), "the wait is the battle's")
	assert_eq(combat._sprites[alex].call(&"get_pose"), &"call", "still on the phone")
	assert_true(await _until(combat, func() -> bool: return actions.size() == 2))
	assert_eq(kit.influence, 3, "paid once")
	assert_eq(_bar(combat, 0), 900.0)
	assert_true(await _until(combat, func() -> bool: return events.count(&"impact") == 1))
	assert_true(_bar(combat, 0) < 900.0 and _bar(combat, 1) < 900.0, "both take it at the impact")
	var drill: Dictionary = combat._stage.get_layers()[0]
	assert_eq(drill["key"], &"drill")
	assert_eq((drill["rect"] as Rect2).position, Vector2(165 + 102 - 28, 196 + 11 - 62), "line + offset - pivot")
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_eq(combat.get_cut_in_log().size(), 1, "he only says it once")
	assert_eq(actions.map(func(a: BattleAction) -> int: return a.kind),
			[BattleAction.Kind.CHARGE, BattleAction.Kind.CALL], "one request, one call")


func test_the_tow_takes_an_ordinary_foe_and_leaves_a_boss_standing() -> void:
	var combat: CombatScene = _scene([_foe(900), _foe(4000, true)])
	assert_true(await _alex_turn(combat))
	var actions: Array[BattleAction] = _record(combat)
	var tow: int = _index(&"alternate_side_parking")
	var foe: Combatant = combat.battle.enemies[0]
	var sprite: Node2D = combat._sprites[foe]
	var home: Vector2 = sprite.position
	combat.battle.use_signature(tow, foe)
	assert_true(await _until(combat, func() -> bool: return actions.size() == 2))
	assert_true(foe.departed and sprite.visible, "gone from the fight, still standing on screen")
	assert_true(await _until(combat, func() -> bool: return sprite.position != home))
	assert_true(sprite.position.x < home.x and sprite.visible, "dragged off")
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_true(not sprite.visible)
	assert_true(not combat._enemy_names[foe].visible and not combat._enemy_bars[foe].visible, "name and bar go with him")
	assert_eq(sprite.position, home)
	var boss: Combatant = combat.battle.enemies[1]
	var boss_sprite: Node2D = combat._sprites[boss]
	assert_true(await _alex_turn(combat))
	var kit := _alex(combat).kit as AlexKit
	kit.influence = 6
	kit.cooldowns.clear()
	combat.battle.use_signature(tow, boss)
	assert_true(await _until(combat, func() -> bool: return actions.any(func(a: BattleAction) -> bool:
			return a.kind == BattleAction.Kind.CALL and a.target == boss)))
	var at: Vector2 = boss_sprite.position
	while _staging(combat):
		assert_eq(boss_sprite.position, at, "a protected foe never moves")
		await _step(combat)
	assert_true(boss_sprite.visible and not boss.departed)
	assert_true(boss.state.health < 4000, "it only hurt him")


func test_skipping_at_any_step_gives_the_same_fight() -> void:
	for contact: ContactData in _contacts():
		var results: Array[Dictionary] = []
		# -1 has no staging at all, 0 plays through, the rest skip after n frames.
		for skip_after: int in [-1, 0, 1, 40, 90]:
			var combat: CombatScene = _scene([_foe(5000), _foe(5000)], 6, false, skip_after >= 0)
			assert_true(await _alex_turn(combat))
			var actions: Array[BattleAction] = _record(combat)
			var events: Array[StringName] = _events(combat)
			var index: int = _index(contact.id)
			var targets: Array[Combatant] = combat.battle.get_signature_targets(index)
			combat.battle.use_signature(index, targets[0] if contact.ability.is_single_target() else null)
			var frames: int = 0
			while (not actions.any(func(a: BattleAction) -> bool: return a.kind == BattleAction.Kind.CALL)
					or _staging(combat)) and frames < MAX_FRAMES:
				frames += 1
				if skip_after > 0 and frames % skip_after == 0:
					combat._stage.skip(true, 0.0)
				if combat.mode == CombatScene.Mode.COMMAND:
					combat.battle.guard()
				await _step(combat)
			var call: BattleAction = actions.filter(func(a: BattleAction) -> bool:
					return a.kind == BattleAction.Kind.CALL)[0]
			if skip_after >= 0:
				assert_eq(events.count(&"impact"), 1, "%s: one impact (skip %d)" % [contact.id, skip_after])
			# Alex's next turn comes at the same moment of battle time.
			assert_true(await _alex_turn(combat))
			results.append({"amount": call.amount, "influence": (_alex(combat).kit as AlexKit).influence,
					"cooldowns": (_alex(combat).kit as AlexKit).cooldowns.duplicate(),
					"clock": snappedf(combat.battle.timeline.get_clock(), 0.001),
					"departed": combat.battle.enemies.map(func(e: Combatant) -> bool: return e.departed),
					"health": combat.battle.get_everyone().map(func(c: Combatant) -> int: return c.state.health)})
			combat.free()
		for i: int in range(1, results.size()):
			assert_eq(results[i], results[0], "%s, variant %d" % [contact.id, i])


func test_a_skip_never_loses_words_not_yet_heard() -> void:
	var combat: CombatScene = _scene([_foe(900)], 6, true)
	assert_true(await _alex_turn(combat))
	combat.battle.use_signature(_index(&"sunday_ride"))
	combat._stage.skip(true, 0.0)
	assert_eq(combat._cut_in_text.text, "It's me,")
	combat._stage.skip(true, 0.0)
	assert_eq(combat._cut_in_text.text, "Yeah, kid. Where are you?")
	combat._stage.skip(true, 500.0)
	assert_true(not combat._cut_in.visible)
	assert_eq(combat._stage.get_step()["event"], &"clear")
	assert_true(_bar(combat, 0) < 900.0, "the result is up")
	assert_true(_staging(combat), "long enough to read")
	combat._stage.skip(false, 500.0)
	assert_true(not _staging(combat))
	assert_true(await _alex_turn(combat))
	(_alex(combat).kit as AlexKit).influence = 6
	combat.battle.use_signature(_index(&"site_clearance"))
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_eq(combat.get_cut_in_log().size(), 2, "the answer came once")


func test_interact_and_cancel_skip_but_never_pick_a_command() -> void:
	for action: StringName in [&"interact", &"cancel"]:
		var combat: CombatScene = _scene([_foe(5000)])
		assert_true(await _alex_turn(combat))
		combat.battle.use_signature(_index(&"sunday_ride"))
		var actions: Array[BattleAction] = _record(combat)
		await _press(combat, action)
		assert_true(combat._cut_in.visible, "%s stops at the new line" % action)
		await _press(combat, action)
		assert_true(not combat._cut_in.visible, "%s moves on from it" % action)
		assert_eq(_bar(combat, 0) == 5000.0, action == &"interact", "Interact goes a beat at a time (%s)" % action)
		if action == &"interact":
			await _press(combat, action)
		assert_true(_bar(combat, 0) < 5000.0)
		assert_eq(actions.size(), 0, "no command slipped through")
		combat.free()


func test_after_the_funeral_a_charged_first_call_is_answered_on_the_phone() -> void:
	var combat: CombatScene = _scene([_foe(900)], 6, true)
	assert_true(await _alex_turn(combat))
	var actions: Array[BattleAction] = _record(combat)
	combat.battle.use_signature(_index(&"site_clearance"))
	assert_eq(actions[0].cut_ins.size(), 2, "with the request")
	assert_true(await _until(combat, func() -> bool: return actions.size() == 2 and not _staging(combat)))
	assert_eq(actions[1].cut_ins.size(), 0, "not again when they arrive")


func test_a_repeat_is_shorter() -> void:
	var combat: CombatScene = _scene([_foe(5000)])
	assert_true(await _alex_turn(combat))
	var call := func() -> int:
		(_alex(combat).kit as AlexKit).influence = 6
		(_alex(combat).kit as AlexKit).cooldowns.clear()
		combat.battle.use_signature(_index(&"on_the_house"))
		var total: int = 0
		for step: Dictionary in combat._stage._steps:
			if (step["line"] as Dictionary).is_empty():
				total += step["ms"] as int
		return total
	assert_eq(call.call(), 1490)
	assert_true(await _alex_turn(combat))
	assert_eq(call.call(), 80 + 100 + 100 + 110 + 90 + 110)


func test_everybody_eats_brings_all_six_and_lands_once() -> void:
	for skip: int in 3:
		var combat: CombatScene = _scene([_foe(5000), _foe(5000)])
		assert_true(await _alex_turn(combat))
		(_alex(combat).kit as AlexKit).kit().max_equipped = 6
		var events: Array[StringName] = _events(combat)
		var captions: Array[String] = []
		var results: Array[String] = []
		combat.battle.action_resolved.connect(func(action: BattleAction) -> void:
			if &"convoy" in action.effects:
				results.append(CombatScene.convoy_summary(action)))
		combat._stage.step_shown.connect(func(step: Dictionary) -> void:
				if step["caption"] != "" and not captions.has(step["caption"] as String):
					captions.append(step["caption"] as String))
		combat.battle.use_ultimate()
		assert_eq(_bar(combat, 0), 5000.0, "nothing yet")
		var home: Vector2 = combat._sprites[combat.battle.enemies[0]].position
		var presses: int = 0
		while _staging(combat):
			if skip > 0:
				presses += 1
				combat._stage.skip(skip == 2, 0.0)
				await tree.process_frame
			else:
				await _step(combat)
			assert_eq(combat._sprites[combat.battle.enemies[0]].position, home, "the tow in the chain takes nobody")
		assert_eq(events.count(&"impact"), 1, "one combined result")
		assert_eq(results.size(), 1)
		assert_true(results[0].contains("total damage") and results[0].contains("party HP"))
		assert_true(combat._message.get_theme_font(&"font").get_string_size(results[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x <= 615.0, "convoy fits one row")
		assert_true(_bar(combat, 0) < 5000.0 and _bar(combat, 1) < 5000.0)
		assert_eq((_alex(combat).kit as AlexKit).influence, 0)
		assert_eq(captions.size(), 0 if skip == 2 else 6, "each contact named")
		assert_eq(combat._convoy[0].position.x, -140.0, "the street is clear")
		if skip == 1:
			assert_eq(presses, 9, "line, six contacts, convoy, message")
		elif skip == 2:
			assert_eq(presses, 2, "straight to the result, then done")
		combat.free()


# ---- trouble -------------------------------------------------------------------

## The one line's totals are what the move did to HP, however it is watched
## (PT08-QA-04): one hit per foe and per standing ally, nothing counted twice.
func test_everybody_eats_totals_match_the_hp_that_moved() -> void:
	# [how Sergio starts, how it is watched]
	for case: Array in [["hurt", 0], ["full", 1], ["down", 2]]:
		var tough: CharacterData = _foe(5000)
		tough.base_stats = StatBlock.make(5000, 100, 1, 30, 1, 40, 0)
		var combat: CombatScene = _scene([_foe(5000), tough])
		assert_true(await _alex_turn(combat))
		(_alex(combat).kit as AlexKit).kit().max_equipped = 10
		var sergio: Combatant = combat.battle.party[0]
		if case[0] == "full":
			sergio.state.heal(9999)
		elif case[0] == "down":
			sergio.state.take_damage(9999)
		var fighters: Array[Combatant] = combat.battle.party + combat.battle.enemies
		var before: Array[int] = []
		for who: Combatant in fighters:
			before.append(who.state.health)
		var seen: Array[BattleAction] = []
		combat.battle.action_resolved.connect(func(action: BattleAction) -> void:
			if &"convoy" in action.effects:
				seen.append(action))
		combat.battle.use_ultimate()
		while _staging(combat):
			if case[1] > 0:
				combat._stage.skip(case[1] == 2, 0.0)
				await tree.process_frame
			else:
				await _step(combat)
		assert_eq(seen.size(), 1, "%s: resolved once" % case[0])
		var healed: int = 0
		var damage: int = 0
		var boosted: int = 0
		var targets: Array[Combatant] = []
		for hit: BattleAction.Hit in seen[0].hits:
			assert_true(not targets.has(hit.target), "%s: one hit each" % case[0])
			targets.append(hit.target)
			assert_true(hit.stamina == 0 and not hit.revived, "the move grants no SP or revival")
			if hit.target.is_party() and not hit.statuses_added.is_empty():
				boosted += 1
		for i: int in fighters.size():
			if fighters[i].is_party():
				healed += fighters[i].state.health - before[i]
			else:
				damage += before[i] - fighters[i].state.health
		var line: String = CombatScene.convoy_summary(seen[0])
		assert_true(damage > 0 and line.contains("%d total damage" % damage), "%s: %s for %d" % [case[0], line, damage])
		assert_true(line.contains("+%d party HP" % healed), "%s: %s for %d" % [case[0], line, healed])
		assert_true(boosted == 0 or line.contains("%d boosted" % boosted), line)
		assert_eq(targets.has(sergio), case[0] != "down", "%s: the downed are left out" % case[0])
		assert_true(before[2] - combat.battle.enemies[0].state.health > before[3] - combat.battle.enemies[1].state.health,
				"%s: the tougher one takes less" % case[0])
		combat.free()


func test_missing_art_leaves_layers_out_and_still_lands() -> void:
	var combat: CombatScene = _scene([_foe(900)])
	assert_true(await _alex_turn(combat))
	for key: StringName in [&"phone0", &"phone1", &"phone2", &"ring0", &"ring1", &"ring2", &"server", &"coffee"]:
		combat._stage._art[key] = null
	var events: Array[StringName] = _events(combat)
	combat.battle.use_signature(_index(&"on_the_house"))
	assert_true(not combat._stage.is_phone_up())
	assert_eq(combat._sprites[_alex(combat)].self_modulate.a, 1.0, "he keeps his own pose")
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	assert_eq(events, [&"connected", &"impact", &"clear"] as Array[StringName])


func test_alex_going_down_mid_wait_cancels_the_call_unpaid() -> void:
	var combat: CombatScene = _scene([_foe(900)])
	assert_true(await _alex_turn(combat))
	var alex: Combatant = _alex(combat)
	var actions: Array[BattleAction] = _record(combat)
	combat.battle.use_signature(_index(&"site_clearance"))
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	alex.state.take_damage(9999)
	combat.battle._collect_knockouts(BattleAction.new(BattleAction.Kind.ATTACK, combat.battle.enemies[0], alex))
	for i: int in 600:
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.battle.guard()
		await _step(combat)
	assert_eq(actions.size(), 1, "the crew never came")
	assert_eq((alex.kit as AlexKit).influence, 6, "and nobody was owed")
	assert_true(not combat._stage.is_phone_up() and not _staging(combat))


func test_a_target_gone_before_arrival_sends_them_to_the_next_one() -> void:
	var combat: CombatScene = _scene([_foe(900), _foe(900)])
	assert_true(await _alex_turn(combat))
	var actions: Array[BattleAction] = _record(combat)
	combat.battle.use_signature(_index(&"alternate_side_parking"), combat.battle.enemies[0])
	assert_true(await _until(combat, func() -> bool: return not _staging(combat)))
	combat.battle.depart(combat.battle.enemies[0])
	assert_true(await _until(combat, func() -> bool: return actions.size() == 2))
	assert_eq(combat._stage.get_points(&"target"), [Vector2(120, 196)] as Array[Vector2], "aimed where they went")
	assert_true(await _until(combat, func() -> bool: return combat.mode == CombatScene.Mode.ENDED))
	assert_eq(combat.battle.outcome, Battle.Outcome.VICTORY)


func test_a_lost_turn_behind_a_call_waits_for_it() -> void:
	var combat: CombatScene = _scene([_foe(900)])
	assert_true(await _alex_turn(combat))
	var sergio: Combatant = combat.battle.party[0]
	combat.battle.use_signature(_index(&"sunday_ride"))
	var lost := BattleAction.new(BattleAction.Kind.LOST_TURN, sergio, sergio)
	combat._on_action(lost)
	assert_true(not combat.get_message().contains("loses the turn"))
	assert_true(await _until(combat, func() -> bool: return combat.get_message().contains("loses the turn")))
	assert_true(not _staging(combat))


func test_a_call_that_ends_the_fight_pays_and_reports_once() -> void:
	for skipped: bool in [false, true]:
		GameState.reset()
		GameState.start_encounter(load(STREET) as EncounterData, Vector2.ZERO, Vector2.DOWN)
		var combat: CombatScene = SCENE.instantiate()
		combat.turn_delay = 0.0
		combat.stage_calls = true
		combat.settings.path = ""
		scratch.add_child(combat)
		combat.finished.disconnect(combat._leave)
		combat.set_physics_process(false)
		# The crew can miss like anyone else (about 1 time in 240 here), and this
		# test needs them to land: fixed rolls.
		combat.battle._rng.seed = 1
		for foe: Combatant in combat.battle.enemies:
			foe.state.health = 1
		var alex: Combatant = combat.battle.party[1]
		assert_true(await _alex_turn(combat))
		var index: int = (alex.kit as AlexKit).kit().get_equipped().map(
				func(c: ContactData) -> StringName: return c.id).find(&"site_clearance")
		(alex.kit as AlexKit).influence = 6
		var ends: Array[int] = []
		combat.battle.ended.connect(func(o: Battle.Outcome) -> void: ends.append(o))
		combat.battle.use_signature(index)
		assert_true(await _until(combat, func() -> bool: return combat.battle.is_over()))
		assert_true(_staging(combat) and combat.results_screen == null, "the crew finishes first")
		assert_eq(GameState.player.xp, 0, "nothing is paid while it plays")
		if skipped:
			combat._stage.skip(true, 0.0)
		assert_true(await _until(combat, func() -> bool: return combat.mode == CombatScene.Mode.ENDED))
		assert_eq(ends, [Battle.Outcome.VICTORY] as Array[int])
		assert_true(combat.results_screen != null and combat.results_screen.results.is_win())
		assert_eq(combat.results_screen.results.get_member(&"player").xp_gained, GameState.player.xp)
		assert_eq(GameState.player.xp, 40, "once")
		assert_true(GameState.take_results() == null, "one record, and the screen has it")
		combat.free()
	GameState.reset()
	MusicManager.end_battle(true, true)


func test_layers_stay_above_the_party_panel() -> void:
	for contact: ContactData in _contacts():
		var shot: CallShot = CallShot.for_contact(contact.id, contact.ability)
		var stage := CallStage.new()
		scratch.add_child(stage)
		stage.caller = Node2D.new()
		stage.add_child(stage.caller)
		stage.caller.position = Vector2(518, 246)
		for y: int in [173, 250]:
			var foe := Node2D.new()
			foe.position = Vector2(210, y)
			stage.add_child(foe)
			stage.foes.append(foe)
		stage.allies.append(stage.caller)
		var reel := CallReel.new()
		reel.add_frames(shot, shot.get_frames(false))
		reel.close(0.0)
		stage.play(reel)
		while stage.is_playing():
			for layer: Dictionary in stage.get_layers():
				assert_true(CallStage.BOUNDS.encloses(layer["rect"] as Rect2), "%s %s" % [contact.id, layer])
			stage.advance(10.0)
		stage.free()
