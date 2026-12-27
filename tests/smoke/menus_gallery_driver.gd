extends Node
## Driver for tests/smoke/menus_gallery.gd; see there.

var _out: String = "user://menus"
var _results: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var tree: SceneTree = get_tree()
	var gs: Node = tree.root.get_node(^"GameState")
	var save: GDScript = load("res://src/core/save_game.gd") as GDScript
	save.set(&"path", "user://menus_gallery.json")
	Engine.time_scale = 3.0
	gs.call(&"reset")
	gs.call(&"set_flag", &"pro_complete")
	var travel: String = "res://src/levels/prologue/travel_home.tscn"
	gs.call(&"set_location", travel, &"")
	tree.change_scene_to_file(travel)
	var route: RefCounted = (load("res://tests/support/route_walkthrough.gd") as GDScript).new(tree)
	await route.call(&"arrive", route.get(&"STREET"), 60.0)
	await _frames(90)
	await _shot("01_arrival_150th_street")
	await _press(&"map_open")
	await _frames(20)
	await _shot("02_map")
	await _press(&"cancel")
	await _frames(20)
	await _press(&"menu_open")
	await _frames(10)
	await _shot("03_party_menu")
	var menu: Node = tree.current_scene.get(&"item_menu")
	await _pick(menu, "equipment")
	var members: Array = menu.call(&"get_party").get(&"members")
	await _pick(menu, members[0])
	await _shot("04_equipment_sergio")
	await _press(&"menu_next")
	await _shot("05_equipment_alex")
	for i: int in 4:
		if menu.call(&"is_open"):
			await _press(&"cancel")
			await _frames(6)
	route.set(&"on_beat", _beat)
	await route.call(&"run")
	await route.call(&"run_route")
	for message: String in route.get(&"failures"):
		print("route: ", message)
	await _phonebook()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://menus_gallery.json"))
	tree.quit(0)


func _beat(name: String) -> void:
	if name == "13b_fight_result":
		_results += 1
		_later("06_victory" if _results == 1 else "07_level_up")
	elif name == "13_street_fight":
		_later("06_first_fight")
	elif name == "28_after_the_driveway":
		_later("08_after_the_driveway")


func _later(name: String) -> void:
	for i: int in 3:
		await get_tree().physics_frame
	await _shot(name)


func _phonebook() -> void:
	var tree: SceneTree = get_tree()
	var gs: Node = tree.root.get_node(^"GameState")
	var combat: Node = (load("res://src/combat/combat_scene.tscn") as PackedScene).instantiate()
	var alex: Resource = gs.get(&"party").call(&"get_member", &"alex").get(&"data")
	var state: RefCounted = gs.get(&"party").call(&"get_member", &"alex")
	var foes: Array[CharacterData] = [load("res://data/enemies/placeholder_enemy.tres") as CharacterData]
	combat.call(&"setup", foes, state, gs.get(&"inventory"), RandomNumberGenerator.new())
	tree.current_scene.free()
	tree.root.add_child(combat)
	tree.current_scene = combat
	for i: int in 600:
		combat.call(&"fast_forward")
		if combat.get(&"mode") == CombatScene.Mode.COMMAND:
			break
		await tree.physics_frame
	await _frames(30)
	combat.call(&"choose", 4)
	await _frames(20)
	await _shot("09_phonebook")
	# Past the four visible rows, so the list has actually scrolled.
	for i: int in 4:
		await _press(&"move_down")
	await _shot("10_phonebook_scrolled")


func _pick(menu: Node, row: Variant) -> void:
	var rows: Array = menu.get(&"_rows")
	for i: int in rows.size():
		if typeof(rows[i]) == typeof(row) and rows[i] == row:
			menu.call(&"_select", i)
			break
	await _frames(3)
	await _press(&"interact")
	await _frames(6)


func _press(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
