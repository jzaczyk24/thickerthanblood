extends PrologueScene
## Prologue 1 / The garage. Saturday afternoon in the Morales kitchen.
##
## Dad is fighting a long board in through the garage door; Mom is at the
## table with a new pair of shoes. The Playtest 06 kitchen (docs/pt06),
## at people size; the garage is the open door on the left. The way out is the bottom of the room. Help Dad, ask for the hand truck, find the garage
## empty, hear from Mom where it went, then head out the front door to meet
## Alex. Shoes and a second word with Dad are optional. A light kitchen cue plays.
##
## After the hand truck is asked for, Dad waits by the stove for the coffee
## with his palms up (docs/STORY_BIBLE.md, "His Father's Hands"): two quick
## taps with the left, one with the right. The first time he moves the last
## target and Sergio sails past; Mom needs the silverware drawer; the next
## try lands, he grins, the coffee's ready. Optional, wordless. On the
## counter, a Gloria Pizza plate; a JHS 914 gym shirt over a chair.

## Where Dad waits for the coffee, and where Sergio squares up to him.
const COFFEE_SPOT: Vector2 = Vector2(436, 190)
const SQUARE_UP: Vector2 = Vector2(384, 190)
## The silverware drawer, right between them: where Mom stands to reach it.
const DRAWER: Vector2 = Vector2(379, 186)
const MOM_CONTACT: String = "res://assets/sprites/pt06/mom_contact.frames.tres"
const MOM_REACHING: int = 1
const LESSON: Array[StringName] = [PalmDrill.LEFT, PalmDrill.LEFT, PalmDrill.RIGHT]
## Where Dad stands to measure the board once it is on the chairs: each end,
## and the way round behind the chairs from one to the other.
const LEFT_END: Vector2 = Vector2(105, 319)
const RIGHT_END: Vector2 = Vector2(329, 319)
const BEHIND_LEFT: Vector2 = Vector2(105, 259)
const BEHIND_RIGHT: Vector2 = Vector2(327, 259)
## Where the board's base ends up, between the two chairs (above them in the
## draw order), and where its art rides: in two pairs of hands while it's
## carried, then down on the seats.
const BOARD_ON_CHAIRS: Vector2 = Vector2(217, 318)
const BOARD_ON_FLOOR_Y: float = -10.0
const BOARD_HELD_Y: float = -42.0
const BOARD_RESTING_Y: float = -35.0
const DAD_SPEED: float = 70.0
## From the middle of the board to whoever has each end of it.
const RIGHT_HOLD: Vector2 = Vector2(107, 2)

@onready var _dad: Npc = %Dad
@onready var _mom: Npc = %Mom
@onready var _board: StoryProp = %Board
@onready var _shoes: StoryProp = %Shoes
@onready var _yard_zone: StoryZone = %YardZone
@onready var _garage_zone: StoryZone = %GarageZone
@onready var _mom_zone: StoryZone = %MomZone
@onready var _front_door_zone: StoryZone = %FrontDoorZone
@onready var _front_door: ExitCue = %FrontDoor
@onready var _drawer_open: StoryProp = %DrawerOpen
@onready var _coffee: StoryProp = %Coffee

## Tries at the lesson so far (the first always goes sailing past).
var lesson_tries: int = 0
var drill: PalmDrill


func _begin() -> void:
	MusicManager.play(MusicManager.config.morning_cue, STREET_CUE_FADE)
	PrologueMemory.record(PrologueMemory.GLORIA_PLATE)
	PrologueMemory.record(PrologueMemory.GYM_SHIRT, "morales_kitchen")
	if GameState.is_flag_set(&"pro_lesson_done"):
		_coffee.set_label("COFFEE (READY)")
	if GameState.is_flag_set(&"pro_board_carried"):
		# Back in the kitchen after the board: it's on the chairs.
		_board.global_position = BOARD_ON_CHAIRS
		_board.set_interactive(false)
		var measured: bool = GameState.is_flag_set(&"pro_garage_checked")
		_dad.global_position = RIGHT_END if measured else LEFT_END
		_dad.reset_physics_interpolation()
		_dad.face(Direction8.WEST if measured else Direction8.EAST)
	else:
		# Just in from the garage, waiting on a second pair of hands.
		_board.art_sprite.position.y = BOARD_ON_FLOOR_Y
	_mom_zone.enabled = false
	_front_door_zone.enabled = false
	_dad.talked.connect(_on_dad_talked)
	_mom.talked.connect(_on_mom_talked)
	_board.used.connect(func(_by: Node2D) -> void: _carry_board())
	_shoes.used.connect(func(_by: Node2D) -> void: _look_at_shoes())
	_yard_zone.entered.connect(func(_p: Player) -> void: _ask_for_help())
	_garage_zone.entered.connect(func(_p: Player) -> void: _check_garage())
	_mom_zone.entered.connect(func(_p: Player) -> void: _mom_explains())
	_front_door_zone.add_to_group(Player.EXIT_GROUP)
	_front_door_zone.entered.connect(func(_p: Player) -> void: _go_outside())
	_front_door.used.connect(func(_by: Node2D) -> void: _go_outside())
	# Coming back to the room (Continue) finds it as far along as it was.
	if GameState.is_flag_set(&"pro_mom_hint"):
		_open_front_door()
	elif GameState.is_flag_set(&"pro_garage_checked"):
		_mom_zone.enabled = true
	await fade_in(1.0)
	unlock()


## The way out is live, and says so.
func _open_front_door() -> void:
	_front_door.set_present(true)
	_front_door_zone.enabled = true


func _go_outside() -> void:
	go_to(STREET, &"morales_front", &"street")


## Before the board is moved: "Get that end." Afterwards, the palms (until
## the lesson lands), then the shelves.
func _on_dad_talked() -> void:
	if is_locked():
		return
	if not GameState.is_flag_set(&"pro_board_carried"):
		_ask_for_help()
	elif GameState.is_flag_set(&"pro_hand_truck_asked"):
		if not GameState.is_flag_set(&"pro_lesson_done"):
			await boxing_lesson()
		else:
			await say(&"dad_again")


## Walking up to Dad and the board: "Get that end, would you?"
func _ask_for_help() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_board_carried") or GameState.is_flag_set(&"pro_dad_asked"):
		return
	GameState.set_flag(&"pro_dad_asked")
	await say(&"start")


## His father is waiting for the coffee. He holds his palms up. Sergio knows
## the drill.
func boxing_lesson() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_lesson_done"):
		return
	lock()
	await _dad_goes_to(COFFEE_SPOT)
	_dad.face(Direction8.WEST)
	await walk_player_to(SQUARE_UP, 90.0, Vector2.RIGHT)
	pose(_dad, &"reach_high", true)
	drill = PalmDrill.make(self, COFFEE_SPOT + Vector2(-20, -90), LESSON)
	var landed: bool = false
	while not landed:
		lesson_tries += 1
		drill.reset()
		await drill.expect(0)
		await _jab(1.0)
		await drill.expect(1)
		await _jab(1.0)
		await drill.expect(2)
		if lesson_tries == 1:
			# He moves the last target just far enough that the kid goes
			# sailing past him.
			await _sail_past()
			# Sergio wants another shot. His mother wants the two of them out
			# of the way of the silverware drawer.
			await _mom_needs_the_drawer()
		else:
			await _jab(1.4)
			landed = true
	drill.queue_free()
	drill = null
	unpose(_dad)
	# His father grins when the right lands. The coffee's ready.
	_dad.face(Direction8.to_index(player.global_position - _dad.global_position))
	await wait(0.5)
	PlaceholderSfx.play(self, &"click", -8.0)
	_coffee.set_label("COFFEE (READY)")
	GameState.set_flag(&"pro_lesson_done")
	PrologueMemory.record(PrologueMemory.LESSON, lesson_tries)
	await wait(0.6)
	if GameState.is_flag_set(&"pro_garage_checked"):
		await _dad_goes_to(RIGHT_END)
		_dad.face(Direction8.WEST)
	unlock()


## Dad walks to [param point], round behind the chairs if the board is in the
## way, never through it. Nobody can talk to him on the way.
func _dad_goes_to(point: Vector2) -> void:
	_dad.set_talkable(false)
	if _dad.global_position.x < BOARD_ON_CHAIRS.x and point.x > BOARD_ON_CHAIRS.x:
		await _dad.walk_to(BEHIND_LEFT, DAD_SPEED)
		if point.y > BEHIND_RIGHT.y:
			await _dad.walk_to(BEHIND_RIGHT, DAD_SPEED)
	await _dad.walk_to(point, DAD_SPEED)
	_dad.set_talkable(true)


## A quick tap on the palm.
func _jab(strength: float) -> void:
	var start: Vector2 = player.global_position
	var tween: Tween = create_tween()
	tween.tween_property(player, ^"global_position:x", start.x + 8.0 * strength, 0.06)
	tween.tween_property(player, ^"global_position:x", start.x, 0.1)
	PlaceholderSfx.play(self, &"tap", -6.0 + 3.0 * (strength - 1.0))
	await tween.finished


## The right palm slides away; Sergio goes past it and has to come back.
func _sail_past() -> void:
	var start: Vector2 = player.global_position
	var palm: Tween = create_tween()
	palm.tween_property(_dad, ^"global_position:y", _dad.global_position.y + 10.0, 0.08)
	var tween: Tween = create_tween()
	tween.tween_property(player, ^"global_position:x", start.x + 30.0, 0.18).set_ease(Tween.EASE_OUT)
	await tween.finished
	await wait(0.35)
	var back: Tween = create_tween().set_parallel()
	back.tween_property(_dad, ^"global_position:y", COFFEE_SPOT.y, 0.25)
	await walk_player_to(start, 70.0, Vector2.RIGHT)


func _mom_needs_the_drawer() -> void:
	unpose(_dad)
	var mom_was: Vector2 = _mom.global_position
	await _mom.walk_to(DRAWER + Vector2(8, 34), 90.0)
	var apart: Tween = create_tween().set_parallel()
	apart.tween_property(player, ^"global_position:x", SQUARE_UP.x - 54.0, 0.5)
	apart.tween_property(_dad, ^"global_position:x", COFFEE_SPOT.x + 26.0, 0.4)
	await apart.finished
	await _mom.walk_to(DRAWER, 60.0)
	hold_cell(_mom, MOM_CONTACT, &"pose_dishes", MOM_REACHING)
	_drawer_open.visible = true
	PlaceholderSfx.play(self, &"click", -10.0)
	await wait(0.8)
	_drawer_open.visible = false
	release_cell(_mom)
	await _mom.walk_to(DRAWER + Vector2(8, 34), 80.0)
	await _mom.walk_to(mom_was, 90.0)
	_mom.face(Direction8.EAST)
	var together: Tween = create_tween().set_parallel()
	together.tween_property(player, ^"global_position:x", SQUARE_UP.x, 0.5)
	together.tween_property(_dad, ^"global_position:x", COFFEE_SPOT.x, 0.4)
	await together.finished
	player.facing = Vector2.RIGHT
	_dad.face(Direction8.WEST)
	pose(_dad, &"reach_high", true)


## Take the other end. Back up three steps together; Dad sets it on the
## two chairs. Then ask for the hand truck.
func _carry_board() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_board_carried"):
		return
	lock()
	if not GameState.is_flag_set(&"pro_dad_asked"):
		GameState.set_flag(&"pro_dad_asked")
		await say(&"start")
		lock()
	_board.set_interactive(false)
	await walk_player_to(_board.global_position + RIGHT_HOLD, 90.0, Vector2.LEFT)
	_dad.face(Direction8.EAST)
	# Each takes an end.
	pose(player, &"carry", true, true)
	var lift: Tween = create_tween()
	lift.tween_property(_board.art_sprite, ^"position:y", BOARD_HELD_Y, 0.3)
	pose(_dad, &"carry", false, true)
	# Three steps back, together.
	for step: int in 3:
		var tween: Tween = create_tween().set_parallel()
		tween.tween_property(player, ^"global_position:x", player.global_position.x + 12.0, 0.28)
		tween.tween_property(_board, ^"global_position:x", _board.global_position.x + 12.0, 0.28)
		tween.tween_property(_dad, ^"global_position:x", _dad.global_position.x + 12.0, 0.28)
		player.facing = Vector2.LEFT
		player.scripted_moving = true
		_dad.show_walking(Direction8.EAST, true)
		await tween.finished
		player.scripted_moving = false
		_dad.show_walking(Direction8.EAST, false)
		await wait(0.12)
	# Down onto the two chairs, each of them still holding an end.
	var bring: Vector2 = BOARD_ON_CHAIRS - _board.global_position
	var drop: Tween = create_tween().set_parallel()
	player.scripted_moving = true
	_dad.show_walking(Direction8.EAST, true)
	for who: Node2D in [_board, player, _dad]:
		drop.tween_property(who, ^"global_position", who.global_position + bring, 1.3)
	await drop.finished
	player.scripted_moving = false
	_dad.show_walking(Direction8.EAST, false)
	var down: Tween = create_tween()
	down.tween_property(_board.art_sprite, ^"position:y", BOARD_RESTING_Y, 0.25)
	await down.finished
	unpose(player)
	unpose(_dad)
	await _dad.walk_to(LEFT_END, 60.0)
	_dad.face(Direction8.EAST)
	GameState.set_flag(&"pro_board_carried")
	await say(&"hand_truck")
	GameState.set_flag(&"pro_hand_truck_asked")
	unlock()


## Two clean wheel tracks in the sawdust run straight out the door. On the
## way back, Dad is measuring the same board from the other end.
func _check_garage() -> void:
	if not GameState.is_flag_set(&"pro_hand_truck_asked") or GameState.is_flag_set(&"pro_garage_checked"):
		return
	GameState.set_flag(&"pro_garage_checked")
	_mom_zone.enabled = true
	await _dad_goes_to(RIGHT_END)
	_dad.face(Direction8.WEST)


func _mom_explains() -> void:
	if GameState.is_flag_set(&"pro_mom_hint"):
		return
	GameState.set_flag(&"pro_mom_hint")
	PrologueMemory.record(PrologueMemory.HAND_TRUCK, "lou")
	_mom_zone.enabled = false
	_mom.face(Direction8.to_index(player.global_position - _mom.global_position))
	await say(&"mom_hand_truck")
	_open_front_door()


## Where the hand truck went comes first, then the shoes, once each. After
## that she has a line of her own (James's to write).
func _on_mom_talked() -> void:
	if is_locked():
		return
	if GameState.is_flag_set(&"pro_garage_checked") and not GameState.is_flag_set(&"pro_mom_hint"):
		await _mom_explains()
	elif not GameState.is_flag_set(&"pro_shoes_seen"):
		await _look_at_shoes()
	else:
		await say(&"mom_again")


## Optional. Look at the shoes.
func _look_at_shoes() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_shoes_seen"):
		return
	GameState.set_flag(&"pro_shoes_seen")
	await say(&"shoes")
