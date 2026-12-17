extends PrologueScene
## Alex's room in Malba.
##
## [code]evening[/code] (5 / Left channel): fix the loose wire with Alex
## holding it, pick a tape (Alex's Side A plays Cash Only, Side B plays
## Sutphin; swap as often as you like), turn it up so the dead left speaker
## cuts in, sit beside Alex. A short cut forward, then Ettore in the doorway.
## When Alex turns it down the music stops. No cutaway, no score after that.
## [code]bag[/code] (end of 6 / The ride): Alex has cleared a drawer. Put
## the bag down; "Under My Roof"; cut on the sound of keys hitting the hook.

const TAPES: Dictionary[StringName, StringName] = {&"tape_side_a": &"cash_only", &"tape_side_b": &"sutphin"}
const RIDE: String = "res://data/dialogue/prologue_6_the_ride.txt"
## How quiet the tape plays before the volume goes up.
const LOW_DB: float = -14.0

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
@onready var _dresser_zone: StoryZone = %DresserZone

## The tape in the deck, as a music cue key; empty before the first pick.
var tape: StringName = &""
## The stereo on the Music bus: the dead left channel, then the volume knob.
var _panner: AudioEffectPanner
var _amp: AudioEffectAmplify


func _begin() -> void:
	_ettore.set_present(false)
	_top_drawer.set_present(false)
	_dresser.set_interactive(false)
	_dresser_zone.enabled = false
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
	dialogue_box.event_raised.connect(_on_dialogue_event)
	await fade_in(0.8)
	unlock()


func _exit_tree() -> void:
	_remove_stereo_effects()


# --- 5 / Left channel ----------------------------------------------------------------------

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
	await _alex.walk_to(Vector2(520, 300), 60.0)
	_alex.face(Direction8.SOUTH)
	pose(_alex, &"seated")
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
	await walk_player_to(Vector2(488, 304), 70.0, Vector2.DOWN)
	pose(player, &"seated")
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
	GameState.set_flag(&"pro_turned_down")
	await wait(1.6)
	# Ettore sits on the edge of the bed.
	await _ettore.walk_to(Vector2(440, 330), 50.0)
	await _ettore.walk_to(Vector2(522, 264), 50.0)
	_ettore.face(Direction8.SOUTH)
	pose(_ettore, &"seated")
	await wait(0.8)
	await say(&"sit_by_me")
	lock()
	await walk_player_to(Vector2(552, 270), 50.0, Vector2.LEFT)
	pose(player, &"seated")
	await wait(0.6)
	await say(&"news")
	lock()
	# Alex pulls the folded clothes onto his lap.
	await wait(1.0)
	var lap: Tween = create_tween()
	lap.tween_property(_laundry, ^"global_position", _alex.global_position + Vector2(0, 6), 1.2)
	await lap.finished
	await wait(0.8)
	await say(&"stay_up")
	lock()
	await _ettore.walk_to(Vector2(510, 264), 30.0)
	# Hold the room. Fade to morning.
	await wait(4.0)
	await go_to(MALBA_HOUSE, &"kitchen", &"morning", 3.0)


# --- The drawer -------------------------------------------------------------------------------

func _bag() -> void:
	_wire.set_present(false)
	_stereo.set_interactive(false)
	_crate.set_interactive(false)
	_case.set_interactive(false)
	_bed.set_interactive(false)
	carry("BAG")
	_alex.global_position = Vector2(396, 262)
	_alex.reset_physics_interpolation()
	_alex.face(Direction8.NORTH)
	_laundry.set_present(false)
	_top_drawer.set_present(true)
	_dresser_zone.entered.connect(func(_p: Player) -> void: _top_ones_yours())
	_dresser.used.connect(func(_by: Node2D) -> void: _put_bag_down())
	_dresser_zone.enabled = true
	await fade_in(0.8)
	unlock()


func _top_ones_yours() -> void:
	if GameState.is_flag_set(&"pro_top_drawer"):
		return
	GameState.set_flag(&"pro_top_drawer")
	_alex.face(Direction8.to_index(player.global_position - _alex.global_position))
	await say(&"top_one", RIDE)
	_alex.face(Direction8.NORTH)
	_dresser.set_interactive(true)


## Put the bag down. "Under My Roof" comes in. Cut on the sound of keys
## hitting the hook.
func _put_bag_down() -> void:
	if is_locked() or not GameState.is_flag_set(&"pro_top_drawer") or GameState.is_flag_set(&"pro_bag_down"):
		return
	GameState.set_flag(&"pro_bag_down")
	lock()
	carry("")
	_top_drawer.set_label("TOP DRAWER (THE BAG)")
	MusicManager.play(&"under_my_roof", 2.5)
	await wait(9.0)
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
