extends Node
## See tools/capture_roster.gd. The party is a development preset's copy, so
## nothing reaches a save. It guards for a while so the other side uses its
## moves, then attacks until the fight ends.

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const PARTY: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]
## Party turns spent guarding before anyone hits back.
const PATIENCE: int = 60
const FRAME_LIMIT: int = 60 * 240

var _out: String = ""
var _seen: Dictionary = {}
var _problems: Dictionary = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var only: String = args[1] if args.size() > 1 else ""
	await get_tree().process_frame
	var fights: Dictionary[String, Array] = _fights()
	for name: String in fights:
		if only.is_empty() or only in name:
			await _fight(name, fights[name][0] as EncounterData, fights[name][1] as int)
	print("\nposes seen:")
	var ids: Array = _seen.keys()
	ids.sort()
	for id: String in ids:
		var poses: Array = (_seen[id] as Dictionary).keys()
		poses.sort()
		print("  ", id, ": ", ", ".join(PackedStringArray(poses)))
	print("problems: ", _problems.size())
	for line: String in _problems:
		print("  ", line)
	MusicManager.stop(0.0)
	get_tree().quit(0 if _problems.is_empty() else 1)


## Name -> [encounter, forced draw (-1 rolls)].
func _fights() -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for path: String in ["res://data/encounters/pizzeria_street.tres",
			"res://data/encounters/pinche_gato_tough_guys.tres", "res://data/dev/flushing/two.tres",
			"res://data/dev/flushing/three.tres", "res://data/dev/flushing/four.tres"]:
		out[path.get_file().get_basename()] = [load(path), -1]
	for folder: String in ["res://data/encounters/challenges/", "res://data/encounters/dev/"]:
		for file: String in ResourceLoader.list_directory(folder):
			out[file.get_basename()] = [load(folder + file), -1]
	var lab: Dictionary[String, Array] = {"lab_heavy_heckler": ["heavy", "heckler"],
			"lab_punk_quick": ["punk", "quick"], "lab_caller_punk": ["shot_caller", "punk"],
			"lab_armed": ["armed_punk", "armed_thug"]}
	for name: String in lab:
		var encounter := EncounterData.new()
		for id: String in lab[name]:
			encounter.enemies.append(load("res://data/enemies/dev/%s.tres" % id) as CharacterData)
		out[name] = [encounter, -1]
		if name == "lab_armed":
			out["lab_armed_never"] = [encounter, 0]
			out[name] = [encounter, 1]
	return out


func _fight(name: String, encounter: EncounterData, forced_draw: int) -> void:
	var setup: GantrySetup = GantrySetup.build(GantrySetup.load_preset(&"main_story"))
	var combat: CombatScene = COMBAT.instantiate() as CombatScene
	combat.turn_delay = 0.5
	combat.backdrop = encounter.backdrop
	combat.setup(encounter.enemies, setup.members[0], setup.bag)
	var allies: Array[CharacterState] = []
	for member: CharacterState in setup.members.slice(1):
		allies.append(member)
	combat.setup_party(allies, false, false)
	combat.escalation = encounter.escalation
	get_tree().root.add_child(combat)
	for i: int in 600:
		await get_tree().process_frame
		if combat.battle != null and combat.battle.firearms != null:
			break
	var battle: Battle = combat.battle
	battle.firearms.forced_draw = forced_draw
	var turns: int = 0
	var frames: int = 0
	# Drawn only for a shot (needs --fixed-fps; no GPU particles in the game).
	RenderingServer.render_loop_enabled = false
	while not battle.is_over() and frames < FRAME_LIMIT:
		frames += 1
		# Nobody on the party's side drops: this is about the art.
		for member: Combatant in battle.party:
			member.state.health = member.state.get_max_health()
		if combat.mode == CombatScene.Mode.COMMAND and battle.is_player_turn():
			turns += 1
			var foe: Combatant = battle.get_living_enemies()[0]
			if turns > PATIENCE:
				battle.attack(foe)
			else:
				battle.guard()
		await get_tree().physics_frame
		var fresh: String = _check(name, combat)
		if fresh != "":
			await _save("%s__%s" % [name, fresh])
	# The last blow lands and they drop.
	for i: int in 90:
		await get_tree().physics_frame
		var last: String = _check(name, combat)
		if last != "":
			await _save("%s__%s" % [name, last])
	await _save(name + "_end")
	print("%s: %s after %d party turns%s" % [name, Battle.Outcome.keys()[battle.outcome], turns,
			"" if battle.is_over() else " (FRAME LIMIT)"])
	combat.free()


func _check(name: String, combat: CombatScene) -> String:
	var sprites: Dictionary = combat.get(&"_sprites")
	var labels: Dictionary = combat.get(&"_enemy_names")
	var fresh: String = ""
	for foe: Combatant in combat.battle.enemies:
		var sprite: AnimatedSprite2D = sprites[foe]
		if not sprite.visible:
			continue
		var id: String = String(foe.state.data.id)
		var pose: String = String(sprite.animation)
		var art: Dictionary = _seen.get_or_add(id, {})
		if not art.has(pose):
			art[pose] = true
			fresh = "%s_%s" % [id, pose]
		var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		var used: Rect2i = texture.get_image().get_used_rect()
		var feet: float = sprite.position.y + sprite.offset.y - texture.get_height() / 2.0 + used.end.y
		if absf(feet - sprite.position.y) > 2.0:
			_problems["%s %s %s: feet %d px off" % [name, id, pose, feet - sprite.position.y]] = true
		var left: bool = BossArt.faces_left(sprite.sprite_frames)
		if sprite.flip_h or (sprite.scale.x < 0.0) != (combat.mirrored_field and not left):
			_problems["%s %s %s: turned the wrong way" % [name, id, pose]] = true
		if pose in ["pose_draw", "pose_aim"] and not foe.gun_revealed:
			_problems["%s %s: gun shown before a draw" % [name, id]] = true
	var visible_labels: Array = labels.values().filter(func(l: Label) -> bool: return l.visible)
	for i: int in visible_labels.size():
		for j: int in range(i + 1, visible_labels.size()):
			var a := visible_labels[i] as Label
			var b := visible_labels[j] as Label
			if Rect2(a.position, a.get_minimum_size()).grow(-2).intersects(
					Rect2(b.position, b.get_minimum_size()).grow(-2)):
				_problems["%s: names overlap (%s / %s)" % [name, a.text, b.text]] = true
	return fresh


func _save(stem: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_out, stem])
	RenderingServer.render_loop_enabled = false
