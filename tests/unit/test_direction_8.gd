extends TestCase


func test_zero_input_stays_zero() -> void:
	assert_eq(Direction8.snap(Vector2.ZERO), Vector2.ZERO)


func test_cardinals_are_unchanged() -> void:
	for v: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		assert_vec_almost_eq(Direction8.snap(v), v, 0.0001, "cardinal")


func test_diagonals_are_unit_length() -> void:
	for v: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var snapped_vector: Vector2 = Direction8.snap(v)
		assert_almost_eq(snapped_vector.length(), 1.0, 0.0001, "diagonal length")
		assert_vec_almost_eq(snapped_vector, v.normalized(), 0.0001, "diagonal")


func test_analog_input_snaps_to_nearest_direction() -> void:
	assert_vec_almost_eq(Direction8.snap(Vector2(0.95, 0.15)), Vector2.RIGHT, 0.0001, "near east")
	assert_vec_almost_eq(Direction8.snap(Vector2(0.6, 0.5)), Vector2(1, 1).normalized(), 0.0001, "near south-east")
	assert_vec_almost_eq(Direction8.snap(Vector2(-0.1, -0.9)), Vector2.UP, 0.0001, "near north")


func test_small_analog_input_gets_full_unit_length() -> void:
	assert_almost_eq(Direction8.snap(Vector2(0.3, 0.0)).length(), 1.0, 0.0001)


func test_indices_run_clockwise_from_east() -> void:
	assert_eq(Direction8.to_index(Vector2.RIGHT), Direction8.EAST)
	assert_eq(Direction8.to_index(Vector2.DOWN), Direction8.SOUTH)
	assert_eq(Direction8.to_index(Vector2.LEFT), Direction8.WEST)
	assert_eq(Direction8.to_index(Vector2.UP), Direction8.NORTH)
	assert_eq(Direction8.to_index(Vector2(1, -1)), Direction8.NORTH_EAST)
	assert_eq(Direction8.name_of(Direction8.NORTH_EAST), "NE")
