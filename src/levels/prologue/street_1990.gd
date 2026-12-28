extends PrologueScene
## Prologue 2 and 3 / One flight, Three fifty-eight. 150th Street, 1990.
## James's Before Eleven street is painted over an invisible blockout that
## keeps the collision, zones and hotspots.
##
## Meet Alex, take a shift in the street hockey game ("CAR!": drag the goal
## to the curb together, "GAME ON!", put it back and the sticks go back), find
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
## The bakery doorway, and where the baker stands to ask for the hand truck:
## on whichever side of the door Sergio isn't, clear of the cart's way in.
const BAKER_DOOR: Vector2 = Vector2(832, 222)
const BAKER_ASKS_WEST: Vector2 = Vector2(780, 240)
const BAKER_ASKS_EAST: Vector2 = Vector2(884, 240)
## Play runs until the first goal or this long, then a car comes.
const SHIFT_SECONDS: float = 14.0
## How fast the two of them drag the goal, px/s.
const DRAG_SPEED: float = 46.0
enum Hockey { OFF, PLAYING, CAR_WAITING, DRAGGING, CAR_PASSING, PUT_BACK, DONE }
const LOU_CART: Vector2 = Vector2(480, 268)
const SELLER_CART: Vector2 = Vector2(1268, 268)
## How far the car moves to sit outside the Morales house.
const CAR_AT_HOUSE: float = -600.0
## Ettore's arrival: the Adler B32 drives in from the west, out of shot, brakes
## to its place by the bakery and only then does he get out.
const CAR_ARRIVES_FROM: float = -700.0
const CAR_DRIVE_SECONDS: float = 2.4
## Where he appears, by the driver's door, and where he ends up waiting.
const ETTORE_GETS_OUT: Vector2 = Vector2(930, 372)
const ETTORE_WAITS: Vector2 = Vector2(976, 344)
## Where the passing car waits, from the curb anchor: in frame, short of the net.
const CAR_STOP_OFFSET_X: float = -200.0
## How far below the framing's lane the 1990 car drives, so that at
## [constant MapScale.VEHICLE] its roof stays clear of the goal at the curb.
const CAR_LANE_DROP: float = 20.0
## Where Sergio and Alex start their shift, from the curb anchor.
const SHIFT_SPOT: Vector2 = Vector2(-70, 44)
## Alex sits the shift out on the sidewalk, watching, clear of the puck.
const ALEX_WATCH_SPOT: Vector2 = Vector2(-70, -30)
## Where they stand to see Lou once the game is over.
const HANDOFF_SPOT: Vector2 = Vector2(-70, 18)
## How far inside the shot the player is kept while the game is on.
const SHOT_MARGIN: float = 24.0
## The Morales front door: pushing up into this is trying to go in. The
## pushed cart rides ahead, so it reaches down past the cart's length.
const HOME_DOOR: Rect2 = Rect2(140, 224, 56, 48)
## How long the camera takes to move between Sergio and the hockey shot.
const CAMERA_GLIDE: float = 0.6
## A seller conversation counts as setting down when the cart is this close.
const SET_DOWN_RANGE: float = 64.0

@onready var _lou: Npc = %Lou
@onready var _seller: Npc = %Seller
@onready var _ettore: Npc = %Ettore
@onready var _baker: Npc = %Baker
@onready var _stereo: StoryProp = %Stereo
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

## True from the moment the baker starts out until his last word.
var _asking: bool = false
## Where the street hockey game is (for tests and the walkthrough).
var hockey: Hockey = Hockey.OFF
var goals: int = 0
var _shift_time: float = 0.0
## While dragging: which way the goal is going (-1 to the curb, +1 back).
var _drag_toward: float = 0.0
## The post Sergio holds: -1 west, +1 east.
var _grip: float = -1.0
var _camera_rig: Node2D
## Anywhere the loaded hand truck counts as "at the car": the sidewalk beside
## it, both ends and the street side, as far out as the car's own collision
## lets the cart get (playtest: pushed against the trunk, it asked to be
## wheeled to the car).
const CAR_LOAD_AREA := Rect2(640, 262, 354, 142)


## The "Load stereo" offer around Ettore's car.
class CarLoadSpot:
	extends Interactable
	var cart: HandTruck

	func get_prompt_anchor() -> Vector2:
		return cart.get_prompt_anchor()


var _load_spot: CarLoadSpot
var _door_marker: StageMarker
var _spot_marker: StageMarker
## True once Sergio has answered at the front door, until he steps away.
var _home_said: bool = false
var _last_position: Vector2


func _begin() -> void:
	if get_stage() == &"bakery_stop":
		await _bakery_stop()
		return
	_show_car(GameState.is_flag_set(&"pro_stereo_loaded"))
	if GameState.is_flag_set(&"pro_speakers_in_car"):
		_car.set_label("ETTORE'S CAR (SPEAKERS IN THE BACK SEAT)")
	_stereo.set_present(not GameState.is_flag_set(&"pro_stereo_loaded"))
	_stereo.set_interactive(GameState.is_flag_set(&"pro_fridge_done"))
	_cart_in_window.set_present(get_cart_place() == "bakery")
	_baker.set_present(false)
	_place_cart()
	if GameState.is_flag_set(&"pro_fridge_done"):
		_lou.global_position = Vector2(440, 250)
		_lou.reset_physics_interpolation()
	_setup_hockey()
	_setup_guidance()
	_lou.talked.connect(_talk_to_lou)
	_seller.talked.connect(func() -> void: _talk_to_seller())
	_lou_door.entered.connect(func(_p: Player) -> void: _through_lous_door())
	for way_in: StoryZone in [_lou_door, _bakery_door]:
		way_in.add_to_group(Player.EXIT_GROUP)
	_bakery_door.entered.connect(func(_p: Player) -> void: _into_the_bakery())
	_seller_spot.used.connect(func(_by: Node2D) -> void: _set_down_at_seller())
	_stereo.used.connect(func(_by: Node2D) -> void: _load_stereo())
	_car_zone.entered.connect(func(_p: Player) -> void: _speakers_in_car())
	_trunk.used.connect(func(_by: Node2D) -> void: _try_trunk())
	_car_door.used.connect(func(_by: Node2D) -> void: _get_in_car())
	if not GameState.is_flag_set(&"pro_alex_met"):
		await _meet_alex()
		return
	# The errand's music carries on (and comes back on Continue).
	MusicManager.play(STREET_CUE, STREET_CUE_FADE)
	if get_cart_place() == "lou_stoop" and not GameState.is_flag_set(&"pro_back_down"):
		await _back_down()
	else:
		await fade_in(0.5)
		unlock()
		if _owes_the_baker_an_answer():
			await _baker_asks_for_the_cart()
		# A shift left half played (the zone may be behind him by now).
		if GameState.is_flag_set(&"pro_hockey_sticks") and hockey == Hockey.OFF:
			_take_a_shift()


## The prompts' verbs, the door arrow and the set-down outline.
func _setup_guidance() -> void:
	_camera_rig = Node2D.new()
	_camera_rig.name = "CameraRig"
	add_child(_camera_rig)
	_door_marker = StageMarker.new()
	_door_marker.name = "DoorMarker"
	_door_marker.position = Vector2(480, 150)
	add_child(_door_marker)
	_spot_marker = StageMarker.new()
	_spot_marker.name = "SpotMarker"
	_spot_marker.kind = StageMarker.Kind.SPOT
	_spot_marker.position = SELLER_CART + Vector2(0, -4)
	add_child(_spot_marker)
	_load_spot = CarLoadSpot.new()
	_load_spot.name = "CarLoadSpot"
	_load_spot.cart = cart
	_load_spot.prompt_verb = "Load stereo"
	_load_spot.position = CAR_LOAD_AREA.get_center()
	var load_shape := CollisionShape2D.new()
	var load_box := RectangleShape2D.new()
	load_box.size = CAR_LOAD_AREA.size
	load_shape.shape = load_box
	_load_spot.add_child(load_shape)
	_load_spot.interacted.connect(func(_by: Node2D) -> void: _speakers_in_car())
	add_child(_load_spot)
	_offer_car_load()
	for post: StoryProp in [_post_west, _post_east]:
		post.interactable.prompt_verb = "Grab post"
	_stereo.interactable.prompt_verb = "Load stereo"
	cart.examined.connect(func(_by: Node2D) -> void: _check_cart())
	cart.grabbed.connect(func(_by: Player) -> void: _took_the_cart())
	_refresh_cart_offer()
	_refresh_seller_spot()
	_last_position = player.global_position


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
	MusicManager.play(STREET_CUE, STREET_CUE_FADE)
	GameState.set_flag(&"pro_alex_met")
	await say(&"start")
	release_alex()
	unlock()


## Lou and the loaded hand truck both lead into the one conversation.
func _talk_to_lou() -> void:
	if is_locked():
		return
	if not GameState.is_flag_set(&"pro_hockey_done"):
		show_hint(&"game_on")
		return
	if GameState.is_flag_set(&"pro_lou_met"):
		if not GameState.is_flag_set(&"pro_fridge_done"):
			show_hint(&"grab_cart")
		elif not GameState.is_flag_set(&"pro_stereo_loaded"):
			show_hint(&"to_seller")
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
	_refresh_cart_offer()
	unlock()


## The hand truck can't be taken yet: Lou first, or the stereo first.
func _check_cart() -> void:
	if not GameState.is_flag_set(&"pro_lou_met"):
		_talk_to_lou()
	elif GameState.is_flag_set(&"pro_cart_at_seller") and not GameState.is_flag_set(&"pro_stereo_loaded"):
		show_hint(&"load_first")


## Offers "Check" on the hand truck while it can't be taken.
func _refresh_cart_offer() -> void:
	var waiting: bool = not GameState.is_flag_set(&"pro_lou_met") or (
			GameState.is_flag_set(&"pro_cart_at_seller") and not GameState.is_flag_set(&"pro_stereo_loaded"))
	cart.examine_verb = "Check" if waiting and cart.visible else ""


## The empty spot is for setting down, until the cart is in it: after that it
## would stand between Sergio and the cart.
func _refresh_seller_spot() -> void:
	_seller_spot.set_interactive(not GameState.is_flag_set(&"pro_cart_at_seller"))


## Says once where the load goes, as he takes the handles.
func _took_the_cart() -> void:
	match cart.cargo:
		HandTruck.Cargo.FRIDGE:
			_door_marker.start(2.5)
			show_hint(&"lou_door")
		HandTruck.Cargo.STEREO:
			show_hint(&"to_car")
		_:
			if GameState.is_flag_set(&"pro_fridge_done") and not GameState.is_flag_set(&"pro_stereo_loaded"):
				show_hint(&"to_seller")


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
	show_hint(&"to_seller", 4.0)


## The bakery door: empty-handed or with the empty cart, not with the stereo.
func _into_the_bakery() -> void:
	if _owes_the_baker_an_answer():
		await _baker_asks_for_the_cart()
		# He asked at his own door: once answered, carry on inside rather than
		# leave Sergio standing in the doorway.
		if not GameState.is_flag_set(&"pro_baker_asked"):
			return
	if cart.is_pushed() and cart.cargo != HandTruck.Cargo.EMPTY:
		show_hint(&"car_first" if cart.cargo == HandTruck.Cargo.STEREO else &"fridge_first")
		return
	go_to(BAKERY, &"entry", &"street", 0.4)


# --- Car! -------------------------------------------------------------------------------

## The game is on the street until the boys have had their shift; after it
## the kids keep playing at the same spot.
func _setup_hockey() -> void:
	for kid: Npc in [_stick_kid, _goalie]:
		kid.scale = Vector2.ONE if kid.frames != null else Vector2(0.85, 0.85)
	var net := HockeyNet.new()
	net.name = "Net"
	net.half_width = FRAMING.post_half_width
	_goal.add_child(net)
	(_goal.get_node(^"Visual") as CanvasItem).visible = false
	_place_goal(FRAMING.goal_play())
	_puck.rink = FRAMING.rink_rect()
	_puck.net = net
	_puck.occluders = [player, _goalie, _stick_kid] as Array[Node2D]
	if alex != null:
		_puck.occluders.append(alex)
	_puck.drop(FRAMING.goal_play() + FRAMING.faceoff_offset)
	_passing_car.visible = false
	_post_west.set_interactive(false)
	_post_east.set_interactive(false)
	_post_west.used.connect(func(_by: Node2D) -> void: _grab_post(-1.0))
	_post_east.used.connect(func(_by: Node2D) -> void: _grab_post(1.0))
	# The car reads as a full-size sedan beside the kids (playtest 01).
	var car_size: Vector2 = _passing_car.art_sprite.texture.get_size() * MapScale.VEHICLE
	_passing_car.art_sprite.position = Vector2(-car_size.x / 2.0, -car_size.y)
	_passing_car.art_sprite.scale = Vector2.ONE * MapScale.VEHICLE
	# A game that got the net back before the sticks were handed off.
	if GameState.is_flag_set(&"pro_goal_back"):
		_complete_hockey()
	_hockey_zone.entered.connect(func(_p: Player) -> void: _take_a_shift())
	_hockey_zone.enabled = not GameState.is_flag_set(&"pro_hockey_done")
	if GameState.is_flag_set(&"pro_hockey_done"):
		hockey = Hockey.DONE


## On the walk to the bakery a kid calls them over. The camera frames the
## kids, the puck and the net, they step into the street, and only then does
## the clock start.
func _take_a_shift() -> void:
	if hockey != Hockey.OFF or not GameState.is_flag_set(&"pro_alex_met") or is_locked() \
			or GameState.is_flag_set(&"pro_hockey_done"):
		return
	_hockey_zone.enabled = false
	lock()
	_stick_kid.face(Direction8.to_index(player.global_position - _stick_kid.global_position))
	await _glide_camera(_hockey_camera)
	# A look at the kids, the puck and the net before anyone talks.
	await wait(0.6)
	await say(&"callout", HOCKEY_DIALOGUE)
	lock()
	hold_alex()
	await walk_player_to(FRAMING.curb_anchor + SHIFT_SPOT, 130.0, Vector2.DOWN)
	# Held there until the net is back: he only steps in to carry it.
	await _walk_alex_to(FRAMING.curb_anchor + ALEX_WATCH_SPOT, 130.0)
	alex.face(Vector2.DOWN)
	GameState.set_flag(&"pro_hockey_sticks")
	hockey = Hockey.PLAYING
	_shift_time = 0.0
	show_hint(&"play", 5.0)
	unlock()


## Moves the camera to [param to] instead of cutting, then follows it.
func _glide_camera(to: Node2D) -> void:
	var from: Vector2 = camera.get_screen_center_position()
	_camera_rig.global_position = from
	camera.target = _camera_rig
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
			_camera_rig.global_position = from.lerp(_in_limits(to.global_position), t), 0.0, 1.0, CAMERA_GLIDE) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	camera.target = to


## Where the camera can actually centre when pointed at [param point].
func _in_limits(point: Vector2) -> Vector2:
	var half: Vector2 = FRAMING.view_size / 2.0
	return Vector2(clampf(point.x, camera.limit_left + half.x, camera.limit_right - half.x),
			clampf(point.y, camera.limit_top + half.y, camera.limit_bottom - half.y))


func _physics_process(delta: float) -> void:
	# The street is open to run on, except through the hockey shift and with
	# the hand truck in hand.
	player.can_run = (hockey == Hockey.OFF or hockey == Hockey.DONE) and not (cart != null and cart.is_pushed())
	match hockey:
		Hockey.PLAYING:
			_play(delta)
		Hockey.DRAGGING:
			_drag(delta)
	if hockey != Hockey.OFF and hockey != Hockey.DONE:
		# A wandering player stays in the shot.
		var shot: Rect2 = FRAMING.view_rect().grow(-SHOT_MARGIN)
		player.global_position.x = clampf(player.global_position.x, shot.position.x, shot.end.x)
	if _spot_marker != null:
		_guide_at_seller()
		_offer_car_load()
		_check_front_door()
	_last_position = player.global_position


## Near the seller with an empty cart: show the spot, and offer "Set down"
## on the seller too once the cart is beside it.
func _guide_at_seller() -> void:
	var bringing: bool = cart.is_pushed() and GameState.is_flag_set(&"pro_fridge_done") \
			and not GameState.is_flag_set(&"pro_cart_at_seller")
	if bringing and player.global_position.x > SELLER_CART.x - 180.0:
		_spot_marker.start()
	else:
		_spot_marker.stop()
	_seller_spot.interactable.prompt_verb = "Set down" if bringing else ""
	var interactable: Interactable = _seller.get_node(^"%Interactable") as Interactable
	interactable.prompt_verb = "Set down" if bringing and _cart_is_at_the_spot() else ""


func _cart_is_at_the_spot() -> bool:
	return cart.global_position.distance_to(SELLER_CART) <= SET_DOWN_RANGE


## Trying to go back in: Sergio says why not and stays where he is. Once per
## visit to the door, however long the stick is held.
func _check_front_door() -> void:
	var feet: Vector2 = player.global_position
	if not HOME_DOOR.has_point(feet):
		_home_said = false
		return
	var pushing_in: bool = player.controls_enabled and player.read_move_input().y < -0.5 \
			and absf(feet.y - _last_position.y) < 0.5
	if not pushing_in or _home_said or not GameState.is_flag_set(&"pro_alex_met"):
		return
	_home_said = true
	if cart.is_pushed() and cart.cargo == HandTruck.Cargo.FRIDGE:
		show_hint(&"fridge_first")
	elif cart.is_pushed() and cart.cargo == HandTruck.Cargo.STEREO:
		show_hint(&"car_first")
	elif not GameState.is_flag_set(&"pro_stereo_loaded"):
		say(&"home", STREET_DIALOGUE)


func _play(delta: float) -> void:
	_shift_time += delta
	if _puck.touch(player.global_position, player.facing):
		PlaceholderSfx.play(self, &"puck", -12.0)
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
	hint.clear()
	_passing_car.global_position = Vector2(FRAMING.curb_anchor.x + FRAMING.car_wait_offset_x - 40.0,
			FRAMING.curb_anchor.y + FRAMING.car_lane_offset_y + CAR_LANE_DROP)
	_passing_car.reset_physics_interpolation()
	_passing_car.visible = true
	PlaceholderSfx.play(self, &"engine", -10.0)
	var arrive: Tween = create_tween()
	arrive.tween_property(_passing_car, ^"global_position:x", FRAMING.curb_anchor.x + CAR_STOP_OFFSET_X, 0.9)
	await say(&"start", HOCKEY_DIALOGUE)
	_puck.visible = false
	await _goalie.walk_to(FRAMING.curb_anchor + FRAMING.stick_kid_offset + Vector2(40, 0), 90.0)
	_drag_toward = -1.0
	_post_west.set_interactive(true)
	_post_east.set_interactive(true)
	show_hint(&"post_first", 0.0)
	unlock()


## Sergio takes a post; Alex walks to the other. Then the two of them drag.
func _grab_post(side: float) -> void:
	if is_locked() or not (hockey == Hockey.CAR_WAITING or hockey == Hockey.PUT_BACK):
		return
	lock()
	hint.clear()
	_grip = side
	_post_west.set_interactive(false)
	_post_east.set_interactive(false)
	hold_alex()
	var mine: Vector2 = _post_spot(side)
	await walk_player_to(mine, 90.0, Vector2.UP if _drag_toward < 0.0 else Vector2.DOWN)
	await _walk_alex_to(_post_spot(-side), 90.0)
	alex.face(Vector2.UP if _drag_toward < 0.0 else Vector2.DOWN)
	hockey = Hockey.DRAGGING
	show_hint(&"drag_up" if _drag_toward < 0.0 else &"drag_down", 0.0)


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
		hint.clear()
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
	show_hint(&"post_first", 0.0)
	unlock()


## The net is back: the game finishes itself. The kids take the sticks back,
## and Lou, with the hand truck under his refrigerator, is right there.
func _goal_back() -> void:
	_drag_toward = 0.0
	lock()
	_puck.drop(FRAMING.goal_play() + FRAMING.faceoff_offset)
	_puck.visible = true
	_complete_hockey()
	_goalie.walk_to(FRAMING.curb_anchor + FRAMING.goalie_offset, 90.0)
	# The handoff: the stick kid comes over, takes them, goes back.
	var post_spot: Vector2 = _stick_kid.global_position
	await _stick_kid.walk_to(player.global_position + Vector2(-34, 0), 110.0)
	_stick_kid.face(Direction8.EAST)
	player.facing = Vector2.LEFT
	PlaceholderSfx.play(self, &"click", -6.0)
	await wait(0.35)
	await _stick_kid.walk_to(post_spot, 110.0)
	_stick_kid.face(Direction8.SOUTH)
	# Up to the curb, clear of the dialogue box.
	lock()
	hold_alex()
	await walk_player_to(FRAMING.curb_anchor + HANDOFF_SPOT, 130.0)
	await _walk_alex_to(FRAMING.curb_anchor + HANDOFF_SPOT + Vector2(32, 8), 130.0)
	# Both of them turn to Lou and the very visible refrigerator.
	player.facing = Direction8.snap(_lou.global_position - player.global_position)
	alex.face(cart.global_position - alex.global_position)
	await say(&"handoff", HOCKEY_DIALOGUE)
	lock()
	release_alex()
	await _glide_camera(player)
	unlock()


## The completion itself, once: flags, the memory and the game's state.
func _complete_hockey() -> void:
	GameState.set_flag(&"pro_goal_back")
	hockey = Hockey.DONE
	if GameState.is_flag_set(&"pro_hockey_done"):
		return
	GameState.set_flag(&"pro_hockey_done")
	PrologueMemory.record(PrologueMemory.STREET_HOCKEY)


func _place_goal(at: Vector2) -> void:
	_goal.global_position = at
	_goal.reset_physics_interpolation()
	_post_west.global_position = at + Vector2(-FRAMING.post_half_width, -4)
	_post_east.global_position = at + Vector2(FRAMING.post_half_width, -4)


# --- Three fifty-eight --------------------------------------------------------------

func _set_down_at_seller() -> void:
	if GameState.is_flag_set(&"pro_cart_at_seller") or is_locked():
		return
	if not GameState.is_flag_set(&"pro_fridge_done"):
		show_hint(&"fridge_first")
		return
	if not cart.is_pushed():
		show_hint(&"bring_cart")
		return
	GameState.set_flag(&"pro_cart_at_seller")
	cart.release(SELLER_CART)
	cart.grabbable = false
	set_cart_place("seller", cart.cargo)
	_spot_marker.stop()
	_refresh_seller_spot()
	_refresh_cart_offer()
	await _talk_to_seller()


func _talk_to_seller() -> void:
	if not GameState.is_flag_set(&"pro_fridge_done"):
		show_hint(&"fridge_first")
		return
	var bringing: bool = cart.is_pushed() and not GameState.is_flag_set(&"pro_cart_at_seller")
	# Talking to him with the cart in place sets it down.
	if bringing and _cart_is_at_the_spot() and not is_locked():
		await _set_down_at_seller()
		return
	if GameState.is_flag_set(&"pro_seller_met"):
		if not GameState.is_flag_set(&"pro_cart_at_seller"):
			show_hint(&"set_down")
		elif not GameState.is_flag_set(&"pro_stereo_loaded"):
			show_hint(&"load_first")
		else:
			show_hint(&"to_car")
		return
	GameState.set_flag(&"pro_seller_met")
	_seller.face(Direction8.to_index(player.global_position - _seller.global_position))
	await say(&"start", STREET_DIALOGUE)
	if not GameState.is_flag_set(&"pro_cart_at_seller"):
		show_hint(&"set_down", 4.0)


## Load the stereo. Ettore has pulled up at the bakery.
func _load_stereo() -> void:
	if GameState.is_flag_set(&"pro_stereo_loaded") or is_locked():
		return
	if not GameState.is_flag_set(&"pro_cart_at_seller"):
		show_hint(&"set_down")
		return
	if not GameState.is_flag_set(&"pro_seller_met"):
		await _talk_to_seller()
	GameState.set_flag(&"pro_stereo_loaded")
	_stereo.set_present(false)
	cart.cargo = HandTruck.Cargo.STEREO
	set_cart_place("seller", cart.cargo)
	cart.grabbable = true
	_refresh_cart_offer()
	await _ettore_pulls_up()


## Played once, when the stereo goes on the cart. A press skips to the end;
## either way the car, Ettore and the flags finish the same.
func _ettore_pulls_up() -> void:
	lock()
	var props: Array[StoryProp] = [_car, _trunk, _car_door]
	var homes: Array[Vector2] = []
	for prop: StoryProp in props:
		homes.append(prop.global_position)
	# A fixed shot of where he'll stop, so the car drives into it.
	var shot := Node2D.new()
	shot.name = "CarShot"
	shot.position = homes[0]
	add_child(shot)
	await _glide_camera(shot)
	# Only the car is seen on the way in; its collision waits until it stops.
	_car.set_present(true)
	(_car.get_node(^"Collision") as CollisionShape2D).set_deferred(&"disabled", true)
	_car.global_position = homes[0] + Vector2(CAR_ARRIVES_FROM, 0.0)
	_car.reset_physics_interpolation()
	PlaceholderSfx.play(self, &"engine", -10.0)
	var drive: Tween = create_tween()
	drive.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	drive.tween_property(_car, ^"global_position", homes[0], CAR_DRIVE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var guard := PressGuard.new()
	guard.arm(&"interact")
	guard.arm(&"cancel")
	var skipped: bool = false
	while drive.is_running() and not skipped:
		await get_tree().physics_frame
		skipped = guard.take(&"interact") or guard.take(&"cancel")
	drive.kill()
	for i: int in props.size():
		props[i].global_position = homes[i]
		props[i].reset_physics_interpolation()
	if not skipped:
		PlaceholderSfx.play(self, &"bump", -14.0)
		await wait(0.4)
	_show_car(true)
	if not skipped:
		PlaceholderSfx.play(self, &"click", -10.0)
		_ettore.global_position = ETTORE_GETS_OUT
		_ettore.reset_physics_interpolation()
		await _ettore.walk_to(ETTORE_WAITS, 50.0)
	_ettore.global_position = ETTORE_WAITS
	_ettore.reset_physics_interpolation()
	_ettore.face(Direction8.WEST)
	await _glide_camera(player)
	shot.queue_free()
	unlock()


## The one test behind both the "Load stereo" prompt and the delivery: the
## stereo is on the hand truck, in his hands, and either of them is at the car.
func can_load_car() -> bool:
	if not _car_zone.enabled or not cart.is_pushed() or cart.cargo != HandTruck.Cargo.STEREO:
		return false
	return CAR_LOAD_AREA.has_point(player.global_position) or CAR_LOAD_AREA.has_point(cart.global_position)


## While the load is on offer it stands in for the trunk and the door, which
## would otherwise only say to wheel the stereo over.
func _offer_car_load() -> void:
	var offered: bool = can_load_car()
	if offered == _load_spot.enabled and _load_spot.collision_layer == (Interactable.LAYER_BIT if offered else 0):
		return
	_load_spot.enabled = offered
	_load_spot.collision_layer = Interactable.LAYER_BIT if offered else 0
	if _car_zone.enabled:
		_trunk.set_interactive(not offered)
		_car_door.set_interactive(not offered)


## The speakers fill the back seat. The cart won't fit.
func _speakers_in_car() -> void:
	if is_locked() or not can_load_car():
		return
	lock()
	GameState.set_flag(&"pro_speakers_in_car")
	await wait(0.3)
	cart.cargo = HandTruck.Cargo.EMPTY
	GameState.set_flag(CARGO_FLAG, HandTruck.Cargo.EMPTY)
	_car.set_label("ETTORE'S CAR (SPEAKERS IN THE BACK SEAT)")
	await _baker_asks_for_the_cart()


## The speakers are loaded and the cart is free, and he hasn't asked yet.
func _owes_the_baker_an_answer() -> bool:
	return GameState.is_flag_set(&"pro_speakers_in_car") and not GameState.is_flag_set(&"pro_baker_asked") \
			and get_cart_place() != "bakery" and cart.is_pushed()


## Once: Ettore's line about walking (unless the trunk already got it), then
## the baker steps outside, asks, and leads the way back in.
func _baker_asks_for_the_cart() -> void:
	if _asking or GameState.is_flag_set(&"pro_baker_asked"):
		return
	_asking = true
	lock()
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	if not GameState.is_flag_set(&"pro_trunk_tried"):
		await say(&"trunk", STREET_DIALOGUE)
	lock()
	var spot: Vector2 = BAKER_ASKS_EAST if player.global_position.x < BAKER_DOOR.x else BAKER_ASKS_WEST
	_baker.global_position = BAKER_DOOR
	_baker.reset_physics_interpolation()
	_baker.set_present(true)
	PlaceholderSfx.play(self, &"click", -8.0)
	await _baker.walk_to(spot, 70.0)
	_baker.face(Direction8.to_index(player.global_position - spot))
	if alex != null:
		alex.face(spot - alex.global_position)
	await say(&"borrow", STREET_DIALOGUE)
	GameState.set_flag(&"pro_baker_asked")
	_asking = false
	unlock()
	show_hint(&"to_bakery", 4.0)
	_baker_goes_back_in()


func _baker_goes_back_in() -> void:
	await _baker.walk_to(BAKER_DOOR, 60.0)
	_baker.set_present(false)


func _try_trunk() -> void:
	if not GameState.is_flag_set(&"pro_speakers_in_car"):
		show_hint(&"wheel_over")
		return
	if not cart.is_pushed() or is_locked():
		return
	GameState.set_flag(&"pro_trunk_tried")
	_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
	await say(&"trunk", STREET_DIALOGUE)


## Get in the car. Fade out the street cue.
func _get_in_car() -> void:
	if is_locked():
		return
	if _owes_the_baker_an_answer():
		await _baker_asks_for_the_cart()
		return
	if get_cart_place() != "bakery":
		show_hint(&"cart_inside" if GameState.is_flag_set(&"pro_speakers_in_car") else &"wheel_over")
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
	for npc: Npc in [_lou, _seller, _ettore, _baker, _stick_kid, _goalie]:
		npc.set_present(false)
	_hockey_zone.enabled = false
	for prop: StoryProp in [_goal, _post_west, _post_east, _passing_car]:
		prop.set_present(false)
	_puck.visible = false
	_stereo.set_present(false)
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
