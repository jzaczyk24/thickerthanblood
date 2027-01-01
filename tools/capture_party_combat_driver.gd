extends Node
## See tools/capture_party_combat.gd. Builds fights directly; saves nothing.

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const IDS: Array[String] = ["player", "alex", "darius", "tina"]
const SPECIALS: Dictionary[String, Array] = {"player": ["watch", "intercept"],
		"alex": ["call", "command"], "darius": ["knee", "hold_this"], "tina": ["first_aid", "intervene"]}

var _out: String = ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var sides: Dictionary[String, String] = {
		"ordinary": "res://data/enemies/tough_guy_a.tres",
		"swapped": "res://data/enemies/challenges/mastery_lic.tres",
	}
	for side: String in sides:
		var states: Array[CharacterState] = []
		for id: String in IDS:
			states.append(CharacterState.new(load("res://data/characters/%s.tres" % id) as CharacterData))
		var combat: CombatScene = COMBAT.instantiate() as CombatScene
		combat.setup([load(sides[side]) as CharacterData] as Array[CharacterData], states[0], Inventory.new())
		combat.setup_party(states.slice(1))
		add_child(combat)
		await _frames(90)
		_save(side + "_idle")
		for i: int in 8:
			var pose: String = ["guard", "windup", "strike", "hit", "winded", "down", "a", "b"][i]
			for member: Combatant in combat.battle.party:
				var name: String = pose
				if pose == "a" or pose == "b":
					name = SPECIALS[IDS[member.slot]][0 if pose == "a" else 1]
				combat._sprites[member].call(&"set_pose", name)
			await _frames(18)
			_save("%s_%s" % [side, pose])
		combat.queue_free()
		await _frames(5)
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	get_tree().change_scene_to_file(slices.start_boss(&"bp_viktor_i"))
	await _frames(420)
	_save("gantry_viktor")
	MusicManager.stop(0.0)
	DevBuild.leave()
	get_tree().quit()


## Draws only the last frames before a shot (needs --fixed-fps; no GPU
## particles in the game).
func _frames(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i: int in count:
		if i == count - 5:
			RenderingServer.render_loop_enabled = true
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw


func _save(stem: String) -> void:
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_out, stem])
	print("shot ", stem)
