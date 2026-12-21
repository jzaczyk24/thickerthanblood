extends Node
## Driver for tests/smoke/volkov_traces.gd: plays each strategy, writes one
## trace file per strategy and a summary.

const SEED: int = 1000

## name -> [preset, answers, heals, darius jukes]
const STRATEGIES: Dictionary = {
	"answered_main_story": [&"main_story", true, true, false],
	"untreated_main_story": [&"main_story", false, true, false],
	"all_bonds": [&"all_bonds", true, true, false],
	"juking_darius": [&"all_bonds", true, true, true],
	"no_healing": [&"main_story", true, false, false],
}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://docs/volkov_traces")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var summary := PackedStringArray(["# Volkov decision traces (seed %d)" % SEED, "",
			"| strategy | outcome | turns | decisions | avg us | max us | memory | beliefs |",
			"|---|---|---|---|---|---|---|---|"])
	for name: String in STRATEGIES:
		var row: Array = STRATEGIES[name]
		GameState.reset()
		var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(row[0]), -1, -1)
		var fight: Battle = setup.make_battle(SEED)
		fight.start()
		var bot: GantryBot = GantryBot.new()
		bot.answers = row[1]
		bot.heals = row[2]
		while not fight.is_over() and fight.turn_count < 2000:
			if fight.is_player_turn():
				if not (row[3] and _maybe_juke(fight)):
					bot.act(fight)
			else:
				fight.run_enemy_turn()
		var kit: VolkovKit = fight.enemies[0].kit as VolkovKit
		var mind: VolkovMind = kit.mind
		var text := PackedStringArray(["Strategy: %s (preset %s, seed %d)" % [name, row[0], SEED],
				"Outcome: %s after %d turns" % [Battle.Outcome.keys()[fight.outcome], fight.turn_count],
				"Last %d trace entries (saw / belief changes / options / choice):" % mind.trace.size(), "",
				mind.trace_text(), "", "Beliefs at the end:"])
		text.append_array(mind.belief_lines())
		text.append("")
		text.append("Withheld by the gateway (last entries):")
		text.append_array(kit.perception.filtered.slice(maxi(kit.perception.filtered.size() - 12, 0)))
		var f := FileAccess.open(out_dir.path_join(name + ".txt"), FileAccess.WRITE)
		f.store_string("\n".join(text) + "\n")
		f.close()
		summary.append("| %s | %s | %d | %d | %d | %d | %d/%d | %d |" % [name, Battle.Outcome.keys()[fight.outcome],
				fight.turn_count, mind.decisions, mind.total_usec / maxi(mind.decisions, 1), mind.max_usec,
				mind.memory.size(), VolkovMemory.CAPACITY, mind.beliefs.size()])
	summary.append("")
	summary.append("Timings: %s, headless, single thread; they vary by machine and run." % OS.get_name())
	var s := FileAccess.open(out_dir.path_join("SUMMARY.md"), FileAccess.WRITE)
	s.store_string("\n".join(summary) + "\n")
	s.close()
	print("\n".join(summary))
	get_tree().quit()


## Darius spends his turn on Juke whenever he has the Heat and isn't set already.
func _maybe_juke(fight: Battle) -> bool:
	var me: Combatant = fight.get_current_actor()
	if me.state.data.id != &"darius":
		return false
	var darius: DariusKit = me.kit as DariusKit
	return darius != null and darius.why_not_juke() == "" and fight.use_signature(1) != null
