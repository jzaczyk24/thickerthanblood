extends TestCase
## GP01, Gantry Plaza: eight screens, three hours, their doorways, the crowd,
## the point of no return, the finale's storyboard and battle art.

const Walker: GDScript = preload("res://tests/support/walker.gd")
const Slices: GDScript = preload("res://src/dev/dev_slices.gd")

var _save_before: String = ""


func before_each() -> void:
	GameState.reset()
	GantryPark.forced_time = &""
	_save_before = SaveGame.path
	SaveGame.path = "user://test_gantry_park.json"


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact"]:
		Input.action_release(action)
	SaveGame.delete()
	DirAccess.remove_absolute(GantryGate.backup_path())
	DevBuild.leave()
	SaveGame.path = _save_before
	GantryPark.forced_time = &""
	if tree.current_scene != null:
		tree.unload_current_scene()
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.stop(0.0)
	GameState.reset()
	await physics_frames(2)


# ---- helpers ------------------------------------------------------------------

func _wait_for(path: String) -> Node:
	for n: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(2)
			return tree.current_scene
		await tree.physics_frame
	fail("never reached " + path)
	return null


func _four() -> void:
	for id: StringName in TravelingParty.IDS:
		GameState.join_party(id)
		GameState.travel.join(id)


func _open(map: StringName, spawn: StringName = &"entrance") -> GantryPark:
	var path: String = GantryParkPlan.scene_of(map)
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _wait_for(path) as GantryPark


func _ready_the_gate() -> void:
	_four()
	for flag: StringName in GantryGate.FREE_NIGHT_FLAGS.values():
		GameState.set_flag(flag)


func _followers_on_floor(park: GantryPark, what: String) -> void:
	assert_eq(park.field_party.active().size(), 3, what + ": three walk behind")
	for follower: Follower in park.field_party.active():
		assert_true(GantryParkPlan.on_floor(park.map, follower.global_position + Vector2(0, -8)),
				"%s: %s is off the floor at %s" % [what, follower.name, follower.global_position])


# ---- art and data --------------------------------------------------------------

func test_every_plate_loads_at_native_size() -> void:
	var seen: int = 0
	for time: StringName in GantryParkPlan.TIMES:
		for map: StringName in GantryParkPlan.MAPS:
			var plate: Texture2D = load(GantryParkPlan.plate_path(map, time))
			assert_true(plate != null and plate.get_size() == Vector2(640, 360), "%s %s" % [time, map])
			seen += 1
	assert_eq(seen, 24, "24 environment plates")
	for id: String in ["01_just_business", "02_collateral_damage", "03_his_fathers_son"]:
		assert_eq((load(GantryStage.plate_path(id)) as Texture2D).get_size(), Vector2(640, 260), id)
	for id: String in ["across_the_river", "settlement", "aftermath", "his_fathers_son"]:
		assert_eq((load(GantryStage.plate_path(id)) as Texture2D).get_size(), Vector2(640, 360), id)


func test_thirteen_storyboard_shots() -> void:
	assert_eq(GantryStage.SHOTS.size(), 13)
	var beats: Array[int] = []
	for shot: Dictionary in GantryStage.SHOTS:
		assert_true(ResourceLoader.exists(GantryStage.plate_path(shot["plate"])), shot["title"])
		if int(shot["beat"]) >= 0:
			beats.append(shot["beat"])
	assert_eq(beats, [0, 1, 2, 3, 4, 5, 6, 7] as Array[int], "the eight portrait beats, in order")
	assert_eq(GantryStage.SHOTS[7]["title"], "Alex", "the cut to Alex comes before Sergio's smile")


func test_every_map_is_reachable_and_walls_keep_off_the_floor() -> void:
	var seen: Array[StringName] = [&"approach"]
	for map: StringName in seen:
		for door: Dictionary in GantryParkPlan.doors_of(map):
			if not seen.has(door["to"]):
				seen.append(door["to"])
	assert_eq(seen.size(), 8, "eight connected maps")
	for map: StringName in GantryParkPlan.MAPS:
		for wall: Rect2 in GantryParkPlan.walls_of(map):
			for rect: Rect2 in GantryParkPlan.FLOOR[map]:
				assert_true(not wall.intersects(rect), "%s: a wall covers floor" % map)
		# Every bit of screen is floor or solid: nothing leads into the river.
		for x: int in range(2, 640, 6):
			for y: int in range(2, 360, 6):
				var at := Vector2(x, y)
				assert_true(GantryParkPlan.on_floor(map, at) or GantryParkPlan.walls_of(map).any(
						func(w: Rect2) -> bool: return w.has_point(at)), "%s: gap at %s" % [map, at])


func test_the_river_stops_the_party() -> void:
	_four()
	var pier: GantryPark = await _open(&"pier")
	var player: Player = pier.player
	for direction: Vector2 in [Vector2(-600, 0), Vector2(600, 0), Vector2(0, -400)]:
		assert_true(player.test_move(player.global_transform, direction), "rail: %s" % direction)


func test_the_street_walks_to_the_approach_and_back() -> void:
	_four()
	var street: String = GantryParkPlan.STREET_SCENE
	GameState.set_location(street, GantryParkPlan.STREET_SPAWN)
	tree.change_scene_to_file(street)
	var outside: QueensStreet = await _wait_for(street) as QueensStreet
	if outside == null:
		return
	var door: Door = outside.get_node("World/Door_gantry_plaza")
	assert_eq(door.target_level, GantryParkPlan.APPROACH_SCENE)
	Input.action_press(&"move_up")
	var approach: Node = await _wait_for(door.target_level)
	Input.action_release(&"move_up")
	if approach == null:
		return
	Input.action_press(&"move_down")
	outside = await _wait_for(street) as QueensStreet
	Input.action_release(&"move_down")
	await physics_frames(6)
	assert_eq(tree.current_scene, outside, "no bounce back into the park")


## Eight doorways, both ways, at all three hours: 48 walks on real input,
## with three followers coming through every one.
func test_forty_eight_round_trips_with_the_party_behind() -> void:
	_four()
	var walks: int = 0
	for time: StringName in GantryParkPlan.TIMES:
		GantryPark.forced_time = time
		for link: Array in GantryParkPlan.LINKS:
			var here: StringName = link[0]
			var there: StringName = link[2]
			var park: GantryPark = await _open(here)
			if park == null:
				return
			for leg: Array in [[here, link[1], there], [there, link[3], here]]:
				var what: String = "%s %s -> %s" % [time, leg[0], leg[2]]
				var goal: Vector2 = GantryParkPlan.door_rect(leg[0], leg[1]).get_center() + Vector2(0, 8)
				var walker: RefCounted = Walker.new(tree)
				await walker.call(&"walk_to", park.player, goal, 6.0)
				park = await _wait_for(GantryParkPlan.scene_of(leg[2])) as GantryPark
				if park == null:
					return
				walks += 1
				await physics_frames(40)
				assert_eq(tree.current_scene, park, what + ": no bounce")
				assert_eq(park.time, time, what + ": same hour")
				_followers_on_floor(park, what)
	assert_eq(walks, 48)


# ---- the crowd -----------------------------------------------------------------

func test_crowd_thins_with_the_hour_and_stays_on_the_paving() -> void:
	_four()
	var counts: Dictionary[StringName, int] = {}
	for time: StringName in GantryParkPlan.TIMES:
		GantryPark.forced_time = time
		counts[time] = 0
		for map: StringName in GantryParkPlan.MAPS:
			var park: GantryPark = await _open(map)
			await physics_frames(30)
			var crowd: Node = park.get_node(^"World/Pedestrians")
			counts[time] += crowd.get_child_count()
			for person: Node2D in crowd.get_children():
				var at: Vector2 = person.position
				if at.x > 30.0 and at.x < 610.0:
					assert_true(GantryParkPlan.on_floor(map, at + Vector2(0, -2)),
							"%s %s: someone at %s is off the paving" % [time, map, at])
	assert_true(counts[&"day"] > counts[&"sunset"] and counts[&"sunset"] > counts[&"night"], str(counts))
	assert_true(counts[&"night"] > 0, "a few are out at midnight " + str(counts))


# ---- the point of no return -----------------------------------------------------

func test_ordinary_midnight_never_offers_the_finale() -> void:
	_four()
	GantryPark.forced_time = &"night"
	GameState.set_flag(GantryGate.FREE_NIGHT_FLAGS[&"player"])
	var arena: GantryPark = await _open(&"arena")
	assert_true(arena.get_node_or_null(^"World/Confrontation") == null)
	assert_true(not arena.begin_finale())
	assert_true(not arena.is_cleared())


func test_after_all_four_nights_the_bridge_is_cleared_and_asks_first() -> void:
	_ready_the_gate()
	var arena: GantryPark = await _open(&"arena")
	assert_eq(arena.time, &"night", "the confrontation is at night")
	assert_true(arena.get_node_or_null(^"World/Pedestrians") == null, "no civilians")
	assert_true(arena.get_node_or_null(^"World/Confrontation") != null)
	arena.ask_to_begin()
	assert_true(arena.dialogue_box.is_open(), "it asks")
	assert_true(not SaveGame.exists(), "nothing happens until the answer")


func test_committing_keeps_a_recoverable_save() -> void:
	_ready_the_gate()
	GameState.money = 1234
	GameState.set_location(GantryParkPlan.scene_of(&"arena"), &"entrance")
	assert_true(GantryGate.keep_save(Vector2(320, 300), Vector2.UP))
	assert_true(SaveGame.exists())
	assert_true(FileAccess.file_exists(GantryGate.backup_path()), "a copy later saves leave alone")
	GameState.money = 0
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_eq(GameState.money, 1234)
	for id: StringName in TravelingParty.IDS:
		assert_true(GameState.party.get_member(id) != null, id)


func test_a_won_finale_is_remembered_and_closes_the_gate() -> void:
	_ready_the_gate()
	var finale := GantryFinale.new()
	finale.return_scene = GantryParkPlan.scene_of(&"arena")
	finale._come_back(&"won")
	finale.free()
	assert_true(GameState.is_flag_set(GantryGate.WON_FLAG))
	assert_eq(GameState.spawn, GantryGate.AFTER_SPAWN)
	assert_true(not GantryGate.ready())


# ---- the fight's staging --------------------------------------------------------

func test_each_movement_has_its_background_and_sergio_stands_left() -> void:
	var expected: Array[String] = ["01_just_business", "02_collateral_damage", "03_his_fathers_son"]
	for phase: int in 3:
		var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
		finale.preset = GantrySetup.load_preset(&"main_story")
		finale.start_phase = phase
		finale.skip_dialogue = true
		finale.turn_delay = 0.0
		scratch.add_child(finale)
		for n: int in 120:
			if finale.combat != null and finale.combat.boss_hud != null:
				break
			await tree.process_frame
		var hud: BossHud = finale.combat.boss_hud
		hud.drive_music = false
		assert_true(finale.combat._background.texture.resource_path.ends_with(expected[phase] + ".png"),
				"movement %d" % (phase + 1))
		assert_true(hud._sergio_face.position.x < hud._viktor_face.position.x, "Sergio left, Volkov right")
		finale.free()


func test_the_last_hit_is_remembered_whoever_lands_it() -> void:
	for who: StringName in TravelingParty.IDS:
		var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
		finale.preset = GantrySetup.load_preset(&"main_story")
		finale.skip_dialogue = true
		finale.turn_delay = 1000.0
		scratch.add_child(finale)
		for n: int in 120:
			if finale.combat != null and finale.combat.battle != null:
				break
			await tree.process_frame
		var battle: Battle = finale.combat.battle
		var actor: Combatant = null
		for member: Combatant in battle.party:
			if member.state.data.id == who:
				actor = member
		var action := BattleAction.new(BattleAction.Kind.ATTACK, actor, battle.enemies[0])
		var hit := BattleAction.Hit.new(battle.enemies[0])
		hit.damage = 5
		action.hits.append(hit)
		finale._note_last_hit(action)
		assert_eq(finale.finisher, who)
		finale.stage.aftermath(finale.finisher, null)
		assert_true(finale.stage.actors.has(who) and finale.stage.actors.has(&"player"), "%s and Sergio" % who)
		assert_true(not finale.stage.actors.has(&"volkov"), "his fate stays open")
		finale.free()


# ---- the development selector ----------------------------------------------------

func test_every_development_entry_starts_on_its_own_slot() -> void:
	for entry: Dictionary in Slices.GANTRY_ENTRIES:
		var scene: String = Slices.start_gantry(entry["id"])
		assert_true(scene != "" and ResourceLoader.exists(scene), String(entry["id"]))
		assert_true(SaveGame.path.begins_with(Slices.SAVE_DIR), "%s saves apart" % entry["id"])
		if entry["id"] == &"gp01_night":
			assert_eq(GantryPark.current_time(), &"night")
			assert_true(not GantryGate.ready(), "midnight exploration isn't the finale")
		if entry["id"] in [&"gp01_before", &"gp01_finale"]:
			assert_true(GantryGate.ready(), String(entry["id"]))
		DevBuild.leave()
		SaveGame.path = "user://test_gantry_park.json"
