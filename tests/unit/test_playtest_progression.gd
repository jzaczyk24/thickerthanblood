extends TestCase
## The friends-and-family playtest's whole road, on foot: New Game, the
## prologue, the arrival, Alex's clothes, Jimmy's, the first fight, save and
## Continue, Pinche Gato, level 2, save and Continue again. Then the two fights
## in the other order.

const Prologue := preload("res://tests/support/prologue_walkthrough.gd")
const Route := preload("res://tests/support/route_walkthrough.gd")
const SAVE: String = "user://test_playtest_progression.json"

var _old_path: String
var _old_hold: float


func before_each() -> void:
	GameState.reset()
	_old_path = SaveGame.path
	SaveGame.path = SAVE
	SaveGame.delete()
	_old_hold = TitleCard.hold_time
	TitleCard.hold_time = 0.2
	Engine.time_scale = 4.0


func after_each() -> void:
	Engine.time_scale = 1.0
	TitleCard.hold_time = _old_hold
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	SaveGame.delete()
	SaveGame.path = _old_path
	WorldEvents.requested_fight = null
	MusicManager.stop(0.0)
	GameState.reset()


func test_new_game_to_level_two_with_saves_along_the_way() -> void:
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	for i: int in 30:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	(tree.current_scene as TitleScreen).choose(0)
	var prologue: RefCounted = Prologue.new(tree)
	await prologue.call(&"run", {})
	if not _clean(prologue):
		return
	assert_true(await prologue.call(&"reach", GameState.FIRST_LEVEL), "onto 150th Street")

	# Arrival: both brothers, dressed.
	var route: RefCounted = Route.new(tree)
	await route.call(&"settle", 60.0)
	assert_true(await route.call(&"arrive", GameState.FIRST_LEVEL, 60.0), "control on 150th")
	_assert_one_outfit_each()
	var alex: CharacterState = GameState.party.get_member(&"alex")
	var sergio: CharacterState = GameState.player
	var level_one: Dictionary = {&"player": _stats(sergio), &"alex": _stats(alex)}
	await _change_alexs_jacket(route)

	await route.call(&"run")
	if not _clean(route):
		return
	assert_eq(sergio.xp, 40)
	assert_eq(alex.xp, 40)
	await _save_and_continue(route)
	assert_eq(GameState.player.xp, 40, "once")

	# SP is spent so the meal has something to give back.
	for member: CharacterState in GameState.party.members:
		member.spend_stamina(member.stamina)
	await route.call(&"run_route")
	if not _clean(route):
		return
	_assert_level_two(level_one)
	_assert_one_outfit_each()
	await _save_and_continue(route)
	_assert_level_two(level_one)
	_assert_one_outfit_each()


func test_pinche_gato_first_then_the_fight_outside_jimmys() -> void:
	GameState.set_flag(&"pro_complete")
	GameState.set_location(TravelHome.SCENE, &"")
	tree.change_scene_to_file(TravelHome.SCENE)
	var route: RefCounted = Route.new(tree)
	assert_true(await route.call(&"arrive", Route.STREET, 60.0), "control on 150th")
	var level_one: Dictionary = {&"player": _stats(GameState.player),
			&"alex": _stats(GameState.party.get_member(&"alex"))}
	await route.call(&"run_route")
	if not _clean(route):
		return
	assert_eq(GameState.player.xp, 60)
	assert_true(await route.call(&"cross", Route.STREET), "back to 150th")
	await route.call(&"run")
	if not _clean(route):
		return
	_assert_level_two(level_one)
	await _save_and_continue(route)
	_assert_level_two(level_one)
	_assert_one_outfit_each()


func _clean(walk: RefCounted) -> bool:
	var failures: PackedStringArray = walk.get(&"failures")
	assert_true(failures.is_empty(), "\n".join(failures))
	return failures.is_empty()


func _stats(member: CharacterState) -> Array[int]:
	return [member.get_max_health(), member.get_max_stamina()]


func _assert_level_two(level_one: Dictionary) -> void:
	for member: CharacterState in GameState.party.members:
		assert_eq(member.xp, 100, String(member.data.id))
		assert_eq(member.get_level(), 2, String(member.data.id))
		var before: Array[int] = level_one[member.data.id]
		assert_true(member.get_max_health() > before[0], "%s: max HP grew" % member.data.id)
		assert_true(member.get_max_stamina() >= before[1], "%s: max SP kept" % member.data.id)
	assert_eq(GameState.party.members.size(), level_one.size())


func _assert_one_outfit_each() -> void:
	for id: StringName in GameState.STARTING_OUTFITS:
		for piece: String in GameState.STARTING_OUTFITS[id]:
			var gear: EquipmentData = load("%s%s.tres" % [GameState.OUTFIT_DIR, piece]) as EquipmentData
			var worn: int = 0
			for member: CharacterState in GameState.party.members:
				worn += member.get_worn().count(gear)
			assert_eq(worn + GameState.inventory.get_count(gear), 1, "%s: exactly one" % piece)


## Takes Alex's jacket off and puts it back through the menu, as a player would.
func _change_alexs_jacket(route: RefCounted) -> void:
	var alex: CharacterState = GameState.party.get_member(&"alex")
	var jacket: EquipmentData = load(GameState.OUTFIT_DIR + "alex_black_jacket.tres") as EquipmentData
	var menu: ItemMenu = (tree.current_scene as Level).item_menu
	var slot: int = -1
	for value: int in EquipmentData.Slot.values():
		if alex.get_equipped(value as EquipmentData.Slot) == jacket:
			slot = value
	await route.call(&"press", &"menu_open")
	await route.call(&"frames", 6)
	await _pick(route, menu, "equipment")
	await _pick(route, menu, alex)
	await _pick(route, menu, slot)
	await _pick(route, menu, null)
	assert_true(alex.get_equipped(slot as EquipmentData.Slot) == null, "took it off")
	await _pick(route, menu, slot)
	await _pick(route, menu, jacket)
	assert_true(alex.get_equipped(slot as EquipmentData.Slot) == jacket, "put it back")
	for i: int in 4:
		if not menu.is_open():
			break
		await route.call(&"press", &"cancel")
		await route.call(&"frames", 6)
	assert_true(not menu.is_open(), "out of the menu")


func _pick(route: RefCounted, menu: ItemMenu, row: Variant) -> void:
	var rows: Array = menu.get(&"_rows")
	var at: int = -1
	for i: int in rows.size():
		if typeof(rows[i]) == typeof(row) and rows[i] == row:
			at = i
			break
	assert_true(at >= 0, "no row %s in %s" % [row, menu.get(&"_options")])
	if at < 0:
		return
	menu.call(&"_select", at)
	await route.call(&"frames", 3)
	await route.call(&"press", &"interact")
	await route.call(&"frames", 4)


## Saves from the menu where he stands, quits to the title and Continues.
## Everything saved must come back exactly once.
func _save_and_continue(route: RefCounted) -> void:
	var level: Level = tree.current_scene as Level
	var where: String = level.scene_file_path
	var menu: ItemMenu = level.item_menu
	await route.call(&"press", &"menu_open")
	await route.call(&"frames", 6)
	await _pick(route, menu, "save")
	var saved: Dictionary = _snapshot()
	await route.call(&"press", &"menu_open")
	await route.call(&"frames", 6)
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	GameState.reset()
	await route.call(&"frames", 10)
	await route.call(&"press", &"interact")
	assert_true(await route.call(&"arrive", where), "Continue came back to " + where.get_file())
	await route.call(&"frames", 10)
	var loaded: Dictionary = _snapshot()
	for key: String in saved:
		if key not in ["playtime", "position", "facing"]:
			assert_eq(str(loaded.get(key)), str(saved[key]), "Continue: " + key)


func _snapshot() -> Dictionary:
	return JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
