extends TestCase
## The acceptance route after the prologue, on foot end to end (playtest 02):
## from the drive over from Malba to Mrs. Russo, Pinche Gato, the shops,
## home, save and Continue. See tests/support/route_walkthrough.gd. The
## prologue before it is test_prologue_walked's.

const Route := preload("res://tests/support/route_walkthrough.gd")

var _old_path: String
var _old_hold: float


func before_each() -> void:
	GameState.reset()
	_old_path = SaveGame.path
	SaveGame.path = "user://test_route.json"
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


func test_from_the_drive_over_to_home_with_pinche_gato_done() -> void:
	GameState.set_flag(&"pro_complete")
	# Out of the Malba back door: the car, the road, the pull-up on 150th.
	GameState.set_location(TravelHome.SCENE, &"")
	tree.change_scene_to_file(TravelHome.SCENE)
	var route: RefCounted = Route.new(tree)
	await route.call(&"run")
	await route.call(&"run_route")
	for line: String in route.get(&"notes"):
		if line.begins_with("after") or line.begins_with("fight") or line.begins_with("150th"):
			print("    ", line)
	var failures: PackedStringArray = route.get(&"failures")
	assert_true(failures.is_empty(), "\n".join(failures))
	var misses: PackedStringArray = (route.get(&"_walker") as RefCounted).get(&"misses")
	assert_true(misses.is_empty(), "walk misses: " + "\n".join(misses))
