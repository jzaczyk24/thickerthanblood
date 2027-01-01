extends TestCase
## The Stag Lodge (source/art/stag_lodge, docs/STAG_LODGE.md): the room's
## camera and collision, the sign pan, the four bouts' payouts, the one-time
## Fold the World, friendly losses, save/reload and the ring bell.

const VENUE: String = "res://src/levels/queens/underground_venue.tscn"
const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const CHAIR: EquipmentData = preload("res://data/equipment/weapons/grails/fold_the_world.tres")
const CARD: Array[StringName] = [&"wrestling_bout_1", &"wrestling_bout_2", &"wrestling_bout_3", &"wrestling_championship"]

var _old_save_path: String


func before_each() -> void:
	_old_save_path = SaveGame.path
	SaveGame.path = "user://test_stag_lodge.json"
	SaveGame.delete()
	GameState.reset()
	Challenges.pending = PackedStringArray()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	SaveGame.delete()
	SaveGame.path = _old_save_path
	GameState.encounter = null
	GameState.reset()


func _open() -> Level:
	GameState.join_party(&"alex")
	GameState.set_location(VENUE, &"entrance")
	tree.change_scene_to_file(VENUE)
	for i: int in 180:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == VENUE \
				and tree.current_scene.is_node_ready():
			break
	await physics_frames(3)
	return tree.current_scene as Level


## True when Sergio's feet can stand with their origin at [param at].
func _free(level: Level, at: Vector2) -> bool:
	var probe := PhysicsShapeQueryParameters2D.new()
	var feet := CircleShape2D.new()
	feet.radius = 9.5
	probe.shape = feet
	probe.transform = Transform2D(0.0, at + Vector2(0, -8))
	probe.collision_mask = level.player.collision_mask
	probe.exclude = [level.player.get_rid()]
	return level.get_world_2d().direct_space_state.intersect_shape(probe, 1).is_empty()


func _win(id: StringName) -> void:
	Challenges.on_encounter_finished(Challenges.find(id).encounter, true, {})


func test_the_challenger_stands_on_the_mat() -> void:
	for bout: String in ["wrestling_bout_1", "wrestling_championship"]:
		var fight: EncounterData = load("res://data/encounters/challenges/%s.tres" % bout)
		assert_eq(fight.party_drop, 46.0, bout)


func test_the_room_the_camera_and_the_way_out() -> void:
	var level: Level = await _open()
	assert_eq(level.camera.limit_left, -64)
	assert_eq(level.camera.limit_right, 576)
	assert_eq(level.camera.limit_top, -80)
	assert_eq(level.camera.limit_bottom, 400)
	var lodge: Sprite2D = level.get_node(^"Lodge")
	assert_eq(lodge.position, Vector2(-64, -80))
	assert_eq(lodge.texture.get_size(), Vector2(640, 480))
	var door: Door = level.get_node(^"World/ExitDoor")
	assert_eq(door.target_level, WEST)
	assert_eq(door.target_spawn, &"car_west")
	assert_eq(door.position, Vector2(256, 378))
	assert_eq(level.find_spawn(&"entrance").position, Vector2(256, 352))
	assert_eq((level.get_node(^"World/Promoter") as Node2D).position, Vector2(96, 240))
	assert_eq((level.get_node(^"World/Champion") as Node2D).position, Vector2(424, 148))


func test_the_ring_is_solid_and_the_aisle_open() -> void:
	var level: Level = await _open()
	for at: Vector2 in [Vector2(256, 200), Vector2(140, 150), Vector2(370, 110), Vector2(256, 100),
			Vector2(96, 288), Vector2(413, 288), Vector2(25, 154), Vector2(487, 154), Vector2(424, 148)]:
		assert_true(not _free(level, at), "%s is solid" % at)
	# Door mat, up the middle, left to the promoter, and the side walls.
	for y: int in range(232, 371, 6):
		assert_true(_free(level, Vector2(256, y)), "aisle at y %d" % y)
	for x: int in range(130, 257, 6):
		assert_true(_free(level, Vector2(x, 240)), "cross aisle at x %d" % x)
	assert_true(_free(level, Vector2(12, 200)) and _free(level, Vector2(500, 200)))
	assert_true(not _free(level, Vector2(4, 200)) and not _free(level, Vector2(508, 200)))
	assert_true(not _free(level, Vector2(60, 112)))


func test_the_camera_shows_the_sign_then_returns_to_the_party() -> void:
	var level: Level = await _open()
	assert_true(level.call(&"is_showing_sign"))
	assert_true(level.camera.target != level.player)
	level.call(&"end_sign")
	assert_eq(level.camera.target, level.player)


func test_no_sign_pan_on_the_way_back_from_a_bout() -> void:
	GameState.return_position = Vector2(130, 240)
	GameState.has_return_point = true
	var level: Level = await _open()
	assert_true(not level.call(&"is_showing_sign"))


func test_payouts_rematches_and_one_fold_the_world() -> void:
	var start: int = GameState.money
	var paid: int = 0
	for i: int in CARD.size():
		assert_eq(Challenges.why_locked(CARD[i]), "", "%s opens in order" % CARD[i])
		if i + 1 < CARD.size():
			assert_true(Challenges.why_locked(CARD[i + 1]) != "")
		_win(CARD[i])
		paid += [2500, 5000, 7500, 15000][i]
		assert_eq(GameState.money - start, paid, CARD[i])
	assert_true(GameState.party.owns(CHAIR))
	var chairs: int = GameState.party.inventory.get_count(CHAIR)
	for i: int in CARD.size():
		_win(CARD[i])
		paid += [1000, 2000, 3000, 7500][i]
		assert_eq(GameState.money - start, paid, "rematch " + CARD[i])
	assert_eq(GameState.party.inventory.get_count(CHAIR), chairs, "no second Fold the World")


func test_card_record_survives_a_save_and_pays_nothing_twice() -> void:
	GameState.set_location(VENUE, &"entrance")
	for id: StringName in CARD:
		_win(id)
	var money: int = GameState.money
	var chairs: int = GameState.party.inventory.get_count(CHAIR)
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2(256, 352), Vector2.UP)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	for id: StringName in CARD:
		assert_true(Challenges.is_done(id), String(id))
	assert_eq(GameState.money, money)
	assert_eq(GameState.party.inventory.get_count(CHAIR), chairs)
	_win(&"wrestling_championship")
	assert_eq(GameState.money, money + 7500)
	assert_eq(GameState.party.inventory.get_count(CHAIR), chairs)


func test_losing_a_bout_goes_back_to_the_lodge_unpaid() -> void:
	GameState.set_location(VENUE, &"entrance")
	var money: int = GameState.money
	assert_true(Challenges.begin(&"wrestling_bout_1", Vector2(130, 240), Vector2.LEFT))
	GameState.player.take_damage(9999)
	assert_eq(GameState.finish_encounter(false), VENUE)
	assert_eq(GameState.money, money)
	assert_true(GameState.has_return_point)
	assert_true(not Challenges.is_done(&"wrestling_bout_1"))


func test_the_card_fights_in_front_of_the_lodge() -> void:
	for id: StringName in CARD:
		var fight: EncounterData = Challenges.find(id).encounter
		var plate: String = "title" if id == &"wrestling_championship" else "battle"
		assert_eq(fight.backdrop.resource_path, "res://assets/environment/stag_lodge/%s.png" % plate)
		assert_eq(fight.backdrop.get_size(), Vector2(640, 260))
		assert_true(fight.friendly and fight.solo)
		assert_eq(fight.music_cue, &"", "the approved battle music")


func test_the_bell_rings_once_as_a_card_bout_opens() -> void:
	var level: Level = await _open()
	Sfx.played.clear()
	Challenges.requested = &"wrestling_championship"
	assert_true(not Challenges.begin_requested(tree, level.player), "still locked")
	assert_eq(Sfx.played.count(Challenges.BELL_CUE), 0)
	Challenges.requested = &"wrestling_bout_1"
	assert_true(Challenges.begin_requested(tree, level.player))
	assert_eq(Sfx.played.count(Challenges.BELL_CUE), 1)
	for i: int in 30:
		await tree.process_frame
