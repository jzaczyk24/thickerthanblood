extends Node
## Driver for tests/smoke/combat_eval.gd; see there.

const STREET_ENCOUNTER: String = "res://data/encounters/pizzeria_street.tres"
const SLICE: String = "res://data/items/pizza_slice.tres"
const STREET_SEEDS: int = 200

var _out: String = "user://combat_eval"
var _lines: PackedStringArray = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	var gantry_seeds: int = int(args[1]) if args.size() > 1 else 40
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred(gantry_seeds)


func _say(line: String) -> void:
	_lines.append(line)
	print(line)


func _run(gantry_seeds: int) -> void:
	var started: int = Time.get_ticks_msec()
	_say("COMBAT EVALUATION  (seeded sims through Battle + AI; %s)" % Time.get_datetime_string_from_system())
	_street()
	_gantry(gantry_seeds)
	_controller()
	_say("\n(%d s)" % ((Time.get_ticks_msec() - started) / 1000))
	var file := FileAccess.open(_out.path_join("combat_eval.txt"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	get_tree().quit(0)


# ---- the first street fight (0.1) -------------------------------------------

func _street() -> void:
	var encounter: EncounterData = load(STREET_ENCOUNTER)
	var slice: ItemData = load(SLICE)
	_say("\n== First street fight (pizzeria_street vs %s), %d seeds per policy" % [
			", ".join(encounter.enemies.map(func(d: CharacterData) -> String: return d.display_name)), STREET_SEEDS])
	# As played (with the encounter's allies) and, for comparison, Sergio alone.
	for with_allies: bool in [true, false]:
		_street_party(encounter, slice, with_allies)


func _street_party(encounter: EncounterData, slice: ItemData, with_allies: bool) -> void:
	_say("  -- %s" % ("as played, with " + ", ".join(encounter.allies) if with_allies else "Sergio alone"))
	for policy: String in ["attack only", "attack, eat the slice under 50% HP"]:
		var wins: int = 0
		var turns: Array[int] = []
		var hp_left: Array[int] = []
		var ate: int = 0
		var enemy_kinds: Dictionary[String, int] = {}
		for seed: int in STREET_SEEDS:
			var gs: Node = get_tree().root.get_node(^"GameState")
			gs.call(&"reset")
			var bag := Inventory.new()
			bag.add(slice, 1)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var states: Array[CharacterState] = []
			for data: CharacterData in encounter.enemies:
				states.append(CharacterState.new(data))
			var player: CharacterState = gs.get(&"player")
			var allies: Array[CharacterState] = []
			if with_allies:
				allies.assign(gs.call(&"get_encounter_allies", encounter))
			var fight := Battle.new(player, states, bag, rng, allies)
			fight.can_escape = false
			fight.action_resolved.connect(func(a: BattleAction) -> void:
				if a.actor != null and not a.actor.is_party():
					var key: String = BattleAction.Kind.keys()[a.kind] + (":" + String(a.ability.id) if a.ability != null else "")
					enemy_kinds[key] = enemy_kinds.get(key, 0) + 1)
			fight.start()
			var used_slice: bool = false
			while not fight.is_over() and fight.turn_count < 500:
				if fight.is_player_turn():
					var me: Combatant = fight.get_current_actor()
					if policy.contains("slice") and not used_slice and me.state == player and me.state.health * 2 < me.state.get_max_health() and bag.get_count(slice) > 0:
						fight.use_item(slice, me)
						used_slice = true
						ate += 1
					else:
						fight.attack(fight.get_living_enemies()[0])
				else:
					fight.run_enemy_turn()
			if fight.outcome == Battle.Outcome.VICTORY:
				wins += 1
			turns.append(fight.turn_count)
			hp_left.append(player.health)
		_say("  %-36s win %5.1f%%  turns %s  Sergio HP left %s  slice eaten in %d" % [policy, 100.0 * wins / STREET_SEEDS,
				_spread(turns), _spread(hp_left), ate])
		_say("    enemy actions: %s" % _top(enemy_kinds))


# ---- Gantry Plaza -----------------------------------------------------------------

func _gantry(seeds: int) -> void:
	_say("\n== Gantry Plaza (GantryBot, main_story preset), %d seeds per policy" % seeds)
	for preset: StringName in [&"main_story", &"underleveled"]:
		for answers: bool in [true, false]:
			if preset == &"underleveled" and not answers:
				continue
			var wins: int = 0
			var turns: Array[int] = []
			var phase_turns: Array[Array] = [[], [], []]
			var streaks: Array[int] = []
			var kos: Array[int] = []
			var stalls: int = 0
			var boss_moves: Dictionary[String, int] = {}
			var party_moves: Dictionary[String, int] = {}
			for seed: int in seeds:
				var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(preset))
				var fight: Battle = setup.make_battle(5000 + seed)
				fight.action_resolved.connect(func(a: BattleAction) -> void:
					if a.actor != null and not a.actor.is_party() and a.ability != null:
						boss_moves[String(a.ability.id)] = boss_moves.get(String(a.ability.id), 0) + 1)
				var bot := GantryBot.new()
				bot.answers = answers
				bot.play(fight, 2000)
				for k: String in bot.tally:
					party_moves[k] = party_moves.get(k, 0) + bot.tally[k]
				var kit: BossKit = fight.enemies[0].kit as BossKit
				var report: Dictionary = kit.report()
				if fight.outcome == Battle.Outcome.VICTORY:
					wins += 1
				turns.append(fight.turn_count)
				for i: int in (report["phases"] as Array).size():
					phase_turns[i].append(int(report["phases"][i]["turns"]))
				streaks.append(int(report["longest_streak"]))
				var total_ko: int = 0
				for id_: StringName in report["knockouts"]:
					total_ko += int(report["knockouts"][id_])
				kos.append(total_ko)
				if not kit.stall_report.is_empty():
					stalls += 1
			_say("  %-14s answers %-5s win %5.1f%%  turns %s  per movement I %s / II %s / III %s" % [preset, answers,
					100.0 * wins / seeds, _spread(turns), _spread_any(phase_turns[0]), _spread_any(phase_turns[1]), _spread_any(phase_turns[2])])
			_say("    longest Volkov streak %s  party knockouts per fight %s  fights that hit a stall report %d" % [
					_spread(streaks), _spread(kos), stalls])
			_say("    Volkov moves: %s" % _top(boss_moves, 10))
			_say("    party commands: %s" % _top(party_moves, 10))


# ---- controller -------------------------------------------------------------------

func _controller() -> void:
	_say("\n== Controller coverage (input map: every action combat and menus read)")
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact", &"cancel", &"menu_open"]:
		var pad: PackedStringArray = []
		var keys: PackedStringArray = []
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				pad.append("button %d" % (event as InputEventJoypadButton).button_index)
			elif event is InputEventJoypadMotion:
				pad.append("axis %d%s" % [(event as InputEventJoypadMotion).axis, "+" if (event as InputEventJoypadMotion).axis_value > 0 else "-"])
			elif event is InputEventKey:
				var k: InputEventKey = event
				keys.append(OS.get_keycode_string(k.physical_keycode if k.keycode == KEY_NONE else k.keycode))
		_say("  %-11s keys %-22s pad %s" % [action, ", ".join(keys), ", ".join(pad) if not pad.is_empty() else "NONE"])


# ---- formatting -------------------------------------------------------------------

func _spread(values: Array[int]) -> String:
	if values.is_empty():
		return "-"
	var sorted: Array[int] = values.duplicate()
	sorted.sort()
	return "%d / %d / %d" % [sorted[0], sorted[sorted.size() / 2], sorted[-1]]


func _spread_any(values: Array) -> String:
	var typed: Array[int] = []
	for v: Variant in values:
		typed.append(int(v))
	return _spread(typed)


func _top(counts: Dictionary, n: int = 6) -> String:
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return counts[a] > counts[b])
	var parts: PackedStringArray = []
	for key: Variant in keys.slice(0, n):
		parts.append("%s %d" % [key, counts[key]])
	return ", ".join(parts)
