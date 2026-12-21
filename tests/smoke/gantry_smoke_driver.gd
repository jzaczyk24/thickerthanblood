extends Node
## Driver for tests/smoke/gantry_smoke.gd; see there.

const PRESETS: Array[StringName] = [&"main_story", &"phase_ii", &"phase_iii"]
const NAMES: Array[String] = ["1_movement_i_just_business", "2_movement_ii_collateral_damage", "3_movement_iii_his_fathers_son"]

var _out: String = "user://gantry_smoke"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var music: Node = get_tree().root.get_node(^"MusicManager")
	music.set_process(false)
	for i: int in PRESETS.size():
		var finale: GantryFinale = (load("res://src/levels/gantry/gantry_finale.tscn") as PackedScene).instantiate()
		finale.preset = GantrySetup.load_preset(PRESETS[i])
		finale.skip_dialogue = true
		finale.turn_delay = 0.6
		get_tree().root.add_child(finale)
		for n: int in 240:
			if finale.combat != null and finale.combat.boss_hud != null:
				break
			await get_tree().process_frame
		for n: int in 90:
			await get_tree().process_frame
		await _shot(NAMES[i])
		if i == 0 or i == 2:
			_readable(finale.combat, i)
			for n: int in 6:
				await get_tree().process_frame
			await _shot(NAMES[i] + "_readability")
		finale.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)


## Staged mid-fight state for the readability screens (balance pass,
## 2026-12-20): full status names on the party rows, what's on Volkov, a
## disrupted plan (I) or an announced, marked blow with its window (III),
## and the "Open" and "Ready" words a counter floats.
func _readable(combat: CombatScene, movement: int) -> void:
	var battle: Battle = combat.battle
	var boss: Combatant = battle.enemies[0]
	var kit: VolkovKit = boss.kit as VolkovKit
	var darius: Combatant = battle.party[2]
	var tina: Combatant = battle.party[3]
	var st: String = "res://data/statuses/"
	battle.party[0].add_status(load(st + "gantry/volkov_disoriented.tres"), boss)
	battle.party[0].add_status(load(st + "gantry/volkov_pressured.tres"), boss)
	battle.party[1].add_status(load(st + "kits/scene_safe.tres"), tina)
	battle.party[1].add_status(load(st + "kits/family_business.tres"), battle.party[1])
	darius.add_status(load(st + "kits/you_missed.tres"), darius)
	darius.add_status(load(st + "kits/scene_safe.tres"), tina)
	darius.add_status(load(st + "kits/sharp.tres"), darius)
	boss.add_status(load(st + "kits/slowed.tres"), darius)
	boss.exposed = true
	if movement == 0:
		kit.disruptions = 2
	else:
		boss.commitment = {"ability": kit.move(&"volkov_neutralize"), "target": darius,
				"at": battle.firearms.party_decisions, "need": 2, "marks": [darius] as Array[Combatant]}
	combat._refresh()
	combat.boss_hud.refresh()
	combat._popup(boss, "Open", CombatScene.FIELD_NOTE_COLOR)
	combat._popup(tina, "Ready", CombatScene.FIELD_NOTE_COLOR)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
