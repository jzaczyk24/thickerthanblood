extends PrologueScene
## The bakery (James's background). Saturday: in with the empty cart for
## the baker's line, then later the cart goes against the shop window
## (placed by the player) and stays till tomorrow. Sunday
## ([code]pickup[/code]): Ettore and the baker take it out to the trunk.
## Sergio stays in the car. No dialogue.

const ONE_FLIGHT: String = "res://data/dialogue/prologue_2_one_flight.txt"
## Against the shop window, where Sergio can still get out.
const WINDOW_SPOT: Vector2 = Vector2(245, 202)
## The counter runs from x 313 to the right edge of the picture, so the baker
## comes out past that edge and back along the floor in front of it: these two
## points are just off screen, behind the counter and in front of it.
const BEHIND_OFFSTAGE: Vector2 = Vector2(668, 138)
const FRONT_OFFSTAGE: Vector2 = Vector2(668, 290)
## Where the floor in front of the counter meets its left end.
const COUNTER_END: Vector2 = Vector2(296, 282)

@onready var _baker: Npc = %Baker
@onready var _ettore: Npc = %Ettore
@onready var _spot: StoryProp = %CounterSpot
@onready var _door: StoryZone = %DoorZone

var _baker_out: bool = false


func _begin() -> void:
	_ettore.set_present(false)
	if get_stage() == &"pickup":
		await _pickup()
		return
	if not cart.is_pushed():
		if get_cart_place() == "bakery":
			cart.global_position = WINDOW_SPOT
			cart.grabbable = false
		else:
			cart.visible = false
			cart.grabbable = false
	_spot.used.connect(func(_by: Node2D) -> void: _leave_the_cart())
	_door.add_to_group(Player.EXIT_GROUP)
	_door.entered.connect(func(_p: Player) -> void: go_to(STREET, &"bakery_front", &"street", 0.4))
	await fade_in(0.4)
	unlock()
	# Optional: in with the empty cart before the stereo.
	if (cart.is_pushed() and cart.cargo == HandTruck.Cargo.EMPTY
			and not GameState.is_flag_set(&"pro_stereo_loaded") and not GameState.is_flag_set(&"pro_baker_joke")):
		GameState.set_flag(&"pro_baker_joke")
		await say(&"baker", ONE_FLIGHT)


## Wheeled in by the player and set down against the window.
func _leave_the_cart() -> void:
	if not cart.is_pushed() or not GameState.is_flag_set(&"pro_speakers_in_car") or get_cart_place() == "bakery":
		return
	cart.release(WINDOW_SPOT)
	cart.grabbable = false
	set_cart_place("bakery", HandTruck.Cargo.EMPTY)
	PrologueMemory.record(PrologueMemory.HAND_TRUCK, "bakery")
	GameState.set_flag(&"pro_cart_at_bakery")
	await say(&"counter")


func _pickup() -> void:
	cart.global_position = WINDOW_SPOT
	cart.cargo = HandTruck.Cargo.EMPTY
	cart.grabbable = false
	player.visible = false
	if alex != null:
		hold_alex()
		alex.visible = false
	MusicManager.stop(0.0)
	await fade_in(1.0)
	_ettore.set_present(true)
	await wait(0.6)
	await _ettore.walk_to(Vector2(200, 230), 60.0)
	_baker_comes_out()
	await wait(1.2)
	await _ettore.walk_to(Vector2(222, 214), 40.0)
	while not _baker_out:
		await get_tree().physics_frame
	await wait(0.4)
	# They lift it between them and take it out the door to the trunk.
	pose(_ettore, &"carry", cart.global_position.x < _ettore.global_position.x, true)
	pose(_baker, &"carry", cart.global_position.x < _baker.global_position.x, true)
	var lift: Tween = create_tween()
	lift.tween_property(cart, ^"global_position", Vector2(200, 194), 0.8)
	await lift.finished
	var out: Tween = create_tween().set_parallel()
	out.tween_property(cart, ^"global_position", Vector2(166, 186), 1.2)
	_ettore.walk_to(Vector2(150, 190), 30.0)
	_baker.walk_to(Vector2(186, 200), 60.0)
	await out.finished
	unpose(_baker)
	unpose(_ettore)
	cart.visible = false
	_ettore.set_present(false)
	PrologueMemory.record(PrologueMemory.HAND_TRUCK, "ettore_trunk")
	PlaceholderSfx.play(self, &"bump", -10.0)
	await wait(0.8)
	# Back along the front of the counter, never across it.
	await _baker.walk_to(Vector2(290, 262), 60.0)
	await _baker.walk_to(Vector2(400, 282), 60.0)
	await wait(1.0)
	await go_to(MALBA_HOUSE, &"back_step", &"bag", 1.0)


func _baker_comes_out() -> void:
	await _baker.walk_to(BEHIND_OFFSTAGE, 110.0)
	_baker.global_position = FRONT_OFFSTAGE
	_baker.reset_physics_interpolation()
	await _baker.walk_to(COUNTER_END, 130.0)
	await _baker.walk_to(Vector2(290, 230), 60.0)
	_baker_out = true
