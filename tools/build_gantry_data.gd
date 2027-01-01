extends SceneTree
## Writes the Gantry Plaza final battle (ADR 0021; docs/COMBAT_DESIGN.md
## "Gantry Plaza", docs/STORY_BIBLE.md "Final battle"): Volkov's moves, the
## statuses they use, his three movements (one CharacterData each), the boss
## kit that ties them together, the encounter, the portrait aliases the
## pre-fight dialogue uses and the Gantry lab's presets.
##
## Runs after the rest of the data tools (it reads the loadouts and items):
##   ... build_whitestone_data.gd, build_challenges_data.gd,
##   godot --headless --path . -s res://tools/build_gantry_data.gd
##
## Move names and behaviour come from the design doc. Descriptions say what
## a move does in play terms; every number is a first-pass playtest value
## (tune here). The staging lines are the story bible's, verbatim, except
## those marked PLACEHOLDER.

const MOVES: String = "res://data/abilities/volkov/"
const STATUSES: String = "res://data/statuses/gantry/"
const BOSS: String = "res://data/bosses/volkov/"
const ENCOUNTERS: String = "res://data/encounters/gantry/"
const PRESETS: String = "res://data/gantry/presets/"
const ALIASES: String = "res://assets/portraits/gantry/aliases/"
const PORTRAITS: String = "res://assets/portraits/gantry/128/"
## Baked by tools/bake_volkov_battle.gd from James's three phase sheets.
const BATTLE_FRAMES: String = "res://assets/combat/enemies/volkov/"
## James's night stage under the gantries (art/queens-battlefields).
const MOVEMENT_ART: String = "res://assets/environment/gantry/battle/"
const BACKDROP: String = "res://assets/combat/backgrounds/lic_gantry_final.png"
const LOADOUTS: String = "res://data/loadouts/"
const ITEMS: String = "res://data/items/"

const QUICK: int = AbilityData.Weight.QUICK
const STANDARD: int = AbilityData.Weight.STANDARD
const HEAVY: int = AbilityData.Weight.HEAVY
const ENEMY: int = AbilityData.Target.ENEMY
const ALL: int = AbilityData.Target.ALL_ENEMIES
const SELF: int = AbilityData.Target.SELF

const SERGIO_FRAMES: Array[String] = ["00_rage", "01_clenched", "02_grief", "03_alex", "04_breath",
	"05_smile", "06_focus", "07_resolve"]
const VOLKOV_FRAMES: Array[String] = ["00_composed", "01_amused", "02_irritated", "03_anger",
	"04_disbelief", "05_snarl", "06_shout", "07_desperate"]


func _initialize() -> void:
	for dir: String in [MOVES, STATUSES, BOSS, ENCOUNTERS, PRESETS, ALIASES]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))

	# ---- statuses ----
	var posture := _status("volkov_posture", "Defensive Posture", false, 3, {"vitality_percent": 50},
			"Defense up for three of his turns.")
	var regen := _status("volkov_second_opinion", "Second Opinion", false, 3, {"tick_percent": -2},
			"Recovers 2% of max HP at the end of each turn. Can be stolen.")
	var stance := _status("volkov_calculated_risk", "Calculated Risk", false, 1, {"counter_points": 100},
			"Counters the next single-target physical attack.")
	var assessed := _status("volkov_assessed", "Assessed", true, 3, {"crit_points": -15},
			"Critical chance down.")
	var divided := _status("volkov_divided", "Divided", true, 2, {"strength_percent": -25},
			"Attack down.")
	var initiative := _status("volkov_initiative", "Initiative", false, 6, {"speed_percent": 120},
			"Speed way up. Can be stolen.")
	var disoriented := _status("volkov_disoriented", "Disoriented", true, 3,
			{"accuracy_points": -20, "speed_percent": -35}, "Accuracy and speed down.")
	var pressured := _status("volkov_pressured", "Pressured", true, 3, {"tags": [&"pressured"] as Array[StringName]},
			"Half the SP back from attacks and Guard.")
	var isolated := _status("volkov_isolated", "Isolated", true, 2, {"tags": [&"isolation"] as Array[StringName]},
			"No pair attacks while anyone is isolated.")
	var composure := _status("his_fathers_son", "His Father's Son", false, 1, {"permanent": true,
			"accuracy_points": 15, "recovery_percent": -15, "immune_tags": [&"fear", &"intimidation"] as Array[StringName],
			"tags": [&"composure"] as Array[StringName]},
			"His shoulders settle. His hands lower. Immune to fear and intimidation, more accurate, takes less when he steps in, and SP back for a committed style change once a turn. His turns come back sooner.")

	# ---- I · Just Business ----
	var moves: Dictionary[StringName, AbilityData] = {}
	moves[&"volkov_professional_courtesy"] = _move("volkov_professional_courtesy", "Professional Courtesy",
			SELF, QUICK, {"cleanse": true}, "Cleanses his negative effects.")
	moves[&"volkov_contingency_plan"] = _move("volkov_contingency_plan", "Contingency Plan", SELF, STANDARD,
			{}, "Restores 15% of the current bar. Shown one action ahead.")
	moves[&"volkov_defensive_posture"] = _move("volkov_defensive_posture", "Defensive Posture", SELF, STANDARD,
			{"statuses": [posture] as Array[StatusData]}, "Raises defense for three of his turns.")
	moves[&"volkov_assessment"] = _move("volkov_assessment", "Assessment", ALL, STANDARD,
			{"power_percent": 0, "statuses": [assessed] as Array[StatusData], "counterable": false},
			"Reduces the party's critical rate.")
	moves[&"volkov_divide_and_conquer"] = _move("volkov_divide_and_conquer", "Divide and Conquer", ENEMY,
			STANDARD, {"power_percent": 0, "statuses": [divided] as Array[StatusData], "counterable": false},
			"Lowers attack on the two biggest recent damage dealers.")
	moves[&"volkov_suppression"] = _move("volkov_suppression", "Suppression", ENEMY, QUICK,
			{"power_percent": 0, "counterable": false}, "Drains SP. Attack and Guard stay available.")
	moves[&"volkov_dismissal"] = _move("volkov_dismissal", "Dismissal", ENEMY, STANDARD,
			{"power_percent": 140, "tags": [&"strike"] as Array[StringName]}, "A moderate single-target hit.")
	moves[&"volkov_calculated_risk"] = _move("volkov_calculated_risk", "Calculated Risk", SELF, QUICK,
			{"statuses": [stance] as Array[StatusData]}, "Counters the next physical attack. The stance shows.")
	moves[&"volkov_second_opinion"] = _move("volkov_second_opinion", "Second Opinion", SELF, STANDARD,
			{"statuses": [regen] as Array[StatusData]}, "Visible, stealable regeneration.")

	# ---- II · Collateral Damage ----
	moves[&"volkov_initiative"] = _move("volkov_initiative", "Initiative", SELF, QUICK,
			{"statuses": [initiative] as Array[StatusData]}, "A large, stealable speed increase. Its queue shows before it lands.")
	moves[&"volkov_interruption"] = _move("volkov_interruption", "Interruption", ENEMY, QUICK,
			{"power_percent": 120, "shift_work": 60, "tags": [&"strike"] as Array[StringName]},
			"Pushes one ally back in the queue.")
	moves[&"volkov_disorientation"] = _move("volkov_disorientation", "Disorientation", ENEMY, QUICK,
			{"power_percent": 140, "statuses": [disoriented] as Array[StatusData], "tags": [&"strike"] as Array[StringName]},
			"Lowers accuracy and SPD.")
	moves[&"volkov_follow_through"] = _move("volkov_follow_through", "Follow Through", ENEMY, QUICK,
			{"power_percent": 200, "tags": [&"strike"] as Array[StringName]},
			"An immediate bonus strike against a debuffed target. Fails on a clean one.")
	moves[&"volkov_isolation"] = _move("volkov_isolation", "Isolation", ALL, QUICK,
			{"power_percent": 0, "statuses": [isolated] as Array[StatusData], "counterable": false},
			"Temporarily disables pair attacks.")
	moves[&"volkov_pressure"] = _move("volkov_pressure", "Pressure", ENEMY, QUICK,
			{"power_percent": 80, "statuses": [pressured] as Array[StatusData], "tags": [&"strike"] as Array[StringName]},
			"Reduces stamina recovery.")
	moves[&"volkov_no_time"] = _move("volkov_no_time", "No Time", ENEMY, QUICK,
			{"power_percent": 60, "tags": [&"strike"] as Array[StringName]},
			"Cancels a visibly prepared action. Skipped when there is none.")
	moves[&"volkov_exploit"] = _move("volkov_exploit", "Exploit", ENEMY, STANDARD,
			{"power_percent": 220, "tags": [&"strike"] as Array[StringName]},
			"More damage for each harmful status on the target.")
	moves[&"volkov_field_dressing"] = _move("volkov_field_dressing", "Field Dressing", SELF, STANDARD, {},
			"One small heal per phase.")

	# ---- III · His Father's Son ----
	moves[&"volkov_neutralize"] = _move("volkov_neutralize", "Neutralize", ENEMY, HEAVY,
			{"power_percent": 420, "tags": [&"strike"] as Array[StringName]},
			"A massive, interceptable single-target hit. The target shows and stays locked.")
	moves[&"volkov_follow_up"] = _move("volkov_follow_up", "Follow-Up", ENEMY, STANDARD,
			{"power_percent": 190, "tags": [&"strike"] as Array[StringName]},
			"Punishes a critically wounded survivor on a later action.")
	moves[&"volkov_crossfire"] = _move("volkov_crossfire", "Crossfire", ENEMY, HEAVY,
			{"power_percent": 220, "counterable": false, "tags": [&"strike"] as Array[StringName]},
			"Heavy damage to two marked targets.")
	moves[&"volkov_kill_zone"] = _move("volkov_kill_zone", "Kill Zone", ALL, HEAVY,
			{"power_percent": 230, "counterable": false, "tags": [&"strike"] as Array[StringName]},
			"Heavy damage to the whole party.")
	moves[&"volkov_breakthrough"] = _move("volkov_breakthrough", "Breakthrough", ENEMY, STANDARD,
			{"power_percent": 180, "defense_bypass_percent": 50, "tags": [&"strike"] as Array[StringName]},
			"Ignores part of defense. Guard still matters.")
	moves[&"volkov_last_resort"] = _move("volkov_last_resort", "Last Resort", ALL, HEAVY,
			{"power_percent": 330, "counterable": false, "tags": [&"strike"] as Array[StringName]},
			"A devastating party attack after a full, visible preparation window. Leaves him open afterwards.")
	# Crack Shot (James, 2026-12-20): "low damage but guaranteed to disable an
	# accessory for the rest of the battle". Never misses. PLACEHOLDER: II and
	# III, power 30, every fourth turn.
	moves[&"volkov_crack_shot"] = _move("volkov_crack_shot", "Crack Shot", ENEMY, STANDARD,
			{"power_percent": 30, "never_misses": true, "cooldown_turns": 3, "tags": [&"strike"] as Array[StringName]},
			"One sure shot at a worn accessory he can see: light damage, and the piece is out for the rest of the fight.")

	# ---- the three movements ----
	# Grades C 9, B 12, A 15-17, S 17, S+ 20-22 (party base ATK 8-12); III's
	# numbers sit at the top of their grades so it can put people down.
	var phase_i := _phase_character("volkov_i", StatBlock.make(240, 99, 9, 17, 12, 20, 12),
			[moves[&"volkov_dismissal"], moves[&"volkov_professional_courtesy"], moves[&"volkov_contingency_plan"],
			moves[&"volkov_defensive_posture"], moves[&"volkov_assessment"], moves[&"volkov_divide_and_conquer"],
			moves[&"volkov_suppression"], moves[&"volkov_calculated_risk"], moves[&"volkov_second_opinion"]], 10, 0)
	var phase_ii := _phase_character("volkov_ii", StatBlock.make(200, 99, 18, 12, 20, 17, 12),
			[moves[&"volkov_exploit"], moves[&"volkov_initiative"], moves[&"volkov_interruption"],
			moves[&"volkov_disorientation"], moves[&"volkov_follow_through"], moves[&"volkov_isolation"],
			moves[&"volkov_pressure"], moves[&"volkov_no_time"], moves[&"volkov_field_dressing"],
			moves[&"volkov_crack_shot"]], 25, 10)
	var phase_iii := _phase_character("volkov_iii", StatBlock.make(300, 99, 28, 12, 17, 15, 12),
			[moves[&"volkov_breakthrough"], moves[&"volkov_neutralize"], moves[&"volkov_follow_up"],
			moves[&"volkov_crossfire"], moves[&"volkov_kill_zone"], moves[&"volkov_last_resort"],
			moves[&"volkov_crack_shot"]], 45, 30)

	var i := BossPhaseData.new()
	i.id = &"just_business"
	i.title = "I · Just Business"
	i.character = phase_i
	i.music_cue = &"thicker_than_blood_i_just_business"
	# The score's notes: a hold before the last four bars of I, which build
	# into II. Bars 5-12 repeat; 13-16 lead into II when the bar breaks.
	i.vamp_from_bar = 5
	i.vamp_to_bar = 12
	i.cadence_bar = 13
	i.beats = [0, 1, 2]
	i.beat_below_percent = [67, 34]
	i.closing_lines = PackedStringArray(["Volkov checks the blood on his hand, wipes it off and straightens his tie."])
	i.spares_party = true
	i.stall_cycles = 2
	i.backdrop = load(MOVEMENT_ART + "01_just_business.png")

	var ii := BossPhaseData.new()
	ii.id = &"collateral_damage"
	ii.title = "II · Collateral Damage"
	ii.character = phase_ii
	ii.music_cue = &"thicker_than_blood_ii_collateral_damage"
	ii.beats = [3, 4]
	ii.beat_below_percent = [50]
	ii.opening_lines = PackedStringArray(["ALEX: Sergio."])
	ii.closing_lines = PackedStringArray(["His eyes stay on her."])
	ii.max_streak = 4
	ii.backdrop = load(MOVEMENT_ART + "02_collateral_damage.png")

	var iii := BossPhaseData.new()
	iii.id = &"his_fathers_son"
	iii.title = "III · His Father's Son"
	iii.character = phase_iii
	iii.music_cue = &"thicker_than_blood_iii_his_fathers_son"
	# The score's notes: a hold before bar 25 of III. Bars 17-24 repeat; the
	# cadence from bar 25 is kept for victory.
	iii.vamp_from_bar = 17
	iii.vamp_to_bar = 24
	iii.cadence_bar = 25
	iii.beats = [5, 6, 7]
	iii.backdrop = load(MOVEMENT_ART + "03_his_fathers_son.png")
	iii.beat_below_percent = [67, 34]
	iii.beat_lines = {6: PackedStringArray(["VOLKOV: PLACEHOLDER (he shouts in Russian, the first time he raises his voice)"])}

	var kit := VolkovKitData.new()
	kit.id = &"volkov"
	kit.signature_name = ""
	kit.phases = [i, ii, iii] as Array[BossPhaseData]
	kit.moves = moves
	kit.composure_status = composure
	kit.left_name = "Sergio"
	kit.right_name = "Volkov"
	for n: int in 8:
		kit.left_frames.append(PORTRAITS + "sergio_battle_%s.png" % SERGIO_FRAMES[n])
		kit.right_frames.append(PORTRAITS + "volkov_battle_%s.png" % VOLKOV_FRAMES[n])
	_save(kit, BOSS + "volkov_kit.tres")

	# The encounter's enemy: phase I's numbers with the kit on top.
	var volkov: CharacterData = phase_i.duplicate() as CharacterData
	volkov.id = &"volkov"
	volkov.kit = kit
	_save(volkov, BOSS + "volkov.tres")

	var encounter := EncounterData.new()
	encounter.id = &"gantry_volkov"
	encounter.enemies = [volkov] as Array[CharacterData]
	encounter.music_cue = i.music_cue
	encounter.restore_music_after = false
	encounter.terms_possible = false
	encounter.backdrop = load(BACKDROP)
	_save(encounter, ENCOUNTERS + "volkov.tres")

	_aliases()
	_presets()
	print("Gantry data written.")
	quit()


func _status(id_: String, title: String, harmful: bool, turns: int, fields: Dictionary, about: String) -> StatusData:
	var status := StatusData.new()
	status.id = StringName(id_)
	status.display_name = title
	status.description = about
	status.harmful = harmful
	status.duration = turns
	for key: String in fields:
		status.set(key, fields[key])
	_save(status, STATUSES + id_ + ".tres")
	return status


func _move(id_: String, title: String, target: int, weight: int, fields: Dictionary, about: String) -> AbilityData:
	var move := AbilityData.new()
	move.id = StringName(id_)
	move.display_name = title
	move.description = about
	move.target = target as AbilityData.Target
	move.weight = weight as AbilityData.Weight
	move.power_percent = 0
	for key: String in fields:
		move.set(key, fields[key])
	_save(move, MOVES + id_ + ".tres")
	return move


## [param aggression] and [param fear] feed the escalation roll (he ignores
## morale, so his stays 90): a decisive advantage only prompts him to
## consider the gun. PLACEHOLDER numbers: calm in I, afraid in III.
func _phase_character(id_: String, stats: StatBlock, moves: Array[AbilityData], aggression: int,
		fear: int) -> CharacterData:
	var data := CharacterData.new()
	data.id = StringName(id_)
	data.display_name = "Volkov"
	data.base_stats = stats
	data.skills = moves
	data.special = moves[0]
	data.is_boss = true
	data.intelligence_tier = 6
	data.archetype = &"mastermind"
	data.traits = [&"never_surrenders"] as Array[StringName]
	data.ignores_morale = true
	data.carries_handgun = true
	data.draw_trigger = &"decisive"
	data.aggression = aggression
	data.base_fear = fear
	data.morale = 90
	data.portrait = load(PORTRAITS + "volkov_battle_00_composed.png")
	# He wears each movement's wear: composed, roughed up, coming apart.
	data.battle_frames = load(BATTLE_FRAMES + id_ + "_battle.tres")
	data.battle_sprite_height = 64
	_save(data, BOSS + id_ + ".tres")
	return data


## Single-frame textures under speaker-and-mood names, so the pre-fight
## script can say `VOLKOV (veal): ...` (James's portrait files untouched).
func _aliases() -> void:
	var frames: Dictionary[String, String] = {
		"volkov_2002_neutral": "volkov_eras_04_2002_neutral.png",
		"volkov_2002_smile": "volkov_eras_05_2002_smile.png",
		"volkov_2002_anger": "volkov_eras_06_2002_anger.png",
		"volkov_2002_veal": "volkov_eras_07_2002_veal.png",
	}
	for alias: String in frames:
		var source: Texture2D = load(PORTRAITS + frames[alias])
		var atlas := AtlasTexture.new()
		atlas.atlas = source
		atlas.region = Rect2(Vector2.ZERO, source.get_size())
		_save(atlas, ALIASES + alias + ".tres")


func _presets() -> void:
	var ordinary: Dictionary[StringName, LoadoutData] = {
		&"player": load(LOADOUTS + "sergio_street_brawler.tres"),
		&"alex": load(LOADOUTS + "alex_underboss.tres"),
		&"darius": load(LOADOUTS + "darius_glass_cannon.tres"),
		&"tina": load(LOADOUTS + "tina_combat_medic.tres"),
	}
	var bag: Dictionary[String, int] = {
		ITEMS + "sandwich.tres": 3, ITEMS + "pizza_slice.tres": 3,
		ITEMS + "spark_cola.tres": 3, ITEMS + "turbolixr.tres": 1,
	}
	var empty: Dictionary[StringName, LoadoutData] = {}
	_preset("main_story", "Main story, ordinary gear",
			"All four, shop clothing and accessories, bare hands, empty holsters, no relationships. The winnability baseline.",
			ordinary, bag, {})
	_preset("main_story_watch", "Main story, Sergio wears the watch",
			"The baseline with Ettore's Watch on Sergio.", ordinary, bag, {"watch_wearer": &"player"})
	_preset("all_bonds", "All six bonds, developed contacts",
			"The baseline at the same level with every bond at its top rank. Boss parameters are identical.",
			ordinary, bag, {"all_bonds": true, "sergio_rank": 3, "neighborhoods": 6})
	_preset("underleveled", "Underleveled stall",
			"Two members at 60% stats, nothing worn. Should survive I indefinitely and see the stall report.",
			empty, {}, {"members": [&"player", &"tina"] as Array[StringName], "stat_percent": 60})
	_preset("tina_alone_iii", "III, Tina last standing",
			"Starts in III at 10% with only Tina, to finish on a counter with Knock It Off.",
			ordinary, bag, {"members": [&"tina"] as Array[StringName], "start_phase": 2, "start_health_percent": 10})
	_preset("phase_ii", "Start in II", "The baseline party straight into Collateral Damage.",
			ordinary, bag, {"start_phase": 1})
	_preset("phase_iii", "Start in III", "The baseline party straight into His Father's Son.",
			ordinary, bag, {"start_phase": 2})
	_preset("endgame", "Endgame comparison",
			"Sergio's Gantry loadout with His Father's Hands, rank 3 styles, all bonds. For comparison only.",
			{&"player": load(LOADOUTS + "sergio_gantry.tres"), &"alex": ordinary[&"alex"],
				&"darius": ordinary[&"darius"], &"tina": ordinary[&"tina"]}, bag,
			{"all_bonds": true, "sergio_rank": 3, "neighborhoods": 6, "fathers_hands": true})


func _preset(id_: String, title: String, about: String, loadouts: Dictionary[StringName, LoadoutData],
		bag: Dictionary[String, int], fields: Dictionary) -> void:
	var preset := GantryPreset.new()
	preset.id = StringName(id_)
	preset.display_name = title
	preset.description = about
	preset.loadouts = loadouts
	preset.bag = bag
	for key: String in fields:
		preset.set(key, fields[key])
	_save(preset, PRESETS + id_ + ".tres")


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
