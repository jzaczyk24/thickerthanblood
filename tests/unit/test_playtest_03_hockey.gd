extends TestCase
## Playtest 03, item 6: the enlarged actors hid the hockey ball. A light outline
## always, and a ring on top of whoever (or whatever post) is drawn over it.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")

var level: PrologueScene
var puck: HockeyPuck
var goal: Vector2


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _street() -> void:
	GameState.set_flag(&"pro_alex_met")
	GameState.set_flag(PrologueScene.STAGE_FLAG, "street")
	GameState.set_location(PrologueScene.STREET, &"morales_front")
	tree.change_scene_to_file(PrologueScene.STREET)
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == PrologueScene.STREET and tree.current_scene.is_node_ready():
			break
	await physics_frames(2)
	await Walkthrough.new(tree).call(&"settle")
	level = tree.current_scene as PrologueScene
	puck = level.get_node(^"%Puck") as HockeyPuck
	goal = (level.get_node(^"%Goal") as Node2D).global_position
	level.hold_alex()
	_stand(level.player, Vector2(-120, -40))
	_stand(level.alex, Vector2(120, -40))
	_stand(level.get_node(^"%Goalie") as Node2D, Vector2(0, 8))


func _stand(actor: Node2D, from_goal: Vector2) -> void:
	actor.global_position = goal + from_goal


func _covered_at(from_goal: Vector2) -> bool:
	puck.drop(goal + from_goal)
	puck.refresh()
	return puck.covered


func test_marked_behind_either_boy_the_goalie_and_both_posts() -> void:
	await _street()
	var goalie: Node2D = level.get_node(^"%Goalie")
	_stand(goalie, Vector2(150, 8))
	assert_true(not _covered_at(Vector2(0, -90)), "open street")
	for actor: Node2D in [level.player, level.alex]:
		_stand(actor, Vector2(0, -44))
		assert_true(_covered_at(Vector2(0, -64)), "behind %s" % actor.name)
		assert_true((puck.get_node(^"Marker") as Node2D).visible and (puck.get_node(^"Marker") as Node2D).z_index == 1)
		assert_true(not _covered_at(Vector2(0, -34)), "in front of %s it's drawn over him" % actor.name)
		_stand(actor, Vector2(120, -40))
	_stand(goalie, Vector2(0, 8))
	assert_true(_covered_at(Vector2(0, -10)), "against the goalie")
	_stand(goalie, Vector2(150, 8))
	for x: float in [-FRAMING.post_half_width, FRAMING.post_half_width]:
		assert_true(_covered_at(Vector2(x, -8)), "post %d" % x)
		assert_true(not _covered_at(Vector2(x, 6)), "in front of post %d" % x)
	assert_true(not _covered_at(Vector2(0, -12)), "the mesh is see-through")


## Moving under a skater it is still marked, rolls exactly as before and
## scores; once the car comes (goal or timeout) ball and marker are gone.
func test_rolling_scores_the_same_and_the_car_hides_it() -> void:
	for scored: bool in [true, false]:
		await _street()
		level.set(&"hockey", 1)
		_stand(level.alex, Vector2(0, -20))
		_stand(level.get_node(^"%Goalie") as Node2D, Vector2(120, 8))
		if scored:
			puck.drop(goal + Vector2(0, -34))
			puck.velocity = Vector2(0, 250)
			level.alex.global_position = goal + Vector2(60, -40)
		else:
			level.set(&"_shift_time", 1000.0)
		for i: int in 40:
			await tree.physics_frame
			if int(level.get(&"hockey")) == 2:
				break
		assert_eq(int(level.get(&"hockey")), 2, "the car, %s" % ("after a goal" if scored else "on time"))
		assert_eq(int(level.get(&"goals")), 1 if scored else 0)
		var walk: RefCounted = Walkthrough.new(tree)
		for i: int in 600:
			await tree.physics_frame
			if level.dialogue_box.is_open():
				await walk.call(&"talk")
			elif not puck.visible:
				break
		assert_true(not puck.is_visible_in_tree(), "off the street for the car")
		assert_true(not (puck.get_node(^"Marker") as Node2D).is_visible_in_tree(), "marker with it")
		after_each()
