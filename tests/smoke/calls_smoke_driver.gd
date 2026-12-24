extends Node
## Driver for tests/smoke/calls_smoke.gd; see there. The scene is stepped by
## hand, so each picture is an exact frame of the reel.

const PEOPLE: String = "res://data/characters/%s.tres"
const FOES: Array[String] = ["res://data/enemies/tough_guy_a.tres", "res://data/enemies/tough_guy_b.tres"]

var _out: String = "user://calls_smoke"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	get_tree().root.get_node(^"MusicManager").set_process(false)
	var ids: Array = ((load(PEOPLE % "alex") as CharacterData).kit as AlexKitData).contacts.map(
			func(c: ContactData) -> StringName: return c.id)
	for id: StringName in ids:
		if not _wanted(id):
			continue
		var finished: bool = ResourceLoader.exists(CallShot.DATA + id + ".tres")
		var combat: CombatScene = await _scene(ids, 1 if id == &"alternate_side_parking" else 2)
		var index: int = ids.find(id)
		var targets: Array[Combatant] = combat.battle.get_signature_targets(index)
		combat.battle.use_signature(index, targets[0])
		if id == &"site_clearance":
			await _shot(combat, "1_request_phone_up", 300.0)
			await _shot(combat, "2_request_words", 500.0)
		await _to(combat, func() -> bool: return _has_arrived(combat))
		if finished:
			await _shot(combat, "%s_arrival" % id, 170.0)
		await _to(combat, func() -> bool: return combat._stage._impact_done)
		await _shot(combat, "%s_impact" % id, 60.0)
		if id == &"alternate_side_parking":
			await _shot(combat, "%s_towed" % id, 100.0)
			await _shot(combat, "%s_after" % id, 700.0)
		combat.queue_free()
		await get_tree().process_frame
	if not _wanted(&"everybody_eats"):
		get_tree().quit(0)
		return
	var combat: CombatScene = await _scene(ids.slice(0, 6), 2)
	combat.battle.use_ultimate()
	await _to(combat, func() -> bool: return combat._stage.get_step()["caption"] != "")
	await _shot(combat, "everybody_eats_first_contact", 450.0)
	await _to(combat, func() -> bool: return combat._stage._impact_done)
	await _shot(combat, "everybody_eats_convoy", 60.0)
	get_tree().quit(0)


## The ids after the output directory, or everything.
func _wanted(id: StringName) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	return args.size() < 2 or args.slice(1).has(String(id))


func _scene(book: Array, foes: int) -> CombatScene:
	var states: Array[CharacterState] = []
	for who: String in ["player", "alex", "darius", "tina"]:
		var data: CharacterData = (load(PEOPLE % who) as CharacterData).duplicate() as CharacterData
		if who == "alex":
			var kit: AlexKitData = data.kit.duplicate() as AlexKitData
			kit.start_influence = 6
			kit.max_equipped = 10
			kit.equipped = [] as Array[StringName]
			kit.equipped.assign(book)
			data.kit = kit
		states.append(CharacterState.new(data))
		states[-1].take_damage(40)
	var enemies: Array[CharacterData] = []
	for i: int in foes:
		enemies.append(load(FOES[i]) as CharacterData)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2002
	var combat: CombatScene = (load("res://src/combat/combat_scene.tscn") as PackedScene).instantiate()
	combat.settings.path = ""
	combat.setup_party(states.slice(1))
	combat.setup(enemies, states[0], Inventory.new(), rng)
	get_tree().root.add_child(combat)
	combat.set_physics_process(false)
	await get_tree().create_timer(1.2).timeout
	await _to(combat, func() -> bool:
			return combat.mode == CombatScene.Mode.COMMAND and combat.battle.get_current_actor() == combat.battle.party[1])
	return combat


func _has_arrived(combat: CombatScene) -> bool:
	return combat._staged != null and combat._staged.kind == BattleAction.Kind.CALL and combat._stage.is_playing() \
			and (combat._stage.get_step()["line"] as Dictionary).is_empty() \
			and combat._stage._index > combat._stage._steps.find_custom(
					func(s: Dictionary) -> bool: return s["event"] == CallShot.CONNECTED)


## Steps the fight until [param stop]; everyone but Alex guards.
func _to(combat: CombatScene, stop: Callable) -> void:
	for i: int in 4000:
		if stop.call():
			return
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.battle.guard()
		combat._physics_process(1.0 / 60.0)
		if not combat.is_clock_running():
			await get_tree().process_frame


## Plays [param ms] more of the reel in real time, then takes a picture.
func _shot(combat: CombatScene, title: String, ms: float) -> void:
	var left: float = ms
	while left > 0.0:
		await get_tree().process_frame
		var delta: float = minf(get_process_delta_time(), 0.02)
		combat._physics_process(delta)
		left -= delta * 1000.0
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(title + ".png"))
