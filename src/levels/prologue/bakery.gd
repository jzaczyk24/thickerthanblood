extends PrologueScene
## The bakery (James's background). Saturday: in with the empty cart for
## the baker's line; later, having been asked to lend it, Sergio sets it down
## at the counter and the baker takes it behind, till tomorrow. Sunday
## ([code]pickup[/code]): the baker brings it out and Ettore and he take it
## to the trunk. Sergio stays in the car. No dialogue.

const ONE_FLIGHT: String = "res://data/dialogue/prologue_2_one_flight.txt"
## Where the cart waits overnight: behind the display case, its wheels hidden
## by the case. The baker's own floor line back there is BEHIND_ROW.
const BEHIND_SPOT: Vector2 = Vector2(372, 158)
const BEHIND_ROW: float = 145.0
## The top of the case is only just above that floor line, so behind it his
## figure is drawn this much lower: the case cuts him off at the waist instead
## of leaving him perched on it.
const BEHIND_SINK: float = 24.0
## Where Ettore and the baker take hold of it, against the shop window.
const WINDOW_SPOT: Vector2 = Vector2(245, 202)
## The counter runs from x 313 to the right edge of the picture, so the baker
## comes out past that edge and back along the floor in front of it: these two
## points are just off screen, behind the counter and in front of it.
const BEHIND_OFFSTAGE: Vector2 = Vector2(668, 145)
const FRONT_OFFSTAGE: Vector2 = Vector2(668, 290)
## Where the floor in front of the counter meets its left end.
const COUNTER_END: Vector2 = Vector2(296, 282)

@onready var _baker: Npc = %Baker
@onready var _ettore: Npc = %Ettore
@onready var _spot: StoryProp = %CounterSpot
@onready var _door: StoryZone = %DoorZone

var _baker_out: bool = false
var _baker_behind: bool = false
## While true the cart rides ahead of the baker.
var _baker_pushes: bool = false


func _begin() -> void:
	_ettore.set_present(false)
	_stand_behind(true)
	if get_stage() == &"pickup":
		await _pickup()
		return
	if not cart.is_pushed():
		if get_cart_place() == "bakery":
			cart.global_position = BEHIND_SPOT
			cart.grabbable = false
		else:
			cart.visible = false
			cart.grabbable = false
	_spot.interactable.prompt_verb = "Set down"
	_spot.set_interactive(cart.is_pushed() and GameState.is_flag_set(&"pro_speakers_in_car"))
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


## Wheeled in by the player and set down at the counter; the baker takes it
## round behind.
func _leave_the_cart() -> void:
	if not cart.is_pushed() or not GameState.is_flag_set(&"pro_speakers_in_car") or get_cart_place() == "bakery" \
			or is_locked():
		return
	lock()
	_spot.set_interactive(false)
	cart.release(cart.global_position)
	cart.grabbable = false
	set_cart_place("bakery", HandTruck.Cargo.EMPTY)
	PrologueMemory.record(PrologueMemory.HAND_TRUCK, "bakery")
	GameState.set_flag(&"pro_cart_at_bakery")
	await _baker.walk_to(Vector2(BEHIND_SPOT.x + 48.0, BEHIND_ROW), 130.0)
	_baker.face(Direction8.to_index(player.global_position - _baker.global_position))
	await say(&"counter")
	lock()
	# Over the end of the case to him.
	var from: Vector2 = cart.global_position
	var over: Tween = create_tween()
	over.tween_method(func(t: float) -> void:
			cart.global_position = from.lerp(BEHIND_SPOT, t) + Vector2(0, -48.0 * sin(PI * t)), 0.0, 1.0, 0.7)
	await over.finished
	# Stood up the way it will be found, handle showing over the case.
	cart.view = HandTruck.View.SOUTH
	cart.reset_physics_interpolation()
	PlaceholderSfx.play(self, &"bump", -12.0)
	unlock()


## Draws the baker sunk behind the case, or whole again out on the floor.
func _stand_behind(behind: bool) -> void:
	_baker_behind = behind
	var sprite: Node2D = _baker.get_node(^"%Sprite") as Node2D
	sprite.position.y = BEHIND_SINK if behind else 0.0
	sprite.reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if not _baker_pushes:
		return
	var ahead: Vector2 = Direction8.VECTORS[_baker.facing]
	cart.global_position = _baker.global_position + ahead * HandTruck.PUSH_DISTANCE
	if _baker_behind:
		cart.global_position.y += BEHIND_SPOT.y - BEHIND_ROW
	cart.view = HandTruck.view_for(ahead)


func _pickup() -> void:
	cart.global_position = BEHIND_SPOT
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
	var bring: Tween = create_tween()
	bring.tween_property(cart, ^"global_position", WINDOW_SPOT, 0.4)
	await bring.finished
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
	# Round behind the counter for the cart, and out the long way with it.
	await _baker.walk_to(Vector2(BEHIND_SPOT.x + HandTruck.PUSH_DISTANCE, BEHIND_ROW), 130.0)
	_baker.face(Direction8.WEST)
	_baker_pushes = true
	await _baker.walk_to(BEHIND_OFFSTAGE, 130.0)
	_stand_behind(false)
	_baker.global_position = FRONT_OFFSTAGE
	_baker.reset_physics_interpolation()
	await _baker.walk_to(COUNTER_END, 130.0)
	await _baker.walk_to(Vector2(290, 230), 60.0)
	_baker_pushes = false
	_baker_out = true
