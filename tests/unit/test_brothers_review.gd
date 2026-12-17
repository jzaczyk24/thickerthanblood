extends TestCase
## Sprite brief (2026-12-17): the brothers scale review scene.

const SCENE: PackedScene = preload("res://src/review/brothers_scale_review.tscn")


func after_each() -> void:
	GameState.reset()


func _review() -> BrothersScaleReview:
	var review: BrothersScaleReview = SCENE.instantiate()
	scratch.add_child(review)
	await physics_frames(3)
	return review


func test_runs_without_art_and_names_missing_files() -> void:
	var review: BrothersScaleReview = await _review()
	var problems: PackedStringArray = review.get_slot_problems()
	assert_eq(problems.size(), 4)
	for i: int in 4:
		var path: String = BrothersScaleReview.SLOTS[i]["path"]
		if ResourceLoader.exists(path):
			continue
		assert_true(problems[i].begins_with("MISSING"), problems[i])
		assert_true(problems[i].contains(path.trim_prefix("res://")), problems[i])
		assert_true(review.get_slot_node(i) is BrothersScaleReview.SlotOutline, "outline stands in")


func test_wrong_size_is_reported_with_actual_dimensions() -> void:
	var sheet: String = "res://assets/placeholder/characters/player_sheet.png"
	assert_eq(BrothersScaleReview.load_art(sheet, Vector2i(32, 48)), null, "refused")
	var text: String = BrothersScaleReview.describe_problem(sheet, Vector2i(32, 48))
	assert_true(text.begins_with("WRONG SIZE") and text.contains("want 32x48"), text)


func test_views_switch_slots() -> void:
	var review: BrothersScaleReview = await _review()
	review.show_view(BrothersScaleReview.View.BASELINE)
	assert_true(review.get_baseline().visible)
	for i: int in 4:
		assert_true(not review.get_slot_node(i).visible, "no brothers in the baseline")
	review.show_view(BrothersScaleReview.View.NATIVE_32X48)
	assert_true(not review.get_baseline().visible)
	assert_true(review.get_slot_node(0).visible and review.get_slot_node(1).visible, "32x48 pair")
	assert_true(not review.get_slot_node(2).visible and not review.get_slot_node(3).visible)
	review.show_view(BrothersScaleReview.View.NATIVE_48X64)
	assert_true(review.get_slot_node(2).visible and review.get_slot_node(3).visible, "48x64 pair")
	assert_true(review.describe_view().begins_with("3"))


func test_keys_switch_views_and_toggle_label() -> void:
	var review: BrothersScaleReview = await _review()
	for pair: Array in [[KEY_1, 1], [KEY_3, 3], [KEY_2, 2]]:
		var event := InputEventKey.new()
		event.keycode = pair[0]
		event.pressed = true
		review._unhandled_input(event)
		assert_eq(int(review.view), pair[1])
	var l := InputEventKey.new()
	l.keycode = KEY_L
	l.pressed = true
	review._unhandled_input(l)
	assert_true(not review.is_label_visible(), "label hidden")


func test_feet_stay_planted_across_views() -> void:
	var review: BrothersScaleReview = await _review()
	assert_eq(review.get_baseline().position, BrothersScaleReview.SERGIO_FEET)
	assert_eq(review.get_slot_node(0).position, BrothersScaleReview.SERGIO_FEET)
	assert_eq(review.get_slot_node(2).position, BrothersScaleReview.SERGIO_FEET)
	assert_eq(review.get_slot_node(1).position, BrothersScaleReview.ALEX_FEET)
	assert_eq(review.get_slot_node(3).position, BrothersScaleReview.ALEX_FEET)
	assert_eq(BrothersScaleReview.foot_offset(Vector2i(32, 48)), Vector2(0, -24))
	assert_eq(BrothersScaleReview.foot_offset(Vector2i(48, 64)), Vector2(0, -32))
	assert_eq(review.get_baseline().offset, Vector2(0, -24), "same anchor as the player")


func test_feet_are_on_the_sidewalk() -> void:
	var review: BrothersScaleReview = await _review()
	var ground: TileMapLayer = review.street.get_node("Ground")
	var buildings: TileMapLayer = review.street.get_node("World/Buildings")
	for feet: Vector2 in [BrothersScaleReview.SERGIO_FEET, BrothersScaleReview.ALEX_FEET]:
		var cell: Vector2i = ground.local_to_map(feet)
		assert_eq(ground.get_cell_atlas_coords(cell), Vector2i(1, 0), "sidewalk tile at %s" % cell)
		assert_eq(buildings.get_cell_source_id(cell), -1, "not inside a building")


func test_gameplay_is_scenery_only() -> void:
	var review: BrothersScaleReview = await _review()
	assert_true(not review.street.player.visible, "live player hidden")
	assert_true(review.camera.is_current(), "review camera in charge")
	assert_eq(review.camera.position, BrothersScaleReview.CAMERA_CENTRE, "locked")
	assert_true(not review.street.camera.enabled)
