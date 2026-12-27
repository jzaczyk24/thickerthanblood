extends "res://tests/support/slice_walkthrough.gd"
## Playtest 02's acceptance route, on from the first fight, all on foot with
## real input: 12th Road and Mrs. Russo, back by 149th Street to the 14th
## Avenue shops, Pinche Gato to the end (the fight and the lunch), the other
## businesses, the Morales apartment, then save and Continue. Nothing is
## teleported; a walk that can't be made is a failure.

const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST: String = "res://src/levels/whitestone/14th_ave_east.tscn"
const RUSSO_ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const UP_150TH: String = "res://src/levels/whitestone/150th_north.tscn"
const TWELFTH_RD: String = "res://src/levels/whitestone/12th_road.tscn"
const UP_149TH: String = "res://src/levels/whitestone/149th_north.tscn"
const NORTH: String = "res://src/levels/whitestone/149th_street.tscn"
const DELI: String = "res://src/levels/whitestone/deli.tscn"
const BARBER: String = "res://src/levels/whitestone/barber_shop.tscn"
const ELECTRONICS: String = "res://src/levels/whitestone/electronics_shop.tscn"
const APARTMENT: String = "res://src/levels/whitestone/morales_apartment.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"
const CLOTHING: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
const QUEST: StringName = &"substory_01_pinche_gato"
## The coarse route's grid, and how far apart the walker's legs are, in cells.
const GRID: float = 16.0
const LEG: int = 6


func run_route() -> void:
	if level() == null or level().scene_file_path != STREET:
		fail("the route starts on 150th Street")
		return
	await settle()
	# --- Mrs. Russo, by 150th Street and 12th Avenue; back by 149th Street ---
	if not await cross(UP_150TH) or not await cross(RUSSO_ROAD):
		return
	on_beat.call("20_12th_ave")
	await talk_to("MrsRusso")
	_expect_stage(1)
	on_beat.call("21_mrs_russo")
	if not await cross(UP_149TH) or not await cross(TWELFTH_RD) or not await cross(NORTH) or not await cross(WEST):
		return
	on_beat.call("22_14th_ave_by_149th")
	# --- the avenue's businesses ---
	await visit(DELI, "23_deli", "Counter")
	await visit(BARBER, "24_barber", "Barber")
	await visit(ELECTRONICS, "25_electronics", "Clerk")
	# --- Pinche Gato ---
	if not await cross(STREET):
		return
	await talk_to("PizzaMan")
	_expect_stage(2)
	on_beat.call("26_man_with_a_slice")
	if not await cross(UP_150TH) or not await cross(RUSSO_ROAD):
		return
	await _driveway()
	_expect_stage(3)
	await use_node(level().get_node_or_null(^"World/PippoUnderTheCar") as Node2D)
	_expect_stage(4)
	on_beat.call("29_pippo_wont_come")
	if not await cross(UP_150TH) or not await cross(STREET):
		return
	await visit(BODEGA, "30_bodega_tuna", "")
	_expect_stage(5)
	if not await cross(UP_150TH) or not await cross(RUSSO_ROAD):
		return
	await use_node(level().get_node_or_null(^"World/PippoUnderTheCar") as Node2D)
	_expect_stage(6)
	on_beat.call("31_pippo_rescued")
	await talk_to("MrsRusso")
	if not game_state().is_flag_set(Quests.done_flag(QUEST)):
		fail("Pinche Gato isn't complete")
	var player_state: CharacterState = game_state().player
	if player_state.health != player_state.get_max_health():
		fail("lunch didn't restore HP (%d/%d)" % [player_state.health, player_state.get_max_health()])
	notes.append("after lunch: HP %d/%d, $%.2f" % [player_state.health, player_state.get_max_health(), game_state().money / 100.0])
	on_beat.call("32_after_lunch")
	# --- the rest of the shops, then home ---
	if not await cross(UP_150TH) or not await cross(STREET):
		return
	await visit(CLOTHING, "33_clothing", "")
	if not await cross(EAST):
		return
	on_beat.call("34_14th_ave_east")
	await visit(APARTMENT, "35_home", "", false)
	await _save_and_continue()


func _expect_stage(stage: int) -> void:
	var at: int = Quests.stage(QUEST)
	if at != stage:
		fail("Pinche Gato should be at step %d, is at %d" % [stage, at])


## The slice's walk, to the nearest spot he can actually stand on.
func walk(to: Vector2) -> bool:
	return await super.walk(_walker.call(&"nearest_free", level().player, to))


## Walks to [param to] however far: a coarse route over the whole map, walked
## leg by leg by the walker.
func go(to: Vector2) -> bool:
	var player: Player = level().player
	var scene: Node = tree.current_scene
	to = _walker.call(&"nearest_free", player, to)
	if player.global_position.distance_to(to) > 96.0:
		var path: PackedVector2Array = _coarse(player, to)
		if path.is_empty():
			fail("no way from %s to %s in %s" % [player.global_position.round(), to.round(), level().scene_file_path.get_file()])
			return false
		var from: int = 0
		for i: int in range(LEG, path.size() - 2, LEG):
			# A gap that only fits on the coarse route's own grid is walked
			# square by square along it.
			if (_walker.call(&"plan", player, player.global_position, path[i]) as PackedVector2Array).is_empty():
				for cell: int in range(from, i):
					await _walker.call(&"_step_to", player, path[cell])
			if not await walk(path[i]):
				return false
			from = i + 1
			if tree.current_scene != scene:
				return true
	return await walk(to)


func _coarse(player: Player, goal: Vector2) -> PackedVector2Array:
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var start: Vector2 = player.global_position
	var avoid: Array[Rect2] = _walker.call(&"_avoid_rects", player, start, goal)
	var target := Vector2i(((goal - start) / GRID).round())
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var came: Dictionary[Vector2i, Vector2i] = {Vector2i.ZERO: Vector2i.ZERO}
	var head: int = 0
	while head < queue.size() and head < 60000:
		var at: Vector2i = queue[head]
		head += 1
		if at == target:
			break
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = at + step
			if came.has(next):
				continue
			var world: Vector2 = start + Vector2(next) * GRID
			if next != target and (_walker.call(&"_in_any", avoid, world)
					or _walker.call(&"_solid_at", space, player, world, false, Vector2(step))):
				continue
			came[next] = at
			queue.append(next)
	var out := PackedVector2Array()
	if not came.has(target):
		return out
	var cell: Vector2i = target
	while cell != Vector2i.ZERO:
		out.append(start + Vector2(cell) * GRID)
		cell = came[cell]
	out.reverse()
	return out


## Walks along the street into the next map.
func cross(to: String) -> bool:
	var scene: Node = tree.current_scene
	var seam: StreetSeam = null
	for node: Node in level().find_children("*", "Door", true, false):
		if node is StreetSeam and (node as StreetSeam).target_level == to:
			# Two streets can join the same two maps: take the nearer one.
			if seam == null or _center(node as Area2D).distance_to(level().player.global_position) \
					< _center(seam).distance_to(level().player.global_position):
				seam = node as StreetSeam
	if seam == null:
		fail("no street from %s to %s" % [level().scene_file_path.get_file(), to.get_file()])
		return false
	var at: Vector2 = _center(seam)
	var out: Vector2
	if seam.runs_east_west:
		out = Vector2.LEFT if at.x < 200.0 else Vector2.RIGHT
	else:
		out = Vector2.UP if at.y < 200.0 else Vector2.DOWN
	if not await go(at - out * 64.0):
		return false
	var actions: Array[StringName] = _walker.call(&"_actions_for", out, 0.5)
	for action: StringName in actions:
		Input.action_press(action)
	for i: int in 300:
		await tree.physics_frame
		if tree.current_scene != scene:
			break
	for action: StringName in actions:
		Input.action_release(action)
	if tree.current_scene == scene:
		fail("walked at the end of the street and stayed in %s" % to.get_file())
		return false
	return await arrive(to)


## In at the door, talk to whoever is there (leaving any shop menu), out.
func visit(interior: String, beat: String, who: String, use_counter: bool = true) -> void:
	var street: String = level().scene_file_path
	var door: Door = _door_to(interior)
	if door == null:
		fail("no door to %s on %s" % [interior.get_file(), street.get_file()])
		return
	await go(_center(door) + Vector2(0, 24))
	await enter(door)
	if not await arrive(interior):
		return
	await settle()
	if use_counter:
		var npc: Npc = level().get_node_or_null(NodePath("World/" + who)) as Npc if who != "" else _shop_npc()
		if npc == null:
			fail("nobody to talk to in %s" % interior.get_file())
		else:
			await _face_and_use(npc.global_position + Vector2(0, -8), npc)
			if level().dialogue_box.is_open():
				await talk()
			else:
				fail("%s didn't answer" % npc.name)
			await _leave_shop()
	on_beat.call(beat)
	var exit: Door = _door_to(street)
	if exit == null:
		fail("no way out of %s" % interior.get_file())
		return
	await enter(exit)
	await arrive(street)


func _leave_shop() -> void:
	await frames(6)
	var menu: ShopMenu = level().shop_menu
	if menu == null or not menu.is_open():
		return
	await press(&"cancel")
	await frames(6)
	if menu.is_open():
		fail("couldn't leave the shop")


## Up to someone on the street: from the front if there's a way round,
## otherwise from whichever side is open (the men in the driveway stand with
## the car behind them).
func approach(npc: Npc) -> void:
	for side: Vector2 in [Vector2(0, 40), Vector2(0, -40), Vector2(40, 0), Vector2(-40, 0)]:
		var spot: Vector2 = _walker.call(&"nearest_free", level().player, npc.global_position + side)
		if not _coarse(level().player, spot).is_empty():
			await go(spot)
			return


func talk_to(npc_name: String) -> void:
	var npc: Npc = level().find_child(npc_name, true, false) as Npc
	if npc == null:
		fail("%s isn't on %s" % [npc_name, level().scene_file_path.get_file()])
		return
	await approach(npc)
	await _face_and_use(npc.global_position + Vector2(0, -8), npc)
	if not level().dialogue_box.is_open():
		fail("%s didn't answer" % npc_name)
		return
	await talk()


## Walks up to anything with a prompt (the cat) and presses interact, trying
## each side until it answers.
func use_node(node: Node2D) -> void:
	if node == null:
		fail("nothing to use on %s" % level().scene_file_path.get_file())
		return
	await go(node.global_position + Vector2(0, 48))
	for dir: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		var p: Player = level().player
		var spot: Vector2 = node.global_position + dir * 24.0 + Vector2(0, 4)
		if (_walker.call(&"plan", p, p.global_position, spot) as PackedVector2Array).is_empty():
			continue
		await walk(spot)
		await _walker.call(&"face", p, -dir)
		await press(&"interact")
		await frames(4)
		if level().dialogue_box.is_open():
			await talk()
			return
	fail("%s never answered" % node.name)


## The two men by the car: talk, fight, and hear what follows.
func _driveway() -> void:
	await talk_to("ToughGuy1")
	on_beat.call("27_driveway_fight")
	var combat: CombatScene = await _until_combat()
	if combat == null:
		fail("the driveway fight didn't start")
		return
	await _fight(combat)
	# What follows the win is said as soon as the street is back.
	for i: int in 900:
		if level() != null and level().scene_file_path == RUSSO_ROAD and level().is_node_ready():
			break
		await tree.physics_frame
	await frames(30)
	await settle()
	on_beat.call("28_after_the_driveway")


func _save_and_continue() -> void:
	var menu: ItemMenu = level().item_menu
	if menu == null:
		fail("no item menu at home")
		return
	await press(&"menu_open")
	await frames(6)
	var row: int = (menu.get(&"_rows") as Array).find("save")
	if not menu.is_open() or row < 0:
		fail("couldn't open the menu to save")
		return
	for i: int in row:
		await press(&"move_down")
	await press(&"interact")
	await frames(6)
	on_beat.call("36_saved")
	await press(&"menu_open")
	await frames(6)
	var where: String = level().scene_file_path
	var at: Vector2 = level().player.global_position
	var money: int = game_state().money
	var hp: int = game_state().player.health
	tree.change_scene_to_file(game_state().TITLE_SCENE)
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	game_state().reset()
	await frames(10)
	await press(&"interact")
	if not await arrive(where):
		return
	if level().player.global_position.distance_to(at) > 8.0 or game_state().money != money \
			or game_state().player.health != hp or not game_state().is_flag_set(Quests.done_flag(QUEST)):
		fail("Continue didn't come back where and how it was saved")
	on_beat.call("37_continued")
