extends Node
## Driver for tests/sim/gantry_sim.gd; see there and docs/GANTRY_BALANCE.md.
##
## Every policy plays the same seeds (paired), so a difference between two
## policies is the play, not the dice. Main-story policies use the
## main_story preset; optimized uses all_bonds (same level and gear, every
## bond at its top rank, identical boss).

const SEED_BASE: int = 20_000
const MAX_TURNS: int = 2000
const DEFAULT_POLICIES: String = "basic,aggressive,competent,coordinated,optimized"
const PRESET_FOR: Dictionary[String, StringName] = {"basic": &"main_story", "aggressive": &"main_story",
		"competent": &"main_story", "coordinated": &"main_story", "optimized": &"all_bonds",
		"bot_on": &"main_story", "bot_off": &"main_story", "busiest": &"main_story"}
const CREW: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]
const CLOCK_PER_REAL_SECOND: float = 2.9  # battle speed 3; clock only, excludes presentation pauses
const ANSWERS: PackedStringArray = ["answer:cover", "answer:guard_mark", "answer:shield", "answer:guard_area", "answer:dodge"]

var _out: String = "user://gantry_sim"
var _label: String = "run"
var _lines: PackedStringArray = []
var _json: Dictionary = {}

# Per-fight scratch, filled by the signal handlers.
var _fight: Battle
var _kit: VolkovKit
var _policy: GantryPolicy
var _rec: Dictionary
var _party_seen: Array[BattleAction] = []
var _pending: Dictionary = {}
var _cover_meant: Dictionary[Combatant, bool] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var seeds: int = int(args[1]) if args.size() > 1 else 500
	var policies: PackedStringArray = (args[2] if args.size() > 2 else DEFAULT_POLICIES).split(",")
	if args.size() > 3:
		_label = args[3]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred(seeds, policies)


func _run(seeds: int, policies: PackedStringArray) -> void:
	var started: int = Time.get_ticks_msec()
	_say("GANTRY PLAZA SIMULATION  [%s]  %d paired seeds (%d..%d)  %s" % [_label, seeds, SEED_BASE,
			SEED_BASE + seeds - 1, Time.get_datetime_string_from_system()])
	_say("Policies read only what the player sees. Main-story policies: main_story preset; optimized: all_bonds.")
	var all: Dictionary = {}
	for name: String in policies:
		var fights: Array[Dictionary] = []
		for i: int in seeds:
			fights.append(_play(name, SEED_BASE + i))
		all[name] = fights
		_report(name, fights)
	_paired(all)
	_say("\n(%d s)" % ((Time.get_ticks_msec() - started) / 1000))
	var text := FileAccess.open(_out.path_join("gantry_%s.txt" % _label), FileAccess.WRITE)
	text.store_string("\n".join(_lines) + "\n")
	text.close()
	var data := FileAccess.open(_out.path_join("gantry_%s.json" % _label), FileAccess.WRITE)
	data.store_string(JSON.stringify(_json, " "))
	data.close()
	get_tree().quit(0)


func _say(line: String) -> void:
	_lines.append(line)
	print(line)


# ---- one fight ------------------------------------------------------------------

func _play(name: String, seed: int) -> Dictionary:
	var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(PRESET_FOR.get(name, &"main_story")))
	_fight = setup.make_battle(seed)
	_policy = GantryPolicy.named(name) if not name.begins_with("bot_") else null
	# The unit tests' GantryBot, answers on or off (James's isolated comparison).
	var bot: GantryBot = null
	if name.begins_with("bot_"):
		bot = GantryBot.new()
		bot.answers = name == "bot_on"
	_party_seen = []
	_pending = {}
	_cover_meant = {}
	_kit = null
	_last_phase = 0
	_rec = {"seed": seed, "outcome": "", "turns": 0, "phase_turns": [], "reached": 1, "lost_in": -1,
			"kos": {}, "revives": 0, "sp_spent": {}, "party_turns": 0, "starved": 0,
			"counters": {}, "landings": [], "moves": [{}, {}, {}], "streak": [0, 0, 0], "volkov_actions": [0, 0, 0], "party_by_move": [0, 0, 0],
			"clock": 0.0, "clock_moves": [0.0, 0.0, 0.0], "actions": {}, "damage": {}, "healing": {}, "revived_by": {},
			"interrupts": 0, "interrupt_shift": 0.0, "charges": {}}
	_mark = 0.0
	_fight.action_resolved.connect(_saw)
	_fight.start()
	_kit = _fight.enemies[0].kit as VolkovKit
	while not _fight.is_over() and _fight.turn_count < MAX_TURNS:
		_snap()
		if _fight.is_player_turn():
			var me: Combatant = _fight.get_current_actor()
			_rec["party_turns"] = int(_rec["party_turns"]) + 1
			(_rec["party_by_move"] as Array)[mini(_kit.phase, 2)] += 1
			if me.state.stamina < _cheapest(me):
				_rec["starved"] = int(_rec["starved"]) + 1
			_party_seen = []
			if bot != null:
				bot.act(_fight)
			else:
				_policy.act(_fight)
			for action: BattleAction in _party_seen:
				_party_action(action, _policy.last_reason if _policy != null else "")
		else:
			_fight.run_enemy_turn()
	_snap()
	_rec["clock"] = _fight.timeline.get_clock()
	var report: Dictionary = _kit.report()
	var phases: Array = report["phases"]
	var turns: Array[int] = []
	for p: Dictionary in phases:
		turns.append(int(p["turns"]))
	for i: int in phases.size():
		(_rec["streak"] as Array)[i] = int(phases[i]["longest_streak"])
	_rec["phase_turns"] = turns
	_rec["reached"] = phases.size()
	_rec["turns"] = _fight.turn_count
	_rec["outcome"] = ["ongoing", "victory", "defeat", "escaped"][_fight.outcome]
	if _fight.outcome != Battle.Outcome.VICTORY:
		_rec["lost_in"] = _kit.phase
		if _fight.outcome == Battle.Outcome.ONGOING:
			_rec["outcome"] = "timeout"
	_fight.action_resolved.disconnect(_saw)
	if not _tallies.has(name):
		_tallies[name] = {}
	var tally: Dictionary = _policy.tally if _policy != null else bot.tally
	for k: String in tally:
		_bump(_tallies[name], k, tally[k])
	return _rec


## Clock time of each movement: the clock is recorded whenever the movement changes
## (and at the end), so a movement's length is the difference between marks.
func _snap() -> void:
	if _kit == null or _fight.timeline == null:
		return
	var phase: int = mini(_kit.phase, 2)
	var now: float = _fight.timeline.get_clock()
	var marks: Array = _rec["clock_moves"]
	marks[_last_phase] = float(marks[_last_phase]) + (now - _mark)
	_mark = now
	_last_phase = phase


var _last_phase: int = 0
var _mark: float = 0.0


func _cheapest(me: Combatant) -> int:
	var low: int = 999
	for s: AbilityData in me.get_skills():
		low = mini(low, me.cost_of(s))
	return low


func _bump(dict: Dictionary, key: Variant, by: int = 1) -> void:
	dict[key] = int(dict.get(key, 0)) + by


func _counter(kind: String, deliberate: bool) -> void:
	var c: Dictionary = _rec["counters"]
	if not c.has(kind):
		c[kind] = {"deliberate": 0, "incidental": 0}
	_bump(c[kind], "deliberate" if deliberate else "incidental")


func _saw(action: BattleAction) -> void:
	if action.actor == null:
		return
	_snap()
	if action.actor.is_party():
		var who: String = String(action.actor.state.data.id)
		if action.kind == BattleAction.Kind.CHARGE:
			_bump(_rec["charges"], who)
		elif action.kind != BattleAction.Kind.FREE:
			_bump(_rec["actions"], who)
		for h: BattleAction.Hit in action.hits:
			if h.target != null and h.target.is_boss():
				_bump(_rec["damage"], who, h.damage)
			if h.revived:
				_bump(_rec["revived_by"], who)
			elif h.healed > 0:
				_bump(_rec["healing"], who, h.healed)
			if h.interrupted:
				_rec["interrupts"] = int(_rec["interrupts"]) + 1
				_rec["interrupt_shift"] = float(_rec["interrupt_shift"]) + h.work_shift
	for fallen: Combatant in action.knocked_out:
		if fallen.is_party():
			_bump(_rec["kos"], String(fallen.state.data.id))
	for hit: BattleAction.Hit in action.hits:
		if hit.revived:
			_rec["revives"] = int(_rec["revives"]) + 1
	if action.actor.is_party():
		_party_seen.append(action)
		return
	if not action.actor.is_boss():
		return
	var phase: int = _kit.phase if _kit != null else 0
	var holding: bool = action.kind == BattleAction.Kind.WINDUP and action.notes.size() > 0 \
			and String(action.notes[0]).contains(" holds ")
	if action.ability != null and not holding:
		var key: String = String(action.ability.id).trim_prefix("volkov_")
		if action.kind == BattleAction.Kind.WINDUP:
			key += " (announce)"
		_bump((_rec["moves"] as Array)[mini(phase, 2)], key)
	if action.is_normal() and not holding:
		(_rec["volkov_actions"] as Array)[mini(phase, 2)] += 1
	if action.kind == BattleAction.Kind.WINDUP and not holding and action.ability != null:
		_pending = {"move": String(action.ability.id).trim_prefix("volkov_"), "phase": phase, "answered": false,
				"ability": action.ability}
		return
	# Intercepts on his blows.
	for hit: BattleAction.Hit in action.hits:
		if hit.intercepted_for != null:
			var by: Combatant = hit.target
			_counter("intercept", bool(_cover_meant.get(by, false)))
	if not _pending.is_empty() and action.ability == _pending["ability"] and action.kind != BattleAction.Kind.WINDUP:
		var damage: int = 0
		var protected: bool = false
		for hit: BattleAction.Hit in action.hits:
			if hit.target != null and hit.target.is_party():
				damage += hit.damage
				if hit.guarded or hit.intercepted_for != null or hit.target.has_status(&"scene_safe"):
					protected = true
		var kos: int = action.knocked_out.filter(func(c: Combatant) -> bool: return c.is_party()).size()
		var how: String = "answered" if bool(_pending["answered"]) else ("incidental" if protected else "unanswered")
		var move: String = String(_pending["move"])
		if action.ability.is_offensive():
			(_rec["landings"] as Array).append({"move": move, "phase": _pending["phase"], "how": how,
					"damage": damage, "kos": kos})
		_pending = {}


func _party_action(action: BattleAction, reason: String) -> void:
	var me: Combatant = action.actor
	var meant: bool = reason.begins_with("answer:")
	if not _pending.is_empty() and reason in ANSWERS:
		_pending["answered"] = true
	if action.ability != null:
		_bump(_rec["sp_spent"], String(me.state.data.id), me.cost_of(action.ability))
		var id_: StringName = action.ability.id
		if id_ == &"sergio_i_got_you":
			for hit: BattleAction.Hit in action.hits:
				_cover_meant[me] = meant
		if id_ == &"tina_scene_safe":
			_counter("shield", meant)
		if id_ == &"tina_take_five":
			_counter("restore_sp", meant)
		if id_ in [&"tina_walk_it_off", &"tina_all_clear"] and action.hits.any(func(h: BattleAction.Hit) -> bool:
				return h.statuses_removed > 0):
			_counter("cleanse", meant)
	if action.kind == BattleAction.Kind.GUARD and not _pending.is_empty():
		_counter("guard_vs_announced", meant)
	for hit: BattleAction.Hit in action.hits:
		if hit.target == null or not hit.target.is_boss():
			continue
		if hit.buff_taken != null:
			_counter("steal:" + String(hit.buff_taken.id).trim_prefix("volkov_"), meant)
		for st: StatusData in hit.statuses_added:
			if st.id == &"slowed":
				_counter("slow", meant)


# ---- reporting --------------------------------------------------------------------

static func pct(values: Array, p: float) -> int:
	if values.is_empty():
		return -1
	var s: Array = values.duplicate()
	s.sort()
	return int(s[clampi(int(round(p * (s.size() - 1))), 0, s.size() - 1)])


static func spread(values: Array) -> String:
	if values.is_empty():
		return "-"
	return "p10 %d / p25 %d / median %d / p75 %d / p90 %d (n %d)" % [pct(values, 0.1), pct(values, 0.25),
			pct(values, 0.5), pct(values, 0.75), pct(values, 0.9), values.size()]


## 95% Wilson interval, in percent.
static func wilson(wins: int, n: int) -> Vector2:
	if n == 0:
		return Vector2.ZERO
	var z: float = 1.96
	var p: float = float(wins) / n
	var denom: float = 1.0 + z * z / n
	var center: float = (p + z * z / (2.0 * n)) / denom
	var half: float = z * sqrt(p * (1.0 - p) / n + z * z / (4.0 * n * n)) / denom
	return Vector2(100.0 * (center - half), 100.0 * (center + half))


func _report(name: String, fights: Array[Dictionary]) -> void:
	var n: int = fights.size()
	var wins: int = fights.filter(func(f: Dictionary) -> bool: return f["outcome"] == "victory").size()
	var ci: Vector2 = wilson(wins, n)
	var summary: Dictionary = {"fights": n, "wins": wins, "win_percent": 100.0 * wins / maxi(n, 1)}
	_say("\n== %s (%s)" % [name, PRESET_FOR.get(name, &"main_story")])
	_say("  victory %.1f%%  (95%% CI %.1f-%.1f)  %d of %d" % [100.0 * wins / maxi(n, 1), ci.x, ci.y, wins, n])
	var lost: Dictionary = {}
	for f: Dictionary in fights:
		if f["outcome"] != "victory":
			_bump(lost, "%s in %s" % [f["outcome"], ["I", "II", "III"][maxi(int(f["lost_in"]), 0)]])
	_say("  not won: %s" % _top(lost, 6))
	# Durations.
	var total: Array = fights.filter(func(f: Dictionary) -> bool: return f["outcome"] == "victory").map(
			func(f: Dictionary) -> int: return int(f["turns"]))
	_say("  actor turns, wins:        %s" % spread(total))
	summary["turns_median"] = pct(total, 0.5)
	var per: Array[Array] = [[], [], []]
	for f: Dictionary in fights:
		var pt: Array = f["phase_turns"]
		for i: int in pt.size():
			# A movement counts once it was finished (the next one started or the fight was won).
			if i < pt.size() - 1 or f["outcome"] == "victory":
				per[i].append(int(pt[i]))
	for i: int in 3:
		_say("  movement %-3s cleared:    %s" % [["I", "II", "III"][i], spread(per[i])])
		summary["movement_%d_median" % (i + 1)] = pct(per[i], 0.5)
	# Knockouts and revives.
	var ko_hist: Dictionary = {}
	var rev_hist: Dictionary = {}
	var ko_by: Dictionary = {}
	for f: Dictionary in fights:
		var total_ko: int = 0
		for who: String in f["kos"]:
			total_ko += int(f["kos"][who])
			_bump(ko_by, who, int(f["kos"][who]))
		_bump(ko_hist, mini(total_ko, 6))
		_bump(rev_hist, mini(int(f["revives"]), 6))
	_say("  knockouts per fight:      %s   (6 = 6+)" % _hist(ko_hist))
	_say("  revives per fight:        %s" % _hist(rev_hist))
	_say("  knockouts by member:      %s" % _top(ko_by, 4))
	var ko_all: Array = fights.map(func(f: Dictionary) -> int:
			var t: int = 0
			for who: String in f["kos"]:
				t += int(f["kos"][who])
			return t)
	summary["ko_median"] = pct(ko_all, 0.5)
	# SP.
	var sp: Dictionary = {}
	var party_turns: int = 0
	var starved: int = 0
	for f: Dictionary in fights:
		for who: String in f["sp_spent"]:
			_bump(sp, who, int(f["sp_spent"][who]))
		party_turns += int(f["party_turns"])
		starved += int(f["starved"])
	var sp_parts: PackedStringArray = []
	for who: String in sp:
		sp_parts.append("%s %d" % [who, int(sp[who]) / maxi(n, 1)])
	_say("  SP spent per fight:       %s" % ", ".join(sp_parts))
	_say("  party turns short of SP for their cheapest skill: %.1f%%" % (100.0 * starved / maxi(party_turns, 1)))
	summary["starved_percent"] = 100.0 * starved / maxi(party_turns, 1)
	_report_atb(fights, summary)
	# Counters.
	var counters: Dictionary = {}
	for f: Dictionary in fights:
		for kind: String in f["counters"]:
			if not counters.has(kind):
				counters[kind] = {"deliberate": 0, "incidental": 0}
			_bump(counters[kind], "deliberate", int(f["counters"][kind]["deliberate"]))
			_bump(counters[kind], "incidental", int(f["counters"][kind]["incidental"]))
	var keys: Array = counters.keys()
	keys.sort()
	_say("  counters per fight (deliberate / incidental):")
	for kind: String in keys:
		_say("    %-26s %5.2f / %5.2f" % [kind, float(counters[kind]["deliberate"]) / n, float(counters[kind]["incidental"]) / n])
	summary["counters"] = counters
	# Telegraph effectiveness.
	var land: Dictionary = {}
	for f: Dictionary in fights:
		for l: Dictionary in f["landings"]:
			var key: String = "%s|%s" % [l["move"], l["how"]]
			if not land.has(key):
				land[key] = {"n": 0, "damage": 0, "kos": 0}
			_bump(land[key], "n")
			_bump(land[key], "damage", int(l["damage"]))
			_bump(land[key], "kos", int(l["kos"]))
	var lk: Array = land.keys()
	lk.sort()
	_say("  announced moves landing (per landing: party damage, knockouts):")
	for key: String in lk:
		var e: Dictionary = land[key]
		_say("    %-32s n %5d  damage %6.1f  KO %4.2f" % [key, int(e["n"]), float(e["damage"]) / int(e["n"]),
				float(e["kos"]) / int(e["n"])])
	summary["landings"] = land
	# Volkov's choices.
	for i: int in 3:
		var moves: Dictionary = {}
		var total_moves: int = 0
		var streaks: Array = []
		for f: Dictionary in fights:
			for k: String in (f["moves"] as Array)[i]:
				_bump(moves, k, int((f["moves"] as Array)[i][k]))
				total_moves += int((f["moves"] as Array)[i][k])
			if (f["phase_turns"] as Array).size() > i:
				streaks.append(int((f["streak"] as Array)[i]))
		var parts: PackedStringArray = []
		var mk: Array = moves.keys()
		mk.sort_custom(func(a: Variant, b: Variant) -> bool: return int(moves[a]) > int(moves[b]))
		for k: Variant in mk:
			parts.append("%s %.0f%%" % [k, 100.0 * int(moves[k]) / maxi(total_moves, 1)])
		_say("  Volkov %-3s (%d moves, longest streak %s): %s" % [["I", "II", "III"][i], total_moves,
				spread(streaks).get_slice(" (", 0), ", ".join(parts)])
		summary["volkov_%d" % (i + 1)] = moves
	# Party commands.
	_say("  party commands (top 14, command|reason): %s" % _top(_tallies.get(name, {}), 14))
	_json[name] = summary


var _tallies: Dictionary = {}


func _mean(values: Array) -> float:
	var t: float = 0.0
	for v: Variant in values:
		t += float(v)
	return t / maxi(values.size(), 1)


## ATB metrics (clock units; real seconds are clock only, excluding presentation pauses).
func _report_atb(fights: Array[Dictionary], summary: Dictionary) -> void:
	var n: int = fights.size()
	var won: Array[Dictionary] = fights.filter(func(f: Dictionary) -> bool: return f["outcome"] == "victory")
	var clocks: Array = won.map(func(f: Dictionary) -> int: return int(round(float(f["clock"]))))
	_say("  clock time, wins (units):  %s  mean %.1f" % [spread(clocks), _mean(clocks)])
	_say("  clock time, wins (real s at speed 3, clock only, excludes presentation pauses): median %.0f  mean %.0f" % [
			pct(clocks, 0.5) / CLOCK_PER_REAL_SECOND, _mean(clocks) / CLOCK_PER_REAL_SECOND])
	summary["clock_median"] = pct(clocks, 0.5)
	summary["clock_mean"] = _mean(clocks)
	var cm: Array[Dictionary] = []
	for i: int in 3:
		var vals: Array = []
		for f: Dictionary in fights:
			if (f["phase_turns"] as Array).size() > i and (i < (f["phase_turns"] as Array).size() - 1 or f["outcome"] == "victory"):
				vals.append(int(round(float((f["clock_moves"] as Array)[i]))))
		_say("  clock time movement %-3s:   %s  mean %.1f  (real s median %.0f)" % [["I", "II", "III"][i], spread(vals),
				_mean(vals), pct(vals, 0.5) / CLOCK_PER_REAL_SECOND])
		summary["clock_move_%d_median" % (i + 1)] = pct(vals, 0.5)
		summary["clock_move_%d_mean" % (i + 1)] = _mean(vals)
	for i: int in 3:
		var pv: Array = []
		var vv: Array = []
		for f: Dictionary in fights:
			if (f["phase_turns"] as Array).size() > i and (i < (f["phase_turns"] as Array).size() - 1 or f["outcome"] == "victory"):
				pv.append(int((f["party_by_move"] as Array)[i]))
				vv.append(int((f["volkov_actions"] as Array)[i]))
		_say("  movement %-3s party turns:   %s  mean %.1f" % [["I", "II", "III"][i], spread(pv), _mean(pv)])
		_say("  movement %-3s Volkov actions: %s  mean %.1f" % [["I", "II", "III"][i], spread(vv), _mean(vv)])
		summary["party_turns_move_%d_median" % (i + 1)] = pct(pv, 0.5)
		summary["volkov_actions_move_%d_median" % (i + 1)] = pct(vv, 0.5)
	var members: Dictionary = {}
	var totals: Dictionary = {"actions": 0, "damage": 0, "healing": 0}
	for f: Dictionary in fights:
		for key: String in ["actions", "damage", "healing", "revived_by", "charges"]:
			for who: String in f[key]:
				if not members.has(who):
					members[who] = {"actions": 0, "damage": 0, "healing": 0, "revived_by": 0, "charges": 0}
				_bump(members[who], key, int(f[key][who]))
				if totals.has(key):
					_bump(totals, key, int(f[key][who]))
	_say("  per member per fight (actions, damage to Volkov, healing, revives, charges started; share of totals):")
	for who: String in CREW:
		if not members.has(who):
			continue
		var m: Dictionary = members[who]
		_say("    %-8s actions %5.1f (%4.1f%%)  damage %7.1f (%4.1f%%)  healing %6.1f (%4.1f%%)  revives %5.2f  charges %5.2f" % [
				who, float(m["actions"]) / n, 100.0 * int(m["actions"]) / maxi(int(totals["actions"]), 1),
				float(m["damage"]) / n, 100.0 * int(m["damage"]) / maxi(int(totals["damage"]), 1),
				float(m["healing"]) / n, 100.0 * int(m["healing"]) / maxi(int(totals["healing"]), 1),
				float(m["revived_by"]) / n, float(m["charges"]) / n])
	summary["members"] = members
	var ints: Array = fights.map(func(f: Dictionary) -> int: return int(f["interrupts"]))
	var shift: float = 0.0
	var count: int = 0
	for f: Dictionary in fights:
		shift += float(f["interrupt_shift"])
		count += int(f["interrupts"])
	_say("  interruptions by party hits per fight: %s  mean %.2f; work shift caused per interruption %.1f" % [
			spread(ints), _mean(ints), shift / maxi(count, 1)])
	summary["interrupts_mean"] = _mean(ints)
	summary["interrupt_shift_mean"] = shift / maxi(count, 1)


func _paired(all: Dictionary) -> void:
	_say("\n== Paired comparisons (same seeds)")
	var names: Array = all.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			var a: Array = all[names[i]]
			var b: Array = all[names[j]]
			if PRESET_FOR.get(names[i]) != PRESET_FOR.get(names[j]):
				continue
			var only_a: int = 0
			var only_b: int = 0
			for k: int in mini(a.size(), b.size()):
				var wa: bool = a[k]["outcome"] == "victory"
				var wb: bool = b[k]["outcome"] == "victory"
				if wa and not wb:
					only_a += 1
				elif wb and not wa:
					only_b += 1
			_say("  %-12s vs %-12s  seeds only the first won %4d, only the second won %4d" % [names[i], names[j], only_a, only_b])


func _hist(h: Dictionary) -> String:
	var n: int = 0
	for k: Variant in h:
		n += int(h[k])
	var parts: PackedStringArray = []
	for k: int in 7:
		if h.has(k):
			parts.append("%d: %.0f%%" % [k, 100.0 * int(h[k]) / maxi(n, 1)])
	return ", ".join(parts)


func _top(counts: Dictionary, n: int = 6) -> String:
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(counts[a]) > int(counts[b]))
	var parts: PackedStringArray = []
	for key: Variant in keys.slice(0, n):
		parts.append("%s %d" % [key, counts[key]])
	return ", ".join(parts) if not parts.is_empty() else "-"
