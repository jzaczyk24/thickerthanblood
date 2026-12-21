extends TestCase
## ADR 0025 in the combat scene: Wait and Active, holding and switching,
## the fixed-step clock and the combat settings. No test waits for real
## time: physics processing is switched off and the scene is ticked by hand.

const SCENE: PackedScene = preload("res://src/combat/combat_scene.tscn")
const TEMP_SETTINGS: String = "user://test_combat_settings.cfg"

var inventory: Inventory
var log_lines: PackedStringArray = []


func before_each() -> void:
	inventory = Inventory.new()
	log_lines = PackedStringArray()


func after_each() -> void:
	if FileAccess.file_exists(TEMP_SETTINGS):
		DirAccess.remove_absolute(TEMP_SETTINGS)


func _character(name: String, health: int, attack: int, speed: int) -> CharacterData:
	var stats := StatBlock.new()
	stats.max_health = health
	stats.max_stamina = 10
	stats.attack = attack
	stats.speed = speed
	var data := CharacterData.new()
	data.display_name = name
	data.base_stats = stats
	return data


## A fight, ticked by hand: [param party] names and speeds (the first is
## the player), one enemy.
func _scene(party: Array[Vector2i], enemy_speed: int, mode: CombatSettings.Mode, speed: int = 3,
		player_attack: int = 12, enemy_health: int = 300) -> CombatScene:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var states: Array[CharacterState] = []
	for i: int in party.size():
		states.append(CharacterState.new(_character("Hero%d" % i, 900, player_attack, party[i].x)))
	var combat: CombatScene = SCENE.instantiate()
	combat.turn_delay = 0.0
	combat.settings.path = ""
	combat.settings.mode = mode
	combat.settings.battle_speed = speed
	var allies: Array[CharacterState] = states.slice(1)
	combat.setup_party(allies)
	combat.setup([_character("Foe", enemy_health, 20, enemy_speed)] as Array[CharacterData], states[0],
			inventory, rng)
	scratch.add_child(combat)
	combat.set_physics_process(false)
	return combat


func _started(combat: CombatScene) -> void:
	for i: int in 10:
		if combat._started:
			return
		await tree.process_frame


## Ticks [param ticks] frames of [param delta], letting presentations (one
## frame each with no turn delay) play out.
func _run(combat: CombatScene, ticks: int, delta: float = 1.0 / 60.0) -> void:
	for i: int in ticks:
		combat._physics_process(delta)
		if not combat.is_clock_running():
			await tree.process_frame


## Ticks until the command menu is up (or the fight ends).
func _to_command(combat: CombatScene, delta: float = 1.0 / 60.0, limit: int = 20000) -> bool:
	for i: int in limit:
		if combat.mode == CombatScene.Mode.COMMAND:
			return true
		if combat.mode == CombatScene.Mode.ENDED:
			return false
		combat._physics_process(delta)
		if not combat.is_clock_running():
			await tree.process_frame
	return combat.mode == CombatScene.Mode.COMMAND


func test_wait_mode_freezes_the_clock_with_a_menu_open_and_hold_resumes_it() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.WAIT)
	await _started(combat)
	assert_true(await _to_command(combat), "the hero fills first and the menu opens")
	var foe: Combatant = combat.battle.enemies[0]
	var before: float = combat.battle.get_gauge(foe)
	assert_eq(combat.get_clock_indicator(), "WAIT", "the WAIT indicator shows while the menu holds time")
	await _run(combat, 240)
	assert_eq(combat.battle.get_gauge(foe), before, "no time passes behind an open menu")
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	combat.hold()
	assert_eq(combat.get_message(), "Hero0 holds.")
	assert_eq(combat.mode, CombatScene.Mode.WAITING)
	assert_eq(combat.get_clock_indicator(), "", "no indicator once the clock runs")
	await _run(combat, 60)
	assert_true(combat.battle.get_gauge(foe) > before, "time runs with the hero still ready")
	assert_true(combat.battle.ready_party.has(combat.battle.party[0]), "still ready")
	assert_eq(combat.mode, CombatScene.Mode.WAITING, "the menu stays closed while held")
	combat.reopen_menu()
	assert_eq(combat.mode, CombatScene.Mode.COMMAND, "Interact brings the menu back")


func test_active_mode_runs_the_clock_with_a_menu_open() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.ACTIVE)
	await _started(combat)
	assert_true(await _to_command(combat))
	var foe: Combatant = combat.battle.enemies[0]
	var before: float = combat.battle.get_gauge(foe)
	assert_eq(combat.get_clock_indicator(), "ACTIVE")
	await _run(combat, 120)
	assert_eq(combat.mode, CombatScene.Mode.COMMAND, "the menu stays up")
	assert_true(combat.battle.get_gauge(foe) > before, "time passes behind the menu")


func test_active_mode_enemy_acts_over_an_open_menu_then_the_menu_returns() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0)], 4, CombatSettings.Mode.ACTIVE)
	await _started(combat)
	assert_true(await _to_command(combat))
	var hidden: bool = false
	var seen: Dictionary = {"acted": false}
	combat.battle.action_resolved.connect(func(a: BattleAction) -> void:
			if a.actor == combat.battle.enemies[0]:
				seen["acted"] = true)
	for i: int in 4000:
		if seen["acted"] and combat.mode == CombatScene.Mode.COMMAND:
			break
		if combat.mode == CombatScene.Mode.WAITING:
			hidden = true
		combat._physics_process(1.0 / 60.0)
		if not combat.is_clock_running():
			await tree.process_frame
	assert_true(seen["acted"], "the foe struck")
	assert_true(hidden, "the menu stepped aside for it")
	assert_eq(combat.mode, CombatScene.Mode.COMMAND, "and came back at the top")
	assert_eq(combat.battle.get_current_actor(), combat.battle.party[0])


func test_switching_between_ready_members() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0), Vector2i(10, 0)], 2, CombatSettings.Mode.ACTIVE)
	await _started(combat)
	assert_true(await _to_command(combat))
	await _run(combat, 30)
	assert_eq(combat.battle.ready_party.size(), 2, "both gauges are full")
	var first: Combatant = combat.battle.get_current_actor()
	assert_eq(combat._menu_title.text, first.get_display_name(), "the title names whose command it is")
	combat.switch_member()
	var second: Combatant = combat.battle.get_current_actor()
	assert_true(second != first and combat.battle.ready_party.has(second), "the other member is picked")
	assert_eq(combat._menu_title.text, second.get_display_name())
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	combat.switch_member()
	assert_eq(combat.battle.get_current_actor(), first, "it cycles back")
	var events: Array[InputEvent] = InputMap.action_get_events(&"battle_switch")
	var key: bool = false
	var pad: bool = false
	for event: InputEvent in events:
		key = key or (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_TAB)
		pad = pad or (event is InputEventJoypadButton
				and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER)
	assert_true(key and pad, "Tab and the right shoulder")


func test_holding_one_ready_member_while_another_acts() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0), Vector2i(10, 0)], 2, CombatSettings.Mode.WAIT)
	await _started(combat)
	assert_true(await _to_command(combat))
	var first: Combatant = combat.battle.get_current_actor()
	combat.hold()
	assert_true(await _to_command(combat), "the other member's menu opens")
	var second: Combatant = combat.battle.get_current_actor()
	assert_true(second != first, "not the held one")
	assert_true(combat.battle.ready_party.has(first), "the held member is still ready")
	combat.choose(0)
	await _run(combat, 3)
	assert_true(combat.battle.ready_party.has(first), "still waiting after the other acted")
	assert_eq(combat.mode, CombatScene.Mode.WAITING, "the held member's menu doesn't pop back up")
	combat.reopen_menu()
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	assert_eq(combat.battle.get_current_actor(), first)


## One seeded fight with a fixed policy (always attack), returns what happened.
func _fight(speed: int, delta: float) -> PackedStringArray:
	var combat: CombatScene = _scene([Vector2i(10, 0), Vector2i(8, 0)], 6, CombatSettings.Mode.WAIT, speed, 40, 260)
	var lines := PackedStringArray()
	await _started(combat)
	combat.battle.action_resolved.connect(func(a: BattleAction) -> void:
			lines.append(CombatScene.describe(a)))
	for i: int in 200:
		if not await _to_command(combat, delta):
			break
		combat.choose(0)
	lines.append("outcome %d" % combat.battle.outcome)
	combat.free()
	return lines


func test_battle_speed_changes_pacing_not_outcomes() -> void:
	var slow: PackedStringArray = await _fight(1, 1.0 / 60.0)
	var fast: PackedStringArray = await _fight(5, 1.0 / 60.0)
	assert_true(slow.size() > 4, "a real fight happened")
	assert_eq(slow, fast, "same actions, same numbers")
	var a: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.WAIT, 1)
	var b: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.WAIT, 5)
	await _started(a)
	await _started(b)
	a.fast_forward(60)
	b.fast_forward(60)
	assert_true(b.battle.get_gauge(b.battle.party[0]) > a.battle.get_gauge(a.battle.party[0]) * 2.0,
			"speed 5 fills gauges faster per real second")


func test_frame_rate_does_not_change_the_fight() -> void:
	var coarse: PackedStringArray = await _fight(3, 1.0 / 30.0)
	var fine: PackedStringArray = await _fight(3, 1.0 / 144.0)
	assert_true(coarse.size() > 4)
	assert_eq(coarse, fine, "30 fps and 144 fps play the same battle")


func test_a_long_frame_runs_at_most_eight_steps() -> void:
	var combat: CombatScene = _scene([Vector2i(1, 0)], 1, CombatSettings.Mode.ACTIVE)
	await _started(combat)
	var foe: Combatant = combat.battle.enemies[0]
	combat._physics_process(5.0)
	var capped: float = combat.battle.get_gauge(foe)
	var eight: CombatScene = _scene([Vector2i(1, 0)], 1, CombatSettings.Mode.ACTIVE)
	await _started(eight)
	for i: int in CombatScene.MAX_STEPS_PER_FRAME:
		eight._physics_process(CombatSettings.FIXED_STEP)
	assert_almost_eq(capped, eight.battle.get_gauge(eight.battle.enemies[0]), 0.000001, "5 s hitch = 8 steps")


func test_settings_round_trip_and_keep_other_sections() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "music_volume", 0.4)
	file.save(TEMP_SETTINGS)
	var saved := CombatSettings.new()
	saved.path = TEMP_SETTINGS
	assert_eq(saved.mode, CombatSettings.Mode.WAIT, "Wait is the default")
	assert_eq(saved.battle_speed, 3, "speed 3 is the default")
	saved.mode = CombatSettings.Mode.ACTIVE
	saved.battle_speed = 5
	saved.save_settings()
	var loaded := CombatSettings.new()
	loaded.path = TEMP_SETTINGS
	loaded.load_settings()
	assert_eq(loaded.mode, CombatSettings.Mode.ACTIVE)
	assert_eq(loaded.battle_speed, 5)
	var after := ConfigFile.new()
	after.load(TEMP_SETTINGS)
	assert_almost_eq(float(after.get_value("audio", "music_volume", 0.0)), 0.4, 0.0001, "other sections kept")
	var wild := ConfigFile.new()
	wild.load(TEMP_SETTINGS)
	wild.set_value("combat", "battle_speed", 99)
	wild.save(TEMP_SETTINGS)
	loaded.load_settings()
	assert_eq(loaded.battle_speed, 5, "clamped to 1..5")


func test_scene_exposes_mode_and_speed_setters() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.WAIT)
	await _started(combat)
	combat.set_mode(CombatSettings.Mode.ACTIVE)
	assert_eq(combat.settings.mode, CombatSettings.Mode.ACTIVE)
	assert_eq(combat.get_clock_indicator(), "ACTIVE")
	combat.set_battle_speed(9)
	assert_eq(combat.settings.battle_speed, 5, "clamped")
	assert_true(combat.settings.units_per_step() > CombatSettings.RATES[2] * CombatSettings.FIXED_STEP)


func test_describe_charge_and_interrupted_hits() -> void:
	var combat: CombatScene = _scene([Vector2i(10, 0)], 3, CombatSettings.Mode.WAIT)
	await _started(combat)
	var hero: Combatant = combat.battle.party[0]
	var foe: Combatant = combat.battle.enemies[0]
	var charge := BattleAction.new(BattleAction.Kind.CHARGE, hero, foe)
	charge.notes.append("Hero0 prepares Haymaker.")
	assert_eq(CombatScene.describe(charge), "Hero0 prepares Haymaker.")
	var hit := BattleAction.new(BattleAction.Kind.ATTACK, hero, foe)
	var h := BattleAction.Hit.new(foe)
	h.interrupted = true
	hit.hits.append(h)
	assert_true(CombatScene.describe(hit).contains("Foe is interrupted."))
