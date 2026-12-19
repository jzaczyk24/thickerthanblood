extends TestCase
## The SPD turn queue (docs/COMBAT_DESIGN.md "Turn order", ADR 0010).


class Actor:
	var name: String
	var speed: float
	func _init(actor_name: String, spd: float) -> void:
		name = actor_name
		speed = spd


func _timeline(actors: Array[Actor]) -> TurnTimeline:
	var timeline := TurnTimeline.new(func(a: Object) -> float: return (a as Actor).speed)
	for actor: Actor in actors:
		timeline.add(actor)
	return timeline


func _names(list: Array[Object]) -> String:
	return " ".join(list.map(func(a: Object) -> String: return (a as Actor).name))


## Takes [param turns] real turns, each standard, and names who acted.
func _play(timeline: TurnTimeline, turns: int) -> String:
	var acted: Array[Object] = []
	for i: int in turns:
		var actor: Object = timeline.next()
		acted.append(actor)
		timeline.finish_turn(actor)
	return _names(acted)


func test_faster_acts_more_often() -> void:
	var t := _timeline([Actor.new("a", 20), Actor.new("b", 10)] as Array[Actor])
	assert_eq(_play(t, 6), "a b a a b a", "twice as fast, twice the turns")


func test_ties_go_to_encounter_order_then_longest_wait() -> void:
	var t := _timeline([Actor.new("p", 10), Actor.new("e", 10)] as Array[Actor])
	assert_eq(_play(t, 4), "p e p e")


func test_forecast_shows_eight_with_repeats() -> void:
	var t := _timeline([Actor.new("a", 30), Actor.new("b", 10)] as Array[Actor])
	var upcoming: Array[Object] = t.forecast()
	assert_eq(upcoming.size(), 8)
	assert_eq(_names(upcoming), "a a b a a a b a", "at the tie b has waited longer")


func test_forecast_matches_what_happens() -> void:
	var t := _timeline([Actor.new("a", 13), Actor.new("b", 7), Actor.new("c", 10), Actor.new("d", 10)] as Array[Actor])
	var predicted: String = _names(t.forecast(12))
	assert_eq(_play(t, 12), predicted, "preview and actual order agree")


func test_forecast_starts_with_whoever_is_acting() -> void:
	var a := Actor.new("a", 10)
	var t := _timeline([a, Actor.new("b", 12)] as Array[Actor])
	var now: Object = t.next()
	assert_eq((now as Actor).name, "b")
	assert_eq(t.forecast()[0], now)
	assert_eq(t.forecast().size(), 8)


func test_forecast_previews_the_current_actions_cost() -> void:
	var t := _timeline([Actor.new("a", 10), Actor.new("b", 5)] as Array[Actor])
	t.next()
	assert_eq(_names(t.forecast(3)), "a b a")
	assert_eq(_names(t.forecast(3, TurnTimeline.QUICK)), "a a b", "a quick action comes round sooner")


func test_speed_change_keeps_progress() -> void:
	var a := Actor.new("a", 10)
	var b := Actor.new("b", 20)
	var t := _timeline([a, b] as Array[Actor])
	t.finish_turn(t.next())  # b at 20: five time units, a has 50 left
	assert_almost_eq(t.get_work(a), 50.0)
	a.speed = 25.0  # a buff applies to what's left
	assert_almost_eq(t.get_work(a), 50.0, 0.001, "progress isn't erased")
	assert_eq((t.next() as Actor).name, "a", "2 time units to go beats b's 5")


func test_shift_advances_and_delays_within_bounds() -> void:
	var a := Actor.new("a", 10)
	var b := Actor.new("b", 10)
	var t := _timeline([a, b] as Array[Actor])
	t.shift(b, -35)
	assert_almost_eq(t.get_work(b), 65.0)
	assert_eq((t.forecast(1)[0] as Actor).name, "b", "advanced ahead of a")
	t.shift(b, -500)
	assert_almost_eq(t.get_work(b), 0.0)
	t.shift(a, 500)
	assert_almost_eq(t.get_work(a), TurnTimeline.MAX_WORK)


func test_removed_actor_leaves_and_rejoins_with_full_work() -> void:
	var a := Actor.new("a", 10)
	var b := Actor.new("b", 10)
	var t := _timeline([a, b] as Array[Actor])
	t.remove(b)
	assert_eq(_names(t.forecast(3)), "a a a")
	t.add(b)
	assert_almost_eq(t.get_work(b), TurnTimeline.START_WORK)
	assert_true(t.forecast(8).has(b))


func test_slow_actor_still_acts() -> void:
	var t := _timeline([Actor.new("a", 0), Actor.new("b", 10)] as Array[Actor])
	assert_true(t.forecast(20).any(func(x: Object) -> bool: return (x as Actor).name == "a"), "SPD below 1 counts as 1")
