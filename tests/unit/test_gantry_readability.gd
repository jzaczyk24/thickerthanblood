extends TestCase
## Gantry readability (balance pass, 2026-12-20): full status names on the
## party rows, what's on Volkov, an announced move's window, and the words a
## working counter floats. None of it names the answer.

const ST: String = "res://data/statuses/"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.cancel_transition()
	MusicManager.stop(0.0)
	GameState.reset()


func _finale(preset: StringName) -> GantryFinale:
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


func test_party_rows_show_full_status_names() -> void:
	var finale: GantryFinale = await _finale(&"main_story")
	var combat: CombatScene = finale.combat
	var alex: Combatant = combat.battle.party[1]
	alex.add_status(load(ST + "kits/scene_safe.tres"), combat.battle.party[3])
	alex.add_status(load(ST + "gantry/volkov_disoriented.tres"), combat.battle.enemies[0])
	combat._refresh()
	var shown: String = (combat._party_rows[alex]["statuses"] as Label).text
	for effect: StatusEffect in alex.statuses:
		var name: String = effect.data.display_name.trim_prefix("PLACEHOLDER ")
		assert_true(shown.contains(name), "'%s' shown whole in '%s'" % [name, shown])
	assert_true(not (combat._party_rows[alex]["numbers"] as Label).text.contains("Scen"), "no four-letter cuts")
	finale.queue_free()


func test_every_gantry_status_fits_its_line() -> void:
	# Three of the longest names at once still fit the status line's width.
	var finale: GantryFinale = await _finale(&"main_story")
	var combat: CombatScene = finale.combat
	var names: Array[String] = []
	for dir: String in ["kits/", "gantry/"]:
		for file: String in DirAccess.get_files_at(ST + dir):
			if file.ends_with(".tres"):
				names.append((load(ST + dir + file) as StatusData).display_name)
	names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var label: Label = combat._party_rows[combat.battle.party[0]]["statuses"]
	var font: Font = label.get_theme_font(&"font")
	var size: int = label.get_theme_font_size(&"font_size")
	var widest: float = font.get_string_size(", ".join(names.slice(0, 3)), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	print("WIDEST %.0f %s" % [widest, ", ".join(names.slice(0, 3))])
	assert_true(widest <= CombatScene.STATUS_WIDTH, "three longest: %.0f px" % widest)
	finale.queue_free()


func test_hud_shows_his_state_and_the_window_without_advice() -> void:
	var finale: GantryFinale = await _finale(&"phase_iii")
	var hud: BossHud = finale.combat.boss_hud
	var battle: Battle = finale.combat.battle
	var boss: Combatant = battle.enemies[0]
	var darius: Combatant = battle.party[2]
	boss.add_status(load(ST + "kits/slowed.tres"), darius)
	boss.commitment = {"ability": (boss.kit as VolkovKit).move(&"volkov_neutralize"), "target": darius,
			"at": battle.firearms.party_decisions, "need": 2, "marks": [darius] as Array[Combatant]}
	hud.refresh()
	assert_true(hud._state.text.contains("Slowed"), hud._state.text)
	assert_true(hud._intent.text.contains("lands after 2 more party moves"), hud._intent.text)
	boss.commitment["need"] = 0
	hud.refresh()
	assert_true(hud._intent.text.contains("lands on his next turn"), hud._intent.text)
	for word: String in ["Guard", "guard", "cover", "Cover", "should", "use "]:
		assert_true(not hud._intent.text.contains(word), "no advice: '%s'" % word)
	finale.queue_free()


func test_a_disrupted_plan_shows_in_movement_i() -> void:
	var finale: GantryFinale = await _finale(&"main_story")
	var hud: BossHud = finale.combat.boss_hud
	(hud.kit as VolkovKit).disruptions = 2
	hud.refresh()
	assert_true(hud._state.text.contains("plan disrupted x2"), hud._state.text)
	finale.queue_free()


func test_an_opening_shows_on_his_name() -> void:
	var finale: GantryFinale = await _finale(&"main_story")
	var combat: CombatScene = finale.combat
	var boss: Combatant = combat.battle.enemies[0]
	boss.exposed = true
	combat._refresh()
	assert_true(combat._enemy_names[boss].text.contains("OPEN"))
	boss.exposed = false
	combat._refresh()
	assert_true(not combat._enemy_names[boss].text.contains("OPEN"))
	finale.queue_free()


func test_a_working_counter_floats_a_word_where_it_happened() -> void:
	var fight: Battle = GantrySetup.build(GantrySetup.load_preset(&"main_story"), -1, -1).make_battle(1000)
	fight.start()
	var kit: VolkovKit = fight.enemies[0].kit as VolkovKit
	var darius: Combatant = fight.party[2]
	var blow := BattleAction.new(BattleAction.Kind.SPECIAL, fight.enemies[0], darius)
	blow.ability = kit.move(&"volkov_exploit")
	var hit := BattleAction.Hit.new(darius)
	hit.damage = 20
	hit.intercepted_for = fight.party[1]
	blow.add_hit(hit)
	kit.on_action(blow)
	assert_eq(blow.field_notes.size(), 1)
	assert_eq(blow.field_notes[0]["on"], fight.enemies[0])
	assert_eq(blow.field_notes[0]["text"], "Open")
