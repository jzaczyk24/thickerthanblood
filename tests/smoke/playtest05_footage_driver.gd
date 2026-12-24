extends Node
## Driver for tests/smoke/playtest05_footage.gd; see there. The same route as
## tests/unit/test_checkpoint_pad.gd, paced for a person to watch.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const CLOTHING: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
## The call with finished staging that Alex can pay for at the start of a fight.
const CALL: String = "On the House"

var _route: RefCounted
var _called: bool = false
var _fights: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var tree: SceneTree = get_tree()
	_route = (load("res://tests/support/route_walkthrough.gd") as GDScript).new(tree)
	var state: Node = tree.root.get_node(^"GameState")
	state.reset()
	# The clean 2002 arrival, as the prologue's drive home leaves it.
	state.set_flag(PrologueScene.STAGE_FLAG, "2002")
	_mark("walk_start")
	tree.change_scene_to_file(TravelHome.SCENE)
	var level: Level = await _level(STREET, 3600)
	_mark("walk_end")
	_mark("arrived")
	await _secs(2.5)

	level = await _go_through(level, CLOTHING)
	await _talk_to(level, _route._shop_npc())
	var shop: ShopMenu = level.shop_menu
	for i: int in 20:
		if shop.is_open():
			break
		await _secs(1.2)
		await _tap(&"interact")
	await _secs(1.5)
	await _highlight(shop, "Lucky chain")
	await _secs(2.5)
	_mark("buy")
	await _tap(&"interact")
	await _secs(2.5)
	await _tap(&"cancel")
	level = await _go_through(level, STREET)

	await _secs(0.5)
	_mark("equip")
	await _status(level)
	await _tap(&"menu_open")
	var menu: ItemMenu = level.item_menu
	await _secs(1.2)
	await _highlight(menu, "Equipment")
	await _tap(&"interact")
	await _secs(1.0)
	await _tap(&"move_down")
	await _secs(0.6)
	await _tap(&"interact")
	await _secs(1.5)
	for i: int in 8:
		if menu._options[menu.get_selected()].begins_with("Accessory"):
			break
		await _tap(&"move_right")
		await _secs(0.3)
	await _secs(0.8)
	await _tap(&"interact")
	await _highlight(menu, "Lucky chain")
	await _secs(2.5)
	await _tap(&"interact")
	_mark("equipped")
	await _secs(3.5)
	for i: int in 3:
		await _tap(&"cancel")
		await _secs(0.3)
	await _status(level)

	level = await _go_through(level, PIZZERIA)
	await _talk_to(level, _route._shop_npc())
	await _read_through(level)
	if level.shop_menu != null and level.shop_menu.is_open():
		await _secs(1.0)
		await _tap(&"cancel")
	level = await _go_through(level, STREET)
	if tree.current_scene == level:
		_mark("walk_start")
		await _route.walk(_route._center(level.get_node(^"World/PizzeriaStreetFight")))
		_mark("walk_end")
	await _fight()
	level = await _level(STREET)
	await _secs(2.0)

	level = await _cross(ROAD)
	await _talk_to(level, _npc(level, "MrsRusso"))
	await _read_through(level)
	level = await _cross(STREET)
	await _talk_to(level, _npc(level, "PizzaMan"))
	await _read_through(level)
	level = await _cross(ROAD)
	await _talk_to(level, _npc(level, "ToughGuy1"))
	for i: int in 60:
		if tree.current_scene != level or not level.dialogue_box.is_open():
			break
		await _secs(2.2)
		await _tap(&"interact")
	await _fight()
	for i: int in 900:
		var now: Level = tree.current_scene as Level
		if now != null and now.scene_file_path == ROAD and now.is_node_ready():
			await _secs(0.5)
			await _read_through(now)
			break
		await tree.physics_frame
	level = await _level(ROAD)
	await _secs(1.0)

	_mark("status_before_save")
	_print_party("before save")
	await _status(level)
	await _tap(&"menu_open")
	await _secs(1.0)
	await _highlight(level.item_menu, "Save")
	await _secs(1.0)
	_mark("save")
	await _tap(&"interact")
	await _secs(2.5)
	await _highlight(level.item_menu, "Return to title")
	await _secs(0.8)
	await _tap(&"interact")
	await _secs(1.0)
	var pause: PauseMenu = level.item_menu.pause_menu
	await _highlight(pause, "Return to title")
	await _secs(0.8)
	await _tap(&"interact")
	await _secs(1.0)
	await _highlight(pause, "Return to title")
	await _secs(0.8)
	await _tap(&"interact")
	for i: int in 600:
		if tree.current_scene is TitleScreen:
			break
		await tree.physics_frame
	_mark("title")
	await _secs(3.0)
	await _tap(&"interact")
	level = await _level(ROAD)
	_mark("continued")
	await _secs(2.0)
	_print_party("after Continue")
	await _status(level)
	await _tap(&"menu_open")
	await _secs(0.8)
	await _highlight(level.item_menu, "Equipment")
	await _tap(&"interact")
	await _secs(0.6)
	await _tap(&"move_down")
	await _secs(0.5)
	await _tap(&"interact")
	await _secs(3.5)
	for i: int in 3:
		await _tap(&"cancel")
		await _secs(0.3)
	await _secs(1.5)
	_mark("end")
	print("walk failures: ", _route.failures, " calls made: ", _called)
	tree.quit(0)


# --- helpers ---

func _mark(label: String) -> void:
	print("MARK %d %s" % [Engine.get_frames_drawn(), label])


func _secs(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame


func _tap(action: StringName) -> void:
	var button: JoyButton = JOY_BUTTON_INVALID
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			button = (event as InputEventJoypadButton).button_index
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _secs(0.07)


func _level(path: String, frames: int = 900) -> Level:
	for i: int in frames:
		var now: Node = get_tree().current_scene
		if now is Level and now.scene_file_path == path and now.is_node_ready() \
				and (now as Level).player.controls_enabled:
			await _secs(0.1)
			return get_tree().current_scene as Level
		await get_tree().physics_frame
	push_error("FOOTAGE never reached " + path)
	get_tree().quit(1)
	return null


func _go_through(level: Level, target: String) -> Level:
	_mark("walk_start")
	var door: Door = _route._door_to(target)
	if level.scene_file_path in [STREET, ROAD]:
		await _route.go(_route._center(door) + Vector2(0, 24))
	await _route.enter(door)
	var out: Level = await _level(target)
	_mark("walk_end")
	return out


func _cross(target: String) -> Level:
	_mark("walk_start")
	await _route.cross(target)
	var out: Level = await _level(target)
	_mark("walk_end")
	return out


func _talk_to(level: Level, who: Npc) -> void:
	_mark("walk_start")
	if who.shop == null:
		await _route.go(who.global_position + Vector2(0, 40))
	_mark("walk_end")
	await _route._face_and_use(who.global_position + Vector2(0, -8), who)


func _npc(level: Level, npc_name: String) -> Npc:
	return level.find_child(npc_name, true, false) as Npc


func _read_through(level: Level) -> void:
	for i: int in 120:
		if not is_instance_valid(level) or not level.is_inside_tree() or not level.dialogue_box.is_open():
			await _secs(0.2)
			if not is_instance_valid(level) or not level.is_inside_tree() or not level.dialogue_box.is_open():
				return
		await _secs(2.2)
		await _tap(&"interact")


func _highlight(menu: ListMenu, label: String) -> void:
	for i: int in 24:
		if menu._options[menu._selected].begins_with(label):
			return
		await _tap(&"move_down")
		await _secs(0.15)
	push_error("FOOTAGE no row %s in %s" % [label, menu._options])


## Start, Status, Alex; read it; all the way out.
func _status(level: Level) -> void:
	await _tap(&"menu_open")
	await _secs(0.8)
	await _highlight(level.item_menu, "Status")
	await _tap(&"interact")
	await _secs(0.5)
	await _tap(&"move_down")
	await _secs(0.5)
	await _tap(&"interact")
	await _secs(3.5)
	for i: int in 3:
		await _tap(&"cancel")
		await _secs(0.25)


func _print_party(label: String) -> void:
	var state: Node = get_tree().root.get_node(^"GameState")
	for member: CharacterState in state.party.members:
		var s: StatBlock = member.get_stats()
		var worn: Array = member.get_worn().map(func(g: EquipmentData) -> String: return String(g.id))
		print("PARTY %s %s LV%d XP%d HP%d SP%d %d/%d/%d/%d/%d %s $%d" % [label, member.data.display_name,
				member.get_level(), member.xp, s.max_health, s.max_stamina, s.attack, s.defense, s.speed,
				s.technique, s.luck, worn, state.money])


func _fight() -> void:
	var tree: SceneTree = get_tree()
	var combat: CombatScene = null
	for i: int in 900:
		combat = tree.current_scene as CombatScene
		if combat != null:
			break
		await tree.physics_frame
	_fights += 1
	_mark("fight%d" % _fights)
	for i: int in 20000:
		if combat.mode == CombatScene.Mode.ENDED:
			break
		if combat.mode == CombatScene.Mode.COMMAND:
			await _secs(1.0)
			if combat.mode != CombatScene.Mode.COMMAND:
				continue
			var actor: Combatant = combat.battle.get_current_actor()
			var hurt: bool = combat.battle.get_living_party().any(func(c: Combatant) -> bool:
					return c.state.health < c.state.get_max_health())
			if not _called and actor.get_display_name() == "Alex" and (hurt or _fights == 2):
				await _call_backup(combat)
			else:
				await _tap(&"interact")
		elif combat.mode == CombatScene.Mode.TARGET:
			await _secs(0.6)
			await _tap(&"interact")
		await tree.physics_frame
	_mark("results%d" % _fights)
	var screen: ResultsScreen = combat.results_screen
	for i: int in 900:
		if screen.is_revealed():
			break
		await tree.physics_frame
	await _secs(5.0)
	print("RESULTS ", screen.get_text().replace("\n", " | "))
	await _tap(&"interact")


func _call_backup(combat: CombatScene) -> void:
	_mark("call")
	while combat._selected != 4:
		await _tap(&"move_down")
		await _secs(0.25)
	await _secs(1.0)
	await _tap(&"interact")
	await _secs(3.0)
	for i: int in combat._options.size():
		if combat._options[combat._selected].begins_with(CALL):
			break
		await _tap(&"move_down")
		await _secs(0.5)
	await _secs(2.5)
	_called = true
	await _tap(&"interact")
