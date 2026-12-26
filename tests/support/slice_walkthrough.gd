extends RefCounted
## The 0.1 loop after the prologue, played on foot with real input (QA pass,
## 2026-12-20): from wherever 150th Street 2002 hands over control, walk to
## Freddy's, talk to the counter guy, buy a slice through the shop menu,
## walk out, walk into the first street fight, play it through the combat
## menus (Attack, eat the slice when hurt), and come back to the street.
## Every approach is walked by tests/support/walker.gd; nothing is placed.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const SLICE: String = "res://data/items/pizza_slice.tres"

var tree: SceneTree
var on_beat: Callable = func(_name: String) -> void: pass
var failures: PackedStringArray = []
## What happened, in order: combat turns, purchases, HP.
var notes: PackedStringArray = []
var _walker: RefCounted


func _init(scene_tree: SceneTree, _prologue: RefCounted = null) -> void:
	tree = scene_tree
	_walker = (load("res://tests/support/walker.gd") as GDScript).new(scene_tree)


func fail(message: String) -> void:
	failures.append(message)
	push_error("slice walkthrough: " + message)


func level() -> Level:
	return tree.current_scene as Level


func game_state() -> Node:
	return tree.root.get_node(^"GameState")


## The clock the waits below give up by. A film renders slower than real
## time, so it counts game time instead.
func now_ms() -> int:
	if OS.has_feature("movie"):
		return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second
	return Time.get_ticks_msec()


func frames(count: int) -> void:
	for i: int in count:
		await tree.physics_frame


func press(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)


func arrive(path: String, max_seconds: float = 30.0) -> bool:
	var start: int = now_ms()
	while now_ms() - start < max_seconds * 1000.0:
		var scene: Level = level()
		if scene != null and scene.scene_file_path == path and scene.is_node_ready() and scene.player.controls_enabled:
			await frames(4)
			return true
		await tree.physics_frame
	fail("never got control in %s" % path)
	return false


## Walks to [param to]. If something on the street stops him on the way (a
## neighbour's line, a scripted beat), it's answered and the walk resumes.
func walk(to: Vector2) -> bool:
	var scene: Node = tree.current_scene
	for attempt: int in 4:
		var why: String = await _walker.call(&"walk_to", level().player, to)
		if not why.is_empty():
			fail("couldn't walk there in %s: %s" % [level().scene_file_path.get_file() if level() else "?", why])
			return false
		if tree.current_scene != scene or level() == null:
			return true
		# A sped-up test covers more ground a frame (walker.gd).
		if level().player.global_position.distance_to(to) <= maxf(12.0, _walker.call(&"_stride", level().player) * 1.5):
			return true
		notes.append("  (stopped on the way at %s: something to answer)" % level().player.global_position.round())
		await settle()
	fail("kept getting stopped on the way to %s" % to.round())
	return false


## Walks up to [param door] and on into it, as a player walks through a
## doorway: the door is set in a wall, so the last steps push against it.
func enter(door: Door) -> void:
	var scene: Node = tree.current_scene
	var center: Vector2 = _center(door)
	var standable: Vector2 = _walker.call(&"nearest_free", level().player, center)
	var why: String = await _walker.call(&"walk_to", level().player, standable)
	if not why.is_empty():
		fail("couldn't reach the door to %s: %s" % [door.target_level.get_file(), why])
		return
	if tree.current_scene != scene:
		return
	var actions: Array[StringName] = _walker.call(&"_actions_for", center - level().player.global_position, 1.0)
	for action: StringName in actions:
		Input.action_press(action)
	for i: int in 60:
		await tree.physics_frame
		if tree.current_scene != scene:
			break
	for action: StringName in actions:
		Input.action_release(action)
	if tree.current_scene == scene:
		fail("walked into the door to %s and nothing happened" % door.target_level.get_file())


## Answers whatever is said until the player can move again.
func settle(max_seconds: float = 20.0) -> void:
	var start: int = now_ms()
	var calm: int = 0
	while now_ms() - start < max_seconds * 1000.0:
		var scene: Level = level()
		if scene != null and scene.dialogue_box != null and scene.dialogue_box.is_open():
			await talk()
			calm = 0
			continue
		if scene != null and scene.player.controls_enabled:
			calm += 1
			if calm >= 6:
				return
		else:
			calm = 0
		await tree.physics_frame


func talk(choices: Array = []) -> void:
	var box: DialogueBox = level().dialogue_box
	var picks: Array = choices.duplicate()
	var guard: int = 0
	while is_instance_valid(box) and box.is_open() and guard < 200:
		guard += 1
		if box.is_choosing():
			var pick: int = picks.pop_front() if not picks.is_empty() else 0
			for i: int in pick:
				await press(&"move_down")
			await press(&"interact")
			continue
		var text: Label = box.get_node(^"%Text")
		var line: String = "  " + text.text
		if box.visible and (notes.is_empty() or notes[-1] != line):
			notes.append(line)
		await press(&"interact")
	await frames(3)


func run() -> void:
	if not await arrive(STREET, 40.0):
		return
	# Give the camera a moment, as a player's eyes would.
	await frames(30)
	on_beat.call("9_150th_street_control")
	var gs: Node = game_state()
	notes.append("150th St: HP %d/%d, $%.2f" % [gs.player.health, gs.player.get_max_health(), gs.money / 100.0])
	# --- Freddy's ---
	var door: Door = _door_to(PIZZERIA)
	if door == null:
		fail("no door to Freddy's on 150th Street")
		return
	await enter(door)
	if not await arrive(PIZZERIA):
		return
	on_beat.call("10_freddys_inside")
	var counter: Npc = _shop_npc()
	if counter == null:
		fail("nobody behind Freddy's counter")
		return
	await _face_and_use(counter.global_position + Vector2(0, -8), counter)
	if not level().dialogue_box.is_open():
		fail("the counter guy didn't talk")
		return
	await talk([0])
	if not gs.is_flag_set(&"sub_pizzeria_met"):
		fail("talking to the counter guy didn't set sub_pizzeria_met")
	await _buy_slice()
	on_beat.call("11_bought_a_slice")
	# --- back out ---
	var exit: Door = _door_to(STREET)
	if exit == null:
		fail("no way out of Freddy's")
		return
	await enter(exit)
	if not await arrive(STREET):
		return
	on_beat.call("12_back_on_150th")
	# --- the first street fight ---
	var trigger: EncounterTrigger = level().find_child("PizzeriaStreetFight", true, false) as EncounterTrigger
	if trigger == null or not trigger.is_active():
		fail("the street fight isn't waiting outside Freddy's")
		return
	var hp_before: int = gs.player.health
	await walk(_center(trigger))
	var combat: CombatScene = await _until_combat()
	if combat == null:
		fail("walking into the trigger didn't start the fight")
		return
	on_beat.call("13_street_fight")
	await _fight(combat)
	if not await arrive(STREET, 30.0):
		return
	on_beat.call("14_after_the_fight")
	var encounter: EncounterData = load("res://data/encounters/pizzeria_street.tres")
	if not gs.is_flag_set(encounter.get_won_flag()):
		fail("the fight isn't recorded as won")
	notes.append("after the fight: HP %d/%d (was %d), $%.2f" % [gs.player.health, gs.player.get_max_health(), hp_before, gs.money / 100.0])


func _door_to(path: String) -> Door:
	for node: Node in level().find_children("*", "Door", true, false):
		var door: Door = node as Door
		if door.target_level == path:
			return door
	return null


func _center(area: Area2D) -> Vector2:
	for child: Node in area.get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null and shape.shape != null:
			return shape.global_position + shape.shape.get_rect().get_center()
	return area.global_position


func _shop_npc() -> Npc:
	for node: Node in level().find_children("*", "Npc", true, false):
		if (node as Npc).shop != null:
			return node as Npc
	return null


## Walks to the nearest side of [param npc] he can stand on, faces it and
## presses interact, as a player does.
func _face_and_use(target: Vector2, npc: Npc) -> void:
	var p: Player = level().player
	var best: Vector2 = Vector2.INF
	var side: Vector2 = Vector2.ZERO
	for dir: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		var spot: Vector2 = target + dir * (20.0 + npc.talk_reach + 6.0) + Vector2(0, 8)
		var path: PackedVector2Array = _walker.call(&"plan", p, p.global_position, spot)
		if not path.is_empty() and p.global_position.distance_to(spot) < p.global_position.distance_to(best):
			best = spot
			side = dir
	if side == Vector2.ZERO:
		fail("can't reach anywhere in front of %s" % npc.name)
		return
	await walk(best)
	await _walker.call(&"face", p, -side)
	await press(&"interact")
	await frames(4)


func _buy_slice() -> void:
	var menu: ShopMenu = level().shop_menu
	for i: int in 60:
		if menu.is_open():
			break
		await tree.physics_frame
	if not menu.is_open():
		fail("the shop menu never opened")
		return
	var gs: Node = game_state()
	var slice: ItemData = load(SLICE)
	var before: int = gs.inventory.get_count(slice)
	var options: PackedStringArray = menu.get(&"_options")
	var row: int = -1
	for i: int in options.size():
		if options[i].begins_with(slice.display_name):
			row = i
	if row < 0:
		fail("no slice on Freddy's menu: %s" % ", ".join(options))
		return
	await frames(4)
	for i: int in row:
		await press(&"move_down")
	await press(&"interact")
	if gs.inventory.get_count(slice) != before + 1:
		fail("buying a slice didn't add one (%d -> %d)" % [before, gs.inventory.get_count(slice)])
	notes.append("bought a slice: $%.2f left" % (gs.money / 100.0))
	options = menu.get(&"_options")
	var leave: int = options.find("Leave")
	var at: int = menu.get(&"_selected")
	for i: int in wrapi(leave - at, 0, options.size()):
		await press(&"move_down")
	await press(&"interact")
	await frames(6)
	if menu.is_open():
		fail("couldn't leave the shop menu")


func _until_combat() -> CombatScene:
	for i: int in 300:
		if tree.current_scene is CombatScene and tree.current_scene.is_node_ready():
			return tree.current_scene as CombatScene
		await tree.physics_frame
	return null


## Plays the fight through the menus: eat the slice once when the acting
## member is under half health, otherwise Attack the first target.
func _fight(combat: CombatScene) -> void:
	var start: int = now_ms()
	var ate: bool = false
	var commands: int = 0
	while is_instance_valid(combat) and combat.is_inside_tree() and now_ms() - start < 180000:
		if combat.mode == CombatScene.Mode.ENDED:
			notes.append("fight over: %s after %d turns, %d commands" % [Battle.Outcome.keys()[combat.battle.outcome],
					combat.battle.turn_count, commands])
			on_beat.call("13b_fight_result")
			var outcome: Battle.Outcome = combat.battle.outcome
			if outcome != Battle.Outcome.VICTORY:
				fail("lost the first street fight (%s)" % Battle.Outcome.keys()[outcome])
			# One press completes the results screen, a fresh one leaves it.
			await press(&"interact")
			if is_instance_valid(combat) and tree.current_scene == combat:
				await press(&"interact")
			await frames(10)
			return
		if combat.mode == CombatScene.Mode.COMMAND:
			var me: Combatant = combat.battle.get_current_actor()
			commands += 1
			var slice: ItemData = load(SLICE)
			if not ate and me.state.health * 2 < me.state.get_max_health() and combat.battle.inventory.get_count(slice) > 0:
				notes.append("  %s eats the slice at %d HP" % [me.get_display_name(), me.state.health])
				await _menu_to(combat, 3)
				await frames(4)
				var row: int = -1
				var options: PackedStringArray = combat.get_options()
				for i: int in options.size():
					if options[i].begins_with(slice.display_name):
						row = i
				if row >= 0:
					await _menu_to(combat, row)
					await frames(4)
					if combat.mode == CombatScene.Mode.TARGET:
						await press(&"interact")
					ate = true
					continue
				await press(&"cancel")
			await _menu_to(combat, 0)
			await frames(3)
			if combat.mode == CombatScene.Mode.TARGET:
				await press(&"interact")
			continue
		await tree.physics_frame
	fail("the fight didn't end in 3 minutes")


## Moves the combat menu cursor to [param index] with presses and picks it.
func _menu_to(combat: CombatScene, index: int) -> void:
	var at: int = combat.get(&"_selected")
	var count: int = combat.get_options().size()
	for i: int in wrapi(index - at, 0, maxi(count, 1)):
		await press(&"move_down")
	await press(&"interact")
