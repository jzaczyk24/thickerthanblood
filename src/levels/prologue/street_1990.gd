extends PrologueScene
## Prologue 2 and 3 / One flight, Three fifty-eight. 150th Street, 1990.
## James's Before Eleven street is painted over an invisible blockout that
## keeps the collision, zones and hotspots.
##
## Meet Alex, find Lou with the hand truck under his refrigerator, push it
## through his door (the climb is in lou_landing), take the empty cart to
## the stereo seller, walk the stereo to Ettore's car at the bakery, leave
## the cart inside (bakery), get in the car.
##
## The next morning ([code]bakery_stop[/code]): the car, still parked outside
## the Moraleses'. Then the bakery, where Ettore picks up the hand truck.

const NEXT_MORNING: String = "res://data/dialogue/prologue_6_the_ride.txt"
const STREET_DIALOGUE: String = "res://data/dialogue/prologue_3_three_fifty_eight.txt"
const LOU_CART: Vector2 = Vector2(480, 268)
const SELLER_CART: Vector2 = Vector2(1268, 268)
## How far the car moves to sit outside the Morales house.
const CAR_AT_HOUSE: float = -600.0

@onready var _lou: Npc = %Lou
@onready var _seller: Npc = %Seller
@onready var _ettore: Npc = %Ettore
@onready var _stereo: StoryProp = %Stereo
@onready var _clock: StoryProp = %Clock
@onready var _seller_spot: StoryProp = %SellerSpot
@onready var _car: StoryProp = %Car
@onready var _trunk: StoryProp = %Trunk
@onready var _car_door: StoryProp = %CarDoor
@onready var _cart_in_window: StoryProp = %CartInWindow
@onready var _lou_door: StoryZone = %LouDoorZone
@onready var _bakery_door: StoryZone = %BakeryDoorZone
@onready var _car_zone: StoryZone = %CarZone


func _begin() -> void:
	if get_stage() == &"bakery_stop":
		await _bakery_stop()
		return
	_show_car(GameState.is_flag_set(&"pro_stereo_loaded"))
	if GameState.is_flag_set(&"pro_speakers_in_car"):
		_car.set_label("ETTORE'S CAR (SPEAKERS IN THE BACK SEAT)")
	_stereo.set_present(not GameState.is_flag_set(&"pro_stereo_loaded"))
	_stereo.set_interactive(GameState.is_flag_set(&"pro_cart_at_seller"))
	_cart_in_window.set_present(get_cart_place() == "bakery")
	# The 3:58 clock belongs to the seller's beat.
	_clock.set_present(GameState.is_flag_set(&"pro_fridge_done"))
	_place_cart()
	if GameState.is_flag_set(&"pro_fridge_done"):
		_lou.global_position = Vector2(440, 250)
		_lou.reset_physics_interpolation()
	_lou.talked.connect(_talk_to_lou)
	_seller.talked.connect(func() -> void: _talk_to_seller())
	_lou_door.entered.connect(func(_p: Player) -> void: _through_lous_door())
	_bakery_door.entered.connect(func(_p: Player) -> void: _into_the_bakery())
	_seller_spot.used.connect(func(_by: Node2D) -> void: _set_down_at_seller())
	_stereo.used.connect(func(_by: Node2D) -> void: _load_stereo())
	_car_zone.entered.connect(func(_p: Player) -> void: _speakers_in_car())
	_trunk.used.connect(func(_by: Node2D) -> void: _try_trunk())
	_car_door.used.connect(func(_by: Node2D) -> void: _get_in_car())
	if not GameState.is_flag_set(&"pro_alex_met"):
		await _meet_alex()
	elif get_cart_place() == "lou_stoop" and not GameState.is_flag_set(&"pro_back_down"):
		await _back_down()
	else:
		await fade_in(0.5)
		unlock()


## Where the hand truck was left, or in Sergio's hands.
func _place_cart() -> void:
	match get_cart_place():
		"":
			cart.global_position = LOU_CART
			cart.cargo = HandTruck.Cargo.FRIDGE
			cart.grabbable = GameState.is_flag_set(&"pro_lou_met")
		"lou_stoop":
			cart.global_position = LOU_CART
			cart.cargo = HandTruck.Cargo.EMPTY
		"seller":
			cart.global_position = SELLER_CART
			cart.cargo = int(GameState.get_flag(CARGO_FLAG, 0)) as HandTruck.Cargo
			cart.grabbable = GameState.is_flag_set(&"pro_stereo_loaded")
		"bakery":
			cart.visible = false
			cart.grabbable = false
	cart.reset_physics_interpolation()


# --- One flight -----------------------------------------------------------------

## Meet Alex outside. He falls in beside Sergio. Bring in "150th Street".
func _meet_alex() -> void:
	hold_alex()
	alex.global_position = player.global_position + Vector2(84, 10)
	alex.reset_physics_interpolation()
	alex.face(Vector2.LEFT)
	await fade_in(0.8)
	await wait(0.4)
	await _walk_alex_to(player.global_position + Vector2(28, 6))
	alex.face(Vector2.LEFT)
	MusicManager.play(&"150th_street", 2.0)
	GameState.set_flag(&"pro_alex_met")
	await say(&"start")
	release_alex()
	unlock()


func _talk_to_lou() -> void:
	if GameState.is_flag_set(&"pro_lou_met"):
		return
	GameState.set_flag(&"pro_lou_met")
	lock()
	await say(&"lou")
	# Alex turns toward Sergio before Lou gets a word out.
	hold_alex()
	alex.face(player.global_position - alex.global_position)
	await say(&"lou_alex")
	await _lou.walk_to(Vector2(430, 252), 60.0)
	_lou.face(Direction8.EAST)
	release_alex()
	cart.grabbable = true
	unlock()


## With the fridge on the cart, Lou's door leads up to the landing.
func _through_lous_door() -> void:
	if cart.is_pushed() and cart.cargo == HandTruck.Cargo.FRIDGE:
		go_to(LOU_LANDING, &"stairs", &"carry", 0.5)


## Back from upstairs: the empty cart rattles down the stoop.
func _back_down() -> void:
	GameState.set_flag(&"pro_back_down")
	cart.global_position = LOU_CART + Vector2(0, -44)
	cart.grabbable = false
	_lou.global_position = Vector2(444, 236)
	_lou.reset_physics_interpolation()
	_lou.face(Direction8.SOUTH)
	release_alex()
	await fade_in(0.4)
	PlaceholderSfx.play(self, &"rattle")
	var down: Tween = create_tween()
	down.tween_property(cart, ^"global_position", LOU_CART, 0.6)
	await down.finished
	await say(&"back_down")
	cart.grabbable = true
	unlock()


## The bakery door: empty-handed or with the empty cart, not with the stereo.
func _into_the_bakery() -> void:
	if cart.is_pushed() and cart.cargo != HandTruck.Cargo.EMPTY:
		return
	go_to(BAKERY, &"entry", &"street", 0.4)


# --- Three fifty-eight --------------------------------------------------------------

func _set_down_at_seller() -> void:
	if not cart.is_pushed() or not GameState.is_flag_set(&"pro_fridge_done") or GameState.is_flag_set(&"pro_cart_at_seller"):
		return
	GameState.set_flag(&"pro_cart_at_seller")
	cart.release(SELLER_CART)
	cart.grabbable = false
	set_cart_place("seller", cart.cargo)
	_stereo.set_interactive(true)
	await _talk_to_seller()


func _talk_to_seller() -> void:
	if not GameState.is_flag_set(&"pro_fridge_done") or GameState.is_flag_set(&"pro_seller_met"):
		return
	GameState.set_flag(&"pro_seller_met")
	_seller.face(Direction8.to_index(player.global_position - _seller.global_position))
	await say(&"start", STREET_DIALOGUE)


## Load the stereo. Ettore has pulled up at the bakery.
func _load_stereo() -> void:
	if not GameState.is_flag_set(&"pro_cart_at_seller") or GameState.is_flag_set(&"pro_stereo_loaded") or is_locked():
		return
	if not GameState.is_flag_set(&"pro_seller_met"):
		await _talk_to_seller()
	GameState.set_flag(&"pro_stereo_loaded")
	_stereo.set_present(false)
	cart.cargo = HandTruck.Cargo.STEREO
	set_cart_place("seller", cart.cargo)
	cart.grabbable = true
	_show_car(true)


## The speakers fill the back seat. The cart won't fit.
func _speakers_in_car() -> void:
	if not cart.is_pushed() or cart.cargo != HandTruck.Cargo.STEREO:
		return
	lock()
	GameState.set_flag(&"pro_speakers_in_car")
	await wait(0.3)
	cart.cargo = HandTruck.Cargo.EMPTY
	_car.set_label("ETTORE'S CAR (SPEAKERS IN THE BACK SEAT)")
	unlock()


func _try_trunk() -> void:
	if not cart.is_pushed() or not GameState.is_flag_set(&"pro_speakers_in_car"):
		return
	GameState.set_flag(&"pro_trunk_tried")
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	await say(&"trunk", STREET_DIALOGUE)


## Get in the car. Fade out the street cue.
func _get_in_car() -> void:
	if is_locked() or get_cart_place() != "bakery":
		return
	lock()
	hold_alex()
	MusicManager.stop(2.5)
	await _walk_alex_to(_car_door.global_position + Vector2(-30, 0))
	alex.visible = false
	player.visible = false
	await wait(1.6)
	await go_to(MALBA_HOUSE, &"kitchen", &"evening", 1.0)


# --- The next morning ------------------------------------------------------------------

## Cut to the car, still parked outside the house. Sergio stays in the
## passenger seat. Then the bakery.
func _bakery_stop() -> void:
	MusicManager.stop(0.5)
	for npc: Npc in [_lou, _seller, _ettore]:
		npc.set_present(false)
	_stereo.set_present(false)
	_clock.set_present(false)
	_seller_spot.set_present(false)
	cart.visible = false
	cart.grabbable = false
	if alex != null:
		hold_alex()
		alex.visible = false
	player.visible = false
	_show_car(true)
	_ettore.set_present(false)
	_move_car(CAR_AT_HOUSE)
	player.global_position = _car_door.global_position + Vector2(0, 4)
	camera.target = _car
	camera.snap_to_target()
	await fade_in(1.0)
	await say(&"car", NEXT_MORNING)
	lock()
	await wait(0.8)
	await go_to(BAKERY, &"entry", &"pickup", 1.0)


# --- Helpers ---------------------------------------------------------------------------------

func _show_car(value: bool) -> void:
	for prop: StoryProp in [_car, _trunk, _car_door]:
		prop.set_present(value)
	_ettore.set_present(value)
	_car_zone.enabled = value


func _move_car(dx: float) -> void:
	for prop: StoryProp in [_car, _trunk, _car_door]:
		prop.global_position.x += dx
		prop.reset_physics_interpolation()


func _walk_alex_to(point: Vector2, speed: float = 80.0) -> void:
	var step: Vector2 = point - alex.global_position
	if step.length() < 0.5:
		return
	alex.face(step, true)
	var tween: Tween = create_tween()
	tween.tween_property(alex, ^"global_position", point, step.length() / speed)
	await tween.finished
	alex.face(step, false)
