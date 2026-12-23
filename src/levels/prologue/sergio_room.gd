extends PrologueScene
## Sergio's room in Whitestone, the morning after (6 / The ride).
##
## If the player asked Ettore to come up, he follows Sergio in; at the closet
## he asks where the bags are and holds one open. If he's waiting in the car,
## Sergio gets the bag himself and Ettore is visible through the window,
## behind the wheel. Shirts and socks in either order; the blank tape in
## Dad's handwriting can go in the bag or stay on the desk
## ([code]pro_good_tape_taken[/code] remembers which). Close the zipper at
## the bag to leave; talking to Ettore is only talking.

@onready var _ettore: Npc = %Ettore
@onready var _ettore_in_car: StoryProp = %EttoreInCar
@onready var _shelf_patch: Polygon2D = %ShelfPatch
@onready var _desk_patch: Polygon2D = %DeskPatch
@onready var _closet: StoryProp = %Closet
@onready var _drawer: StoryProp = %Drawer
@onready var _tape: StoryProp = %Tape
@onready var _bag: StoryProp = %Bag

var _came_up: bool = false
var _has_bag: bool = false
var _socks_in_hand: bool = false


func _begin() -> void:
	MusicManager.stop(0.0)
	_came_up = GameState.is_flag_set(&"pro_ride_come_up")
	_bag.set_present(false)
	# He follows Sergio up, a step behind.
	_ettore.set_present(_came_up)
	if _came_up:
		_ettore.global_position = Vector2(440, 340)
		_ettore.reset_physics_interpolation()
	_ettore_in_car.set_present(not _came_up)
	_closet.used.connect(func(_by: Node2D) -> void: _open_closet())
	_drawer.used.connect(func(_by: Node2D) -> void: _open_drawer())
	_tape.used.connect(func(_by: Node2D) -> void: _look_at_tape())
	_bag.used.connect(func(_by: Node2D) -> void: _close_zipper())
	_bag.interactable.prompt_verb = "Zip up"
	_ettore.talked.connect(_talk_to_ettore)
	await fade_in(1.0)
	unlock()


## The bag first (from the top shelf), then the shirts.
func _open_closet() -> void:
	if is_locked():
		return
	if not _has_bag:
		lock()
		if _came_up:
			# "Where do you keep the bags?" "Top shelf." He gets one down
			# and holds it open.
			await say(&"bags")
			lock()
			_ettore.set_present(true)
			await _ettore.walk_to(Vector2(150, 330), 60.0)
			_ettore.face(Direction8.NORTH)
			pose(_ettore, &"reach_high", true)
			await wait(0.6)
			_ettore.face(Direction8.to_index(player.global_position - _ettore.global_position))
			pose(_ettore, &"carry", player.global_position.x < _ettore.global_position.x)
			_shelf_patch.modulate.a = 1.0
			_bag.global_position = _ettore.global_position + Vector2(38, 8)
			_bag.set_label("BAG (ETTORE HOLDS IT OPEN)")
			_bag.set_present(true)
			_bag.set_interactive(false)
		else:
			await wait(0.5)
			_shelf_patch.modulate.a = 1.0
			_bag.set_present(true)
			_bag.set_interactive(false)
		_has_bag = true
		unlock()
	if not GameState.is_flag_set(&"pro_shirts_packed"):
		GameState.set_flag(&"pro_shirts_packed")
		_closet.set_label("CLOSET")
		_pack()


func _open_drawer() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_socks_packed") or _socks_in_hand:
		return
	_drawer.set_label("DRAWER")
	if _has_bag:
		GameState.set_flag(&"pro_socks_packed")
		_pack()
	else:
		_socks_in_hand = true
		carry("SOCKS")


## "That's my good tape." A second look, with a bag to put it in, takes it.
func _look_at_tape() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_good_tape_taken"):
		return
	if not GameState.is_flag_set(&"pro_good_tape_seen"):
		GameState.set_flag(&"pro_good_tape_seen")
		await say(&"good_tape")
		return
	if _has_bag:
		GameState.set_flag(&"pro_good_tape_taken")
		_tape.set_present(false)
		_desk_patch.modulate.a = 1.0
		_pack()


## Socks carried before the bag came down go in now; the label says what's in.
func _pack() -> void:
	if _socks_in_hand and _has_bag:
		_socks_in_hand = false
		carry("")
		GameState.set_flag(&"pro_socks_packed")
	var inside := PackedStringArray()
	for item: Array in [[&"pro_shirts_packed", "SHIRTS"], [&"pro_socks_packed", "SOCKS"], [&"pro_good_tape_taken", "TAPE"]]:
		if GameState.is_flag_set(item[0]):
			inside.append(item[1])
	var holder: String = "BAG (ETTORE HOLDS IT OPEN)" if _came_up else "BAG"
	_bag.set_label(holder + ": " + ", ".join(inside))
	var ready: bool = is_packed()
	if ready and not _bag.is_interactive():
		show_hint(&"zip_up", 4.0)
	_bag.set_interactive(ready)


func is_packed() -> bool:
	return GameState.is_flag_set(&"pro_shirts_packed") and GameState.is_flag_set(&"pro_socks_packed")


## Optional, any time: a short word. Never packs, zips or leaves.
func _talk_to_ettore() -> void:
	if is_locked():
		return
	lock()
	await say(&"upstairs_talk")
	if _came_up and _has_bag:
		# He's still holding the bag open.
		pose(_ettore, &"carry", _bag.global_position.x < _ettore.global_position.x)
	unlock()


## Close the zipper. Cut to the car, still parked.
func _close_zipper() -> void:
	if is_locked() or not is_packed() or GameState.is_flag_set(&"pro_bag_zipped"):
		return
	GameState.set_flag(&"pro_bag_zipped")
	lock()
	PlaceholderSfx.play(self, &"zip", -10.0)
	_bag.set_label("BAG (ZIPPED)")
	await wait(0.8)
	await go_to(STREET, &"morales_front", &"bakery_stop", 0.0)
