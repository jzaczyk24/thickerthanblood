extends TestCase
## The first Playtest 05 checkpoint, on a gamepad alone: the clean 2002
## arrival, gear for Alex from the shared bag before any fight, the fight
## outside Jimmy's and the driveway fight through the combat menus, both
## results screens, a save from the menu, a reset and Continue.
##
## Menus and dialogue are driven with joypad events built from each action's
## own binding in project.godot, so an action without one fails here. Walking
## is the route walkthrough's (tests/support), on the move and interact
## actions, whose bindings are checked too.

const Route: GDScript = preload("res://tests/support/route_walkthrough.gd")
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const UP_150TH: String = "res://src/levels/whitestone/150th_north.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const CLOTHING: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
const SHOPPING: ItemData = preload("res://data/equipment/lucky_chain.tres")
const PAD_ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"interact",
		&"cancel", &"menu_open", &"menu_prev", &"menu_next", &"battle_switch", &"map_open"]

var _old_path: String
var _old_hold: float
var _route: RefCounted


func before_each() -> void:
	GameState.reset()
	WorldEvents.requested_fight = null
	_old_hold = TitleCard.hold_time
	TitleCard.hold_time = 0.0
	_old_path = SaveGame.path
	SaveGame.path = "user://test_checkpoint_pad.json"
	SaveGame.delete()
	_route = Route.new(tree)


func after_each() -> void:
	Engine.time_scale = 1.0
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	TitleCard.hold_time = _old_hold
	SaveGame.delete()
	SaveGame.path = _old_path
	WorldEvents.requested_fight = null
	MusicManager.stop(0.0)
	GameState.reset()


# --- Pad ---

## The joypad button bound to [param action].
func _button_for(action: StringName) -> JoyButton:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			return (event as InputEventJoypadButton).button_index
	fail("%s has no joypad button" % action)
	return JOY_BUTTON_INVALID


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = _button_for(action)
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frames(3)


# --- Scenes and walking ---

func _level(path: String, frames: int = 600) -> Level:
	for i: int in frames:
		var now: Node = tree.current_scene
		if now is Level and now.scene_file_path == path and now.is_node_ready() \
				and (now as Level).player.controls_enabled:
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.physics_frame
	fail("never reached %s (at %s)" % [path.get_file(),
			tree.current_scene.scene_file_path if tree.current_scene != null else "nothing"])
	return null


## Walks out through the door to [param target] and waits there.
func _go_through(level: Level, target: String) -> Level:
	var door: Door = _route._door_to(target)
	if door == null:
		fail("no door from %s to %s" % [level.scene_file_path.get_file(), target.get_file()])
		return null
	# Out on a street, come at it from the front first.
	if level.scene_file_path in [STREET, ROAD]:
		await _route.go(_route._center(door) + Vector2(0, 24))
	await _route.enter(door)
	return await _level(target)


## Walks to the end of the street into [param target].
func _cross(target: String) -> Level:
	# 150th Street and Mrs. Russo's 12th Avenue are joined by the block between.
	var here: String = tree.current_scene.scene_file_path
	if (here == STREET and target == ROAD) or (here == ROAD and target == STREET):
		await _route.cross(UP_150TH)
		await _level(UP_150TH)
	await _route.cross(target)
	return await _level(target)


## Walks up to [param who] and presses interact.
func _talk_to(level: Level, who: Npc) -> void:
	if who == null:
		fail("nobody there on %s" % level.scene_file_path.get_file())
		return
	# Shop counters are walked to directly; the street wants the long way.
	if who.shop == null:
		await _route.go(who.global_position + Vector2(0, 40))
	await _route._face_and_use(who.global_position + Vector2(0, -8), who)
	assert_true(level.dialogue_box.is_open(), "%s answers" % who.name)


func _npc(level: Level, npc_name: String) -> Npc:
	return level.find_child(npc_name, true, false) as Npc


func _read_through(level: Level) -> void:
	for i: int in 120:
		if not is_instance_valid(level) or not level.is_inside_tree() or not level.dialogue_box.is_open():
			await physics_frames(4)
			if not is_instance_valid(level) or not level.is_inside_tree() or not level.dialogue_box.is_open():
				return
		await _tap(&"interact")
	fail("the conversation never ended")


## D-pad down until [param menu]'s highlighted row starts with [param label].
func _highlight(menu: ListMenu, label: String) -> bool:
	for i: int in 16:
		if menu._options[menu._selected].begins_with(label):
			return true
		await _tap(&"move_down")
	fail("no row '%s' in %s" % [label, menu._options])
	return false


# --- Fights ---

## Fights through the combat menus: each command menu gets Attack with A (the
## first one also proves D-pad and B work), then the results are read.
func _fight(xp: int, level_after: int) -> void:
	var combat: CombatScene = null
	for i: int in 600:
		combat = tree.current_scene as CombatScene
		if combat != null:
			break
		await tree.physics_frame
	if combat == null:
		fail("the fight never started")
		return
	Engine.time_scale = 4.0
	var looked: bool = false
	for i: int in 2000:
		if combat.mode == CombatScene.Mode.ENDED:
			break
		if combat.mode == CombatScene.Mode.COMMAND and not looked:
			looked = true
			await _tap(&"move_down")
			await _tap(&"interact")
			assert_eq(combat.mode, CombatScene.Mode.SKILL, "D-pad and A open Skills")
			await _tap(&"cancel")
			assert_eq(combat.mode, CombatScene.Mode.COMMAND, "B steps back")
		elif combat.mode in [CombatScene.Mode.COMMAND, CombatScene.Mode.TARGET]:
			await _tap(&"interact")
		await physics_frames(4)
	Engine.time_scale = 1.0
	assert_eq(combat.mode, CombatScene.Mode.ENDED, "the fight ends")
	assert_eq(combat.battle.outcome, Battle.Outcome.VICTORY, "won")
	var screen: ResultsScreen = combat.results_screen
	assert_true(screen != null, "results")
	if screen == null:
		return
	await physics_frames(4)
	await _tap(&"interact")
	assert_true(screen.is_revealed())
	var text: String = screen.get_text()
	for wanted: String in ["+%d XP EACH" % xp, "Sergio", "Alex", "LV %d → %d" % [1, level_after]]:
		assert_true(text.contains(wanted), "%s in:\n%s" % [wanted, text])
	if tree.current_scene == combat:
		await _tap(&"interact")


func _snapshot_party() -> Dictionary:
	var out := {}
	for member: CharacterState in GameState.party.members:
		var stats: StatBlock = member.get_stats()
		var worn := PackedStringArray()
		for gear: EquipmentData in member.get_worn():
			worn.append(String(gear.id))
		out[member.data.id] = [member.get_level(), member.xp, stats.max_health, stats.max_stamina,
				stats.attack, stats.defense, stats.speed, stats.technique, stats.luck, worn]
	return out


func test_the_loop_on_a_gamepad_through_both_fights_and_a_reload() -> void:
	for action: StringName in PAD_ACTIONS:
		var bound: bool = InputMap.action_get_events(action).any(func(e: InputEvent) -> bool:
				return e is InputEventJoypadButton or e is InputEventJoypadMotion)
		assert_true(bound, "%s is on the pad" % action)

	# The clean 2002 arrival, as the prologue's drive home leaves it.
	GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
	Engine.time_scale = 4.0
	tree.change_scene_to_file(TravelHome.SCENE)
	var level: Level = await _level(STREET, 2400)
	Engine.time_scale = 1.0
	if level == null:
		return
	assert_true(GameState.party.get_member(&"alex") != null, "Alex is in the party before any fight")

	# Something to wear: a chain from the clothing shop, into the shared bag.
	level = await _go_through(level, CLOTHING)
	await _talk_to(level, _route._shop_npc())
	var shop: ShopMenu = level.find_children("*", "CanvasLayer", true, false).filter(
			func(n: Node) -> bool: return n is ShopMenu)[0]
	for i: int in 20:
		if shop.is_open():
			break
		await _tap(&"interact")
	assert_true(shop.is_open(), "the shop opens")
	if await _highlight(shop, "Lucky chain"):
		await _tap(&"interact")
	assert_true(GameState.inventory.has(SHOPPING), "bought")
	await _tap(&"cancel")
	assert_true(not shop.is_open())
	level = await _go_through(level, STREET)

	# The field menu, before any fight: Equipment, Alex, accessory, chain.
	await _tap(&"menu_open")
	var menu: ItemMenu = level.item_menu
	assert_true(menu.is_open(), "Start opens the menu")
	if await _highlight(menu, "Equipment"):
		await _tap(&"interact")
	assert_eq(menu.mode, ItemMenu.Mode.PICK)
	await _tap(&"move_down")
	await _tap(&"interact")
	assert_eq(menu.mode, ItemMenu.Mode.EQUIP)
	assert_eq(menu.get_member().data.id, &"alex")
	for i: int in 8:
		if menu._options[menu.get_selected()].begins_with("Accessory"):
			break
		await _tap(&"move_right")
	await _tap(&"interact")
	assert_eq(menu.mode, ItemMenu.Mode.SLOT)
	if await _highlight(menu, "Lucky chain"):
		await _tap(&"interact")
	var alex: CharacterState = GameState.party.get_member(&"alex")
	assert_true(alex.get_worn().any(func(g: EquipmentData) -> bool: return g.id == &"lucky_chain"),
			"Alex wears it")
	for i: int in 3:
		await _tap(&"cancel")
	assert_true(not menu.is_open(), "B all the way out")

	# Outside Jimmy's: meet the man at the counter, then walk out into it.
	level = await _go_through(level, PIZZERIA)
	await _talk_to(level, _route._shop_npc())
	await _read_through(level)
	var counter_shop: Array = level.find_children("*", "CanvasLayer", true, false).filter(
			func(n: Node) -> bool: return n is ShopMenu and (n as ShopMenu).is_open())
	if not counter_shop.is_empty():
		await _tap(&"cancel")
	assert_true(GameState.is_flag_set(&"sub_pizzeria_met"))
	level = await _go_through(level, STREET)
	if tree.current_scene == level:
		await _route.walk(_route._center(level.get_node(^"World/PizzeriaStreetFight")))
	await _fight(40, 1)
	level = await _level(STREET)
	if level == null:
		return
	assert_eq(alex.xp, 40)

	# The driveway: Mrs. Russo asks, the man with the slice points, the fight.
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
		await _tap(&"interact")
	await _fight(60, 2)
	level = await _level_after_talk(ROAD)
	if level == null:
		return
	assert_eq(Quests.stage(&"substory_01_pinche_gato"), 3, "after the fight")
	for member: CharacterState in GameState.party.members:
		assert_eq([member.xp, member.get_level()], [100, 2], member.data.display_name)

	# Save from the menu, forget everything, Continue from the title.
	var saved: Dictionary = _snapshot_party()
	var money: int = GameState.money
	await _tap(&"menu_open")
	if await _highlight(level.item_menu, "Save"):
		await _tap(&"interact")
	assert_true(SaveGame.exists(), "saved")
	await _tap(&"cancel")
	assert_true(not level.item_menu.is_open())
	GameState.reset()
	assert_true(GameState.party.get_member(&"alex") == null, "really gone")
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	await physics_frames(20)
	await _tap(&"interact")
	level = await _level(ROAD)
	assert_eq(_snapshot_party(), saved, "levels, XP, stats and gear")
	assert_eq(GameState.money, money)
	assert_true(GameState.last_results == null, "nothing to show or pay again")
	assert_eq(_route.failures, PackedStringArray(), "the walking")


## A level that may open with a conversation: read it, then wait for control.
func _level_after_talk(path: String) -> Level:
	for i: int in 600:
		var now: Level = tree.current_scene as Level
		if now != null and now.scene_file_path == path and now.is_node_ready():
			await physics_frames(8)
			await _read_through(now)
			break
		await tree.physics_frame
	return await _level(path)
