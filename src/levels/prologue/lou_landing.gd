extends PrologueScene
## Prologue 2 / One flight: Lou's landing (James's background).
##
## In from the lower right with the refrigerator on the hand truck and Alex
## walking backward on the far side. On the landing, in front of the
## apartment door, he calls "Hold it." Movement stops until the player lets
## go of the stick; he gets his fingers out of the doorjamb and changes his
## grip; then on to the next flight (top left). No timer or failure. At the
## stairs: cut to the empty cart rattling back down, on the street.

## Alex is on the far end of the fridge, walking backward.
var _alex_carrying: bool = false

@onready var _landing_zone: StoryZone = %LandingZone
@onready var _top_zone: StoryZone = %TopZone


func _begin() -> void:
	if cart != null and cart.is_pushed():
		hold_alex()
		_alex_carrying = true
	MusicManager.play(STREET_CUE, STREET_CUE_FADE)
	_landing_zone.entered.connect(func(_p: Player) -> void: _hold_it())
	_top_zone.entered.connect(func(_p: Player) -> void: _upstairs())
	await fade_in(0.5)
	unlock()


func _physics_process(_delta: float) -> void:
	if _alex_carrying and cart.is_pushed():
		alex.global_position = cart.global_position + player.facing * 18.0
		alex.face(-player.facing, player.velocity != Vector2.ZERO)


func _hold_it() -> void:
	if not _alex_carrying or GameState.is_flag_set(&"pro_landing_done"):
		return
	GameState.set_flag(&"pro_landing_done")
	lock()
	await say(&"landing")
	lock()
	# He only changes his grip once the stick is let go; say so.
	show_hint(&"let_go", 0.0)
	while player.read_move_input() != Vector2.ZERO:
		await get_tree().physics_frame
	_alex_carrying = false
	var at: Vector2 = alex.global_position
	var tween: Tween = create_tween()
	tween.tween_property(alex, ^"global_position", at + Vector2(-5, 2), 0.25)
	tween.tween_interval(0.35)
	tween.tween_property(alex, ^"global_position", at + Vector2(4, 0), 0.2)
	tween.tween_property(alex, ^"global_position", at, 0.2)
	await tween.finished
	_alex_carrying = true
	hint.clear()
	unlock()


## Up the next flight: cut to the empty cart rattling back down.
func _upstairs() -> void:
	if not GameState.is_flag_set(&"pro_landing_done"):
		# Got round the landing some other way: he still calls it here.
		await _hold_it()
		if not _top_zone.has_player():
			return
	if not _alex_carrying or GameState.is_flag_set(&"pro_fridge_done"):
		return
	GameState.set_flag(&"pro_fridge_done")
	_alex_carrying = false
	cart.release(cart.global_position)
	set_cart_place("lou_stoop", HandTruck.Cargo.EMPTY)
	go_to(STREET, &"lou_stoop", &"street", 0.6)
