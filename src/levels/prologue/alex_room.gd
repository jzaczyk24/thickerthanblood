extends PrologueScene
## Alex's room in Malba.
##
## [code]evening[/code] (5 / Left channel): fix the loose wire with Alex
## holding it (talking to him starts it too), pick a tape (Alex's Side A plays Cash Only, Side B plays
## Sutphin; swap as often as you like), turn it up so the dead left speaker
## cuts in, sit beside Alex. A short cut forward, then Ettore in the doorway.
## When Alex turns it down the music stops. No cutaway, no score after that.
## [code]bag[/code] (end of 6 / The ride): Alex has cleared a drawer and says
## so as Sergio comes in. Put the bag down; cut on the sound of keys hitting
## the hook. The house cue runs under all of it.

const TAPES: Dictionary[StringName, StringName] = {&"tape_side_a": &"cash_only", &"tape_side_b": &"sutphin"}
const RIDE: String = "res://data/dialogue/prologue_6_the_ride.txt"
## How quiet the tape plays before the volume goes up.
const LOW_DB: float = -14.0
## The established Malba cue (cue 06), as downstairs.
const HOUSE_CUE: StringName = &"under_my_roof"
## Where each of them sits, along the foot of the bed: hips on the blanket,
## feet on the carpet. Ettore takes the end; Sergio moves up beside him.
const ETTORE_SEAT: Vector2 = Vector2(527, 320)
const SERGIO_SEAT: Vector2 = Vector2(555, 320)
const ALEX_SEAT: Vector2 = Vector2(584, 320)
## The floor just in front of the bed, to walk to a seat by.
const BEFORE_BED_Y: float = 336.0
## Where Sergio gets out of the way while Ettore sits down.
const SERGIO_STANDS: Vector2 = Vector2(484, 322)
## Where Sergio stops as he comes back with the bag.
const COMES_IN_TO: Vector2 = Vector2(344, 240)
## The folded clothes once they're on Alex's lap.
const ON_THE_LAP: Rect2 = Rect2(-15, -39, 30, 22)

@onready var _alex: Npc = %Alex
@onready var _ettore: Npc = %Ettore
@onready var _wire: StoryProp = %Wire
@onready var _stereo: StoryProp = %Stereo
@onready var _crate: StoryProp = %Crate
@onready var _case: StoryProp = %CassetteCase
@onready var _bed: StoryProp = %Bed
@onready var _laundry: StoryProp = %Laundry
@onready var _window_dim: ColorRect = %WindowDim
@onready var _dresser: StoryProp = %Dresser
@onready var _top_drawer: StoryProp = %TopDrawer

## The tape in the deck, as a music cue key; empty before the first pick.
var tape: StringName = &""
## The stereo on the Music bus: the dead left channel, then the volume knob.
var _panner: AudioEffectPanner
var _amp: AudioEffectAmplify


func _begin() -> void:
	_ettore.set_present(false)
	_top_drawer.set_present(false)
	_dresser.set_interactive(false)
	if get_stage() == &"bag":
		await _bag()
		return
	MusicManager.stop(0.0)
	_add_stereo_effects()
	_wire.used.connect(func(_by: Node2D) -> void: _hold_this())
	_crate.used.connect(func(_by: Node2D) -> void: _pick_tape())
	_stereo.used.connect(func(_by: Node2D) -> void: _turn_it_up())
	_case.used.connect(func(_by: Node2D) -> void: _look_at_case())
	_bed.used.connect(func(_by: Node2D) -> void: _sit_down())
	_bed.interactable.prompt_verb = "Sit"
	_bed.set_interactive(false)
	_alex.talked.connect(_on_alex_talked)
	dialogue_box.event_raised.connect(_on_dialogue_event)
	await fade_in(0.8)
	unlock()


func _exit_tree() -> void:
	_remove_stereo_effects()


# --- 5 / Left channel ----------------------------------------------------------------------

## Talking to him works as well as reaching for the wire. With the wire in
## his hands he sends Sergio to the tapes without letting go; once the
## volume is up, he's who Sergio sits down beside.
func _on_alex_talked() -> void:
	if is_locked():
		return
	if not GameState.is_flag_set(&"pro_wire_held"):
		_hold_this()
	elif GameState.is_flag_set(&"pro_turned_up"):
		_sit_down()
	else:
		# Still holding the wire: he keeps facing it.
		pose(_alex, &"hold_wire", true)
		if tape.is_empty():
			show_hint(&"tapes")


func _hold_this() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_wire_held"):
		return
	GameState.set_flag(&"pro_wire_held")
	lock()
	await say(&"start")
	lock()
	await _alex.walk_to(Vector2(84, 228), 60.0)
	_alex.face(Direction8.NORTH)
	pose(_alex, &"hold_wire", true)
	_wire.set_interactive(false)
	unlock()


func _pick_tape() -> void:
	if is_locked():
		return
	await say(&"crate")


func _on_dialogue_event(event_name: StringName) -> void:
	if TAPES.has(event_name):
		_play_tape(TAPES[event_name])


func _play_tape(cue: StringName) -> void:
	tape = cue
	GameState.set_flag(&"pro_tape", String(cue))
	MusicManager.play(cue, 0.15)


## Turn up the volume. The left speaker cuts in. Alex lets go very slowly.
## It keeps playing.
func _turn_it_up() -> void:
	if is_locked() or tape.is_empty() or not GameState.is_flag_set(&"pro_wire_held") or GameState.is_flag_set(&"pro_turned_up"):
		return
	GameState.set_flag(&"pro_turned_up")
	lock()
	var up: Tween = create_tween()
	up.tween_property(_amp, ^"volume_db", 0.0, 1.2)
	await up.finished
	_panner.pan = 0.0
	PlaceholderSfx.play(self, &"click", -20.0)
	await wait(0.8)
	_alex.face(Direction8.SOUTH)
	await _alex.walk_to(Vector2(96, 250), 12.0)
	await wait(0.6)
	await say(&"fifty_bucks")
	lock()
	await _alex.walk_to(Vector2(ALEX_SEAT.x, BEFORE_BED_Y), 60.0)
	await _alex.walk_to(ALEX_SEAT, 40.0)
	_alex.face(Direction8.SOUTH)
	pose(_alex, &"sit")
	_bed.set_interactive(true)
	unlock()


## Optional. The cassette case.
func _look_at_case() -> void:
	if is_locked() or GameState.is_flag_set(&"pro_case_seen"):
		return
	GameState.set_flag(&"pro_case_seen")
	await say(&"case")


## Sit beside Alex. A short cut forward: same framing, dark window, laundry
## folded, Ettore in the doorway.
func _sit_down() -> void:
	if is_locked() or not GameState.is_flag_set(&"pro_turned_up") or GameState.is_flag_set(&"pro_sat_down"):
		return
	GameState.set_flag(&"pro_sat_down")
	lock()
	_bed.set_interactive(false)
	await _walk_to_seat(SERGIO_SEAT, 70.0)
	await wait(1.5)
	await fade_out(1.4)
	await wait(1.0)
	_window_dim.color.a = 0.8
	_laundry.set_label("LAUNDRY (FOLDED)")
	_laundry.size = Vector2(30, 14)
	_ettore.set_present(true)
	_ettore.global_position = Vector2(300, 338)
	_ettore.reset_physics_interpolation()
	_ettore.face(Direction8.NORTH)
	await fade_in(1.0)
	await wait(1.2)
	await say(&"turn_down")
	lock()
	# Alex reaches across and turns it all the way down. A beat for the
	# little mechanical click.
	_alex.face(Direction8.NORTH)
	var down: Tween = create_tween()
	down.tween_property(_amp, ^"volume_db", -60.0, 0.9)
	await down.finished
	MusicManager.stop(0.0)
	PlaceholderSfx.play(self, &"click", -12.0)
	_alex.face(Direction8.SOUTH)
	pose(_alex, &"sit")
	GameState.set_flag(&"pro_turned_down")
	await wait(1.6)
	# Sergio gets up to make room, and Ettore sits down at the end of the bed.
	unpose(player)
	await walk_player_to(Vector2(SERGIO_SEAT.x, BEFORE_BED_Y), 40.0)
	_player_solid(true)
	await walk_player_to(SERGIO_STANDS, 50.0, Vector2.RIGHT)
	await _ettore.walk_to(Vector2(ETTORE_SEAT.x, BEFORE_BED_Y + 4.0), 50.0)
	await _ettore.walk_to(ETTORE_SEAT, 40.0)
	_ettore.face(Direction8.SOUTH)
	pose(_ettore, &"sit")
	await wait(0.8)
	await say(&"sit_by_me")
	lock()
	await _walk_to_seat(SERGIO_SEAT, 34.0)
	await wait(0.6)
	await say(&"news")
	lock()
	# Alex pulls the folded clothes onto his lap.
	await wait(1.0)
	var lap: Tween = create_tween().set_parallel()
	lap.tween_property(_laundry, ^"global_position", _alex.global_position + Vector2(0, 6), 1.2)
	lap.tween_property(_laundry.art_sprite, ^"position", ON_THE_LAP.position, 1.2)
	await lap.finished
	await wait(0.8)
	await say(&"stay_up")
	lock()
	# "Move over": Alex shifts along to make the room, so Sergio stays put
	# beside Ettore.
	var shift: Tween = create_tween().set_parallel()
	shift.tween_property(_alex, ^"global_position:x", ALEX_SEAT.x + 6.0, 0.6)
	shift.tween_property(_laundry, ^"global_position:x", ALEX_SEAT.x + 6.0, 0.6)
	await shift.finished
	# Hold the room. Fade to morning.
	await wait(4.0)
	await go_to(MALBA_HOUSE, &"kitchen", &"morning", 3.0)


## Sergio comes round to the front of the bed and sits down at [param seat].
func _walk_to_seat(seat: Vector2, speed: float) -> void:
	if player.global_position.x < ETTORE_SEAT.x - 20.0 and player.global_position.y < BEFORE_BED_Y:
		await walk_player_to(Vector2(ETTORE_SEAT.x - 36.0, BEFORE_BED_Y), speed)
	await walk_player_to(Vector2(seat.x, BEFORE_BED_Y), speed)
	# The bed is solid; hips on the blanket means not colliding with it.
	_player_solid(false)
	await walk_player_to(seat, speed * 0.6, Vector2.DOWN)
	pose(player, &"sit")


func _player_solid(value: bool) -> void:
	(player.get_node(^"Collision") as CollisionShape2D).disabled = not value


# --- The drawer -------------------------------------------------------------------------------

func _bag() -> void:
	_wire.set_present(false)
	_stereo.set_interactive(false)
	_crate.set_interactive(false)
	_case.set_interactive(false)
	_bed.set_interactive(false)
	# Already up from the kitchen door; asked for again in case of Continue.
	MusicManager.play(HOUSE_CUE, 2.5)
	carry("BAG")
	_alex.global_position = Vector2(396, 262)
	_alex.reset_physics_interpolation()
	_alex.face(Direction8.NORTH)
	_laundry.set_present(false)
	_top_drawer.set_present(true)
	_dresser.used.connect(func(_by: Node2D) -> void: _put_bag_down())
	await fade_in(0.8)
	if not GameState.is_flag_set(&"pro_top_drawer"):
		await _top_ones_yours()
	_dresser.set_interactive(not GameState.is_flag_set(&"pro_bag_down"))
	unlock()


## He turns from the dresser and says it as Sergio comes in.
func _top_ones_yours() -> void:
	# Far enough in that the dialogue box doesn't cover him.
	await walk_player_to(COMES_IN_TO, 90.0, Vector2.RIGHT)
	_alex.face(Direction8.to_index(player.global_position - _alex.global_position))
	await wait(0.3)
	await say(&"top_one", RIDE)
	lock()
	GameState.set_flag(&"pro_top_drawer")
	_alex.face(Direction8.NORTH)


## Put the bag down. "Under My Roof" comes in. Cut on the sound of keys
## hitting the hook.
func _put_bag_down() -> void:
	if is_locked() or not GameState.is_flag_set(&"pro_top_drawer") or GameState.is_flag_set(&"pro_bag_down"):
		return
	GameState.set_flag(&"pro_bag_down")
	lock()
	carry("")
	_top_drawer.set_label("TOP DRAWER (THE BAG)")
	MusicManager.play(HOUSE_CUE, 2.5)
	await wait(5.0)
	PlaceholderSfx.play(get_tree().root, &"keys", -6.0)
	MusicManager.stop(0.0)
	await go_to(MALBA_HOUSE, &"back_step", &"2002", 0.0)


# --- The stereo ---------------------------------------------------------------------------------

## Only the right channel works and the tape plays low until the volume goes
## up; both live on the Music bus while this room is loaded.
func _add_stereo_effects() -> void:
	var bus: int = MusicManager.ensure_bus()
	_panner = AudioEffectPanner.new()
	_panner.pan = 1.0
	_amp = AudioEffectAmplify.new()
	_amp.volume_db = LOW_DB
	AudioServer.add_bus_effect(bus, _panner)
	AudioServer.add_bus_effect(bus, _amp)


func _remove_stereo_effects() -> void:
	var bus: int = AudioServer.get_bus_index(&"Music")
	if bus < 0:
		return
	for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		var effect: AudioEffect = AudioServer.get_bus_effect(bus, i)
		if effect == _panner or effect == _amp:
			AudioServer.remove_bus_effect(bus, i)


## For tests: the stereo's current state.
func get_pan() -> float:
	return _panner.pan if _panner != null else 0.0


func get_level_db() -> float:
	return _amp.volume_db if _amp != null else 0.0
