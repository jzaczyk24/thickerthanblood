extends PrologueScene
## Prologue 2 and 3 / One flight, Three fifty-eight. 150th Street, 1990.
## James's Before Eleven street is painted over an invisible blockout that
## keeps the collision, zones and hotspots.
##
## Meet Alex, take a shift in the street hockey game ("CAR!": drag the goal
## to the curb together, "GAME ON!", put it back, hand the sticks off), find
## Lou with the hand truck under his refrigerator, push it
## through his door (the climb is in lou_landing), take the empty cart to
## the stereo seller, walk the stereo to Ettore's car at the bakery, leave
## the cart inside (bakery), get in the car.
##
## The next morning ([code]bakery_stop[/code]): the car, still parked outside
## the Moraleses'. Then the bakery, where Ettore picks up the hand truck.

const NEXT_MORNING: String = "res://data/dialogue/prologue_6_the_ride.txt"
const STREET_DIALOGUE: String = "res://data/dialogue/prologue_3_three_fifty_eight.txt"
const HOCKEY_DIALOGUE: String = "res://data/dialogue/prologue_2_street_hockey.txt"
## The shared reference for this shot and its 2002 callback.
const FRAMING: StreetHockeyFraming = preload("res://data/prologue/street_hockey_framing.tres")
## Play runs until the first goal or this long, then a car comes.
const SHIFT_SECONDS: float = 14.0
## How fast the two of them drag the goal, px/s.
const DRAG_SPEED: float = 46.0
enum Hockey { OFF, PLAYING, CAR_WAITING, DRAGGING, CAR_PASSING, PUT_BACK, DONE }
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
@onready var _goal: StoryProp = %Goal
@onready var _post_west: StoryProp = %PostWest
@onready var _post_east: StoryProp = %PostEast
@onready var _passing_car: StoryProp = %PassingCar
@onready var _stick_kid: Npc = %StickKid
@onready var _goalie: Npc = %Goalie
@onready var _puck: HockeyPuck = %Puck
@onready var _hockey_camera: Node2D = %HockeyCamera
@onready var _hockey_zone: StoryZone = %HockeyZone

## Where the street hockey game is (for tests and the walkthrough).
var hockey: Hockey = Hockey.OFF
var goals: int = 0
var _shift_time: float = 0.0
## While dragging: which way the goal is going (-1 to the curb, +1 back).
var _drag_toward: float = 0.0
## The post Sergio holds: -1 west, +1 east.
var _grip: float = -1.0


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
	_setup_hockey()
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
	if GameState.is_flag_set(&"pro_lou_met") or not GameState.is_flag_set(&"pro_hockey_done"):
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


# --- Car! -------------------------------------------------------------------------------

## The game is on the street until the boys have had their shift; after it
## the kids keep playing at the same spot.
func _setup_hockey() -> void:
	for kid: Npc in [_stick_kid, _goalie]:
		kid.scale = Vector2(0.85, 0.85)
	_place_goal(FRAMING.goal_play())
	_puck.rink = FRAMING.rink_rect()
	_puck.drop(FRAMING.goal_play() + FRAMING.faceoff_offset)
	_passing_car.visible = false
	_post_west.set_interactive(false)
	_post_east.set_interactive(false)
	_post_west.used.connect(func(_by: Node2D) -> void: _grab_post(-1.0))
	_post_east.used.connect(func(_by: Node2D) -> void: _grab_post(1.0))
	_stick_kid.talked.connect(_hand_sticks_off)
	_hockey_zone.entered.connect(func(_p: Player) -> void: _take_a_shift())
	_hockey_zone.enabled = not GameState.is_flag_set(&"pro_hockey_done")
	if GameState.is_flag_set(&"pro_hockey_done"):
		hockey = Hockey.DONE


## On the walk to the bakery, the boys take a shift. The camera holds the
## reference shot with the bakery in view.
func _take_a_shift() -> void:
	if hockey != Hockey.OFF or not GameState.is_flag_set(&"pro_alex_met") or is_locked():
		return
	_hockey_zone.enabled = false
	lock()
	camera.target = _hockey_camera
	_stick_kid.face(Direction8.to_index(player.global_position - _stick_kid.global_position))
	await wait(0.4)
	GameState.set_flag(&"pro_hockey_sticks")
	hockey = Hockey.PLAYING
	_shift_time = 0.0
	unlock()


func _physics_process(delta: float) -> void:
	match hockey:
		Hockey.PLAYING:
			_play(delta)
		Hockey.DRAGGING:
			_drag(delta)


func _play(delta: float) -> void:
	_shift_time += delta
	if _puck.touch(player.global_position, player.facing):
		PlaceholderSfx.play(self, &"puck", -12.0)
	if alex != null and _puck.touch(alex.global_position, _puck.global_position - alex.global_position):
		PlaceholderSfx.play(self, &"puck", -14.0)
	if _puck.is_in(_goal_mouth()):
		goals += 1
		PlaceholderSfx.play(self, &"click", -8.0)
		_puck.drop(FRAMING.goal_play() + FRAMING.faceoff_offset)
	if (goals > 0 or _shift_time >= SHIFT_SECONDS) and not is_locked():
		_car_coming()


func _goal_mouth() -> Rect2:
	var at: Vector2 = _goal.global_position
	return Rect2(at.x - FRAMING.post_half_width + 3.0, at.y - 12.0, FRAMING.post_half_width * 2.0 - 6.0, 10.0)


## A kid yells "CAR!" Take one post. Alex takes the other.
func _car_coming() -> void:
	hockey = Hockey.CAR_WAITING
	lock()
	_puck.velocity = Vector2.ZERO
	_passing_car.global_position = Vector2(FRAMING.curb_anchor.x + FRAMING.car_wait_offset_x,
			FRAMING.curb_anchor.y + FRAMING.car_lane_offset_y)
	_passing_car.reset_physics_interpolation()
	_passing_car.visible = true
	await say(&"start", HOCKEY_DIALOGUE)
	_puck.visible = false
	await _goalie.walk_to(FRAMING.curb_anchor + FRAMING.stick_kid_offset + Vector2(40, 0), 90.0)
	_drag_toward = -1.0
	_post_west.set_interactive(true)
	_post_east.set_interactive(true)
	unlock()


## Sergio takes a post; Alex walks to the other. Then the two of them drag.
func _grab_post(side: float) -> void:
	if is_locked() or not (hockey == Hockey.CAR_WAITING or hockey == Hockey.PUT_BACK):
		return
	lock()
	_grip = side
	_post_west.set_interactive(false)
	_post_east.set_interactive(false)
	hold_alex()
	var mine: Vector2 = _post_spot(side)
	await walk_player_to(mine, 90.0, Vector2.UP if _drag_toward < 0.0 else Vector2.DOWN)
	await _walk_alex_to(_post_spot(-side), 90.0)
	alex.face(Vector2.UP if _drag_toward < 0.0 else Vector2.DOWN)
	hockey = Hockey.DRAGGING


## Where a skater stands to hold the post on [param side] (-1 west, +1 east).
func _post_spot(side: float) -> Vector2:
	var toward: float = -1.0 if _drag_toward < 0.0 else 1.0
	return _goal.global_position + Vector2(side * FRAMING.post_half_width, -toward * 2.0 + 6.0)


## Up drags to the curb, down drags back; the goal, both posts, Sergio and
## Alex move as one. Nobody moves unless both are holding on.
func _drag(delta: float) -> void:
	var input: float = Input.get_axis(&"move_up", &"move_down")
	var start: Vector2 = FRAMING.goal_curb() if _drag_toward > 0.0 else FRAMING.goal_play()
	var end: Vector2 = FRAMING.goal_play() if _drag_toward > 0.0 else FRAMING.goal_curb()
	var lo: float = minf(start.y, end.y)
	var hi: float = maxf(start.y, end.y)
	var step: float = input * DRAG_SPEED * delta
	var y: float = clampf(_goal.global_position.y + step, lo, hi)
	var moved: float = y - _goal.global_position.y
	var moving: bool = absf(moved) > 0.01
	_place_goal(Vector2(_goal.global_position.x, y))
	player.global_position.y += moved
	alex.global_position.y += moved
	player.scripted_moving = moving
	alex.face(Vector2.UP if moved < 0.0 else Vector2.DOWN, moving)
	if moving:
		player.facing = Vector2.UP if moved < 0.0 else Vector2.DOWN
	if is_equal_approx(y, end.y):
		player.scripted_moving = false
		alex.face(Vector2.DOWN, false)
		if _drag_toward < 0.0:
			_goal_at_curb()
		else:
			_goal_back()


## The goal is at the curb. The car crawls past. "GAME ON!"
func _goal_at_curb() -> void:
	hockey = Hockey.CAR_PASSING
	PlaceholderSfx.play(self, &"engine", -12.0)
	var crawl: Tween = create_tween()
	crawl.tween_property(_passing_car, ^"global_position:x", FRAMING.curb_anchor.x + FRAMING.car_leave_offset_x, 3.2)
	await crawl.finished
	_passing_car.visible = false
	await say(&"game_on", HOCKEY_DIALOGUE)
	lock()
	# Put the net back.
	_drag_toward = 1.0
	hockey = Hockey.PUT_BACK
	_post_west.set_interactive(true)
	_post_east.set_interactive(true)
	release_alex()
	unlock()


## The net is back. Hand the sticks off.
func _goal_back() -> void:
	hockey = Hockey.PUT_BACK
	_drag_toward = 0.0
	release_alex()
	_puck.drop(FRAMING.goal_play() + FRAMING.faceoff_offset)
	_puck.visible = true
	_goalie.walk_to(FRAMING.curb_anchor + FRAMING.goalie_offset, 90.0)
	GameState.set_flag(&"pro_goal_back")
	unlock()


func _hand_sticks_off() -> void:
	if not GameState.is_flag_set(&"pro_goal_back") or GameState.is_flag_set(&"pro_hockey_done"):
		return
	GameState.set_flag(&"pro_hockey_done")
	PrologueMemory.record(PrologueMemory.STREET_HOCKEY)
	hockey = Hockey.DONE
	camera.target = player


func _place_goal(at: Vector2) -> void:
	_goal.global_position = at
	_goal.reset_physics_interpolation()
	_post_west.global_position = at + Vector2(-FRAMING.post_half_width, -4)
	_post_east.global_position = at + Vector2(FRAMING.post_half_width, -4)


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
	for npc: Npc in [_lou, _seller, _ettore, _stick_kid, _goalie]:
		npc.set_present(false)
	_hockey_zone.enabled = false
	for prop: StoryProp in [_goal, _post_west, _post_east, _passing_car]:
		prop.set_present(false)
	_puck.visible = false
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
