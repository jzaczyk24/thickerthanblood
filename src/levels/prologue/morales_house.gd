extends PrologueScene
## Prologue 1 / The garage. Saturday afternoon in the Morales kitchen.
##
## Dad is fighting a long board in through the garage door; Mom is at the
## table with a new pair of shoes. James's kitchen background; the garage is
## the open door on the left. The way out is the bottom of the room. Help Dad, ask for the hand truck, find the garage
## empty, hear from Mom where it went, then head out the front door to meet
## Alex. Shoes and a second word with Dad are optional. No music.

@onready var _dad: Npc = %Dad
@onready var _mom: Npc = %Mom
@onready var _board: StoryProp = %Board
@onready var _shoes: StoryProp = %Shoes
@onready var _yard_zone: StoryZone = %YardZone
@onready var _garage_zone: StoryZone = %GarageZone
@onready var _mom_zone: StoryZone = %MomZone
@onready var _front_door_zone: StoryZone = %FrontDoorZone


func _begin() -> void:
	MusicManager.stop(1.5)
	_mom_zone.enabled = false
	_front_door_zone.enabled = false
	_dad.talked.connect(_on_dad_talked)
	_mom.talked.connect(_on_mom_talked)
	_board.used.connect(func(_by: Node2D) -> void: _carry_board())
	_shoes.used.connect(func(_by: Node2D) -> void: _look_at_shoes())
	_yard_zone.entered.connect(func(_p: Player) -> void: _on_dad_talked())
	_garage_zone.entered.connect(func(_p: Player) -> void: _check_garage())
	_mom_zone.entered.connect(func(_p: Player) -> void: _mom_explains())
	_front_door_zone.entered.connect(func(_p: Player) -> void: go_to(STREET, &"morales_front", &"street"))
	await fade_in(1.0)
	unlock()
	# A horn taps twice outside. No music sting.
	await wait(1.2)
	PlaceholderSfx.play(self, &"horn", -10.0)


## Before the board is moved: "Get that end." Afterwards, the shelves.
func _on_dad_talked() -> void:
	if is_locked():
		return
	if not GameState.is_flag_set(&"pro_board_carried"):
		if GameState.is_flag_set(&"pro_dad_asked"):
			return
		GameState.set_flag(&"pro_dad_asked")
		await say(&"start")
	elif GameState.is_flag_set(&"pro_hand_truck_asked"):
		await say(&"dad_again")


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
	await walk_player_to(_board.global_position + Vector2(92, 8), 90.0, Vector2.LEFT)
	_dad.face(Direction8.EAST)
	# Each takes an end.
	pose(player, &"carry", true, true)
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
	# Down onto the two chairs.
	var drop: Tween = create_tween()
	drop.tween_property(_board, ^"global_position", Vector2(217, 304), 0.7)
	await drop.finished
	unpose(player)
	unpose(_dad)
	await _dad.walk_to(Vector2(120, 322), 60.0)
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
	_dad.global_position = Vector2(312, 322)
	_dad.reset_physics_interpolation()
	_dad.face(Direction8.WEST)
	_mom_zone.enabled = true


func _mom_explains() -> void:
	if GameState.is_flag_set(&"pro_mom_hint"):
		return
	GameState.set_flag(&"pro_mom_hint")
	_mom_zone.enabled = false
	_mom.face(Direction8.to_index(player.global_position - _mom.global_position))
	await say(&"mom_hand_truck")
	_front_door_zone.enabled = true


func _on_mom_talked() -> void:
	_look_at_shoes()


## Optional. Look at the shoes.
func _look_at_shoes() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_shoes_seen"):
		return
	GameState.set_flag(&"pro_shoes_seen")
	await say(&"shoes")
