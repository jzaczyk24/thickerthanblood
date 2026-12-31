extends Control
## The development build's soundtrack listening mode, opened from
## "Development Slices". Every cue the game loads, played from the top, all of
## it usable from a pad. Reserved cues stay out, like everywhere else.
##
## Up and down choose, interact plays (again pauses), left and right set the
## music volume, cancel goes back. "Play all" moves on after one pass of each
## track.

const PATH: String = "res://src/dev/dev_soundtrack.tscn"
const SELECT_SCENE: String = "res://src/dev/dev_select.tscn"
const PAPER := Color("#ffebcc")
const DIM := Color("#afaec3")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
const TOP: int = 66
const STEP: int = 17
const LEFT: int = 62
## Rows on screen at once; the list scrolls.
const VISIBLE: int = 14
const VOLUME_STEP: float = 0.1
const FADE: float = 0.3

## Row 0 is "Play all"; the rest are tracks, then "Back".
var cues: Array[MusicCue] = []

var _selected: int = 1
var _first: int = 0
var _playing: MusicCue
var _heard: float = 0.0
var _play_all: bool = false
var _done: bool = false
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	cues = MusicManager.manifest.get_cues()
	_guard.arm(&"interact")
	_guard.arm(&"cancel")


func row_count() -> int:
	return cues.size() + 2


func get_selected() -> int:
	return _selected


## The track this screen started, or null.
func get_playing() -> MusicCue:
	return _playing


func is_playing_all() -> bool:
	return _play_all


func row_text(index: int) -> String:
	if index == 0:
		return "Play all: %s" % ("on" if _play_all else "off")
	if index == row_count() - 1:
		return "Back"
	return cues[index - 1].get_label()


func choose(index: int) -> void:
	if _done or index < 0 or index >= row_count():
		return
	_select(index)
	if index == 0:
		_play_all = not _play_all
	elif index == row_count() - 1:
		_back()
	elif cues[index - 1] != _playing:
		_play(cues[index - 1])
	elif MusicManager.is_paused():
		MusicManager.resume()
	else:
		MusicManager.pause()


func _play(cue: MusicCue) -> void:
	_playing = cue
	_heard = 0.0
	MusicManager.resume()
	# Always from the top, even for the cue already sounding.
	MusicManager.stop(0.0)
	if cue.loop:
		MusicManager.play(cue, FADE, 0.0, 0.0, true)
	else:
		MusicManager.play_one_shot(cue, FADE)


func _back() -> void:
	_done = true
	MusicManager.resume()
	MusicManager.play_title()
	get_tree().change_scene_to_file.call_deferred(SELECT_SCENE)


func _select(index: int) -> void:
	_selected = wrapi(index, 0, row_count())
	_first = clampi(_first, maxi(0, _selected - VISIBLE + 1), _selected)
	queue_redraw()


func advance(delta: float) -> void:
	if _playing == null or MusicManager.is_paused():
		return
	_heard += delta
	if _play_all and _heard >= _playing.get_length():
		var next: int = (cues.find(_playing) + 1) % cues.size()
		_play(cues[next])
		_select(next + 1)


func _process(delta: float) -> void:
	advance(delta)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if _done:
		return
	if Input.is_action_just_pressed(&"move_down"):
		_select(_selected + 1)
	elif Input.is_action_just_pressed(&"move_up"):
		_select(_selected - 1)
	elif Input.is_action_just_pressed(&"move_left"):
		MusicManager.set_music_volume(MusicManager.music_volume - VOLUME_STEP)
	elif Input.is_action_just_pressed(&"move_right"):
		MusicManager.set_music_volume(MusicManager.music_volume + VOLUME_STEP)
	if _guard.take(&"cancel"):
		_back()
	elif _guard.take(&"interact"):
		choose(_selected)


func _row_rect(index: int) -> Rect2:
	return Rect2(LEFT - 20, TOP + (index - _first) * STEP - 13, 360, STEP)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_select(mini(_selected + 1, row_count() - 1))
		return
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
		_select(maxi(_selected - 1, 0))
		return
	for i: int in range(_first, mini(_first + VISIBLE, row_count())):
		if _row_rect(i).has_point((event as InputEventMouse).position):
			if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
				choose(i)


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.065, 0.16))
	var font: Font = get_theme_default_font()
	draw_string(font, Vector2(43, 32), "SOUNDTRACK", 0, -1, 14, GOLD)
	for i: int in range(_first, mini(_first + VISIBLE, row_count())):
		var y: int = TOP + (i - _first) * STEP
		if i == _selected:
			var p := Vector2(45, y - 4)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(7, 0), p + Vector2(0, 5)]), OXBLOOD)
		var sounding: bool = i > 0 and i <= cues.size() and cues[i - 1] == _playing
		var color: Color = GOLD if sounding else (PAPER if i == _selected else DIM)
		draw_string(font, Vector2(LEFT, y), row_text(i), 0, 330, 11, color)
	# What's sounding, on the right.
	var cue: MusicCue = MusicManager.get_current_cue()
	var x: int = 410
	if cue == null:
		draw_string(font, Vector2(x, TOP), "Nothing playing", 0, -1, 11, DIM)
	else:
		draw_string(font, Vector2(x, TOP), "Paused" if MusicManager.is_paused() else "Now playing", 0, -1, 10, GOLD)
		draw_multiline_string(font, Vector2(x, TOP + 18), cue.title, 0, 200, 12, 3, PAPER)
		draw_multiline_string(font, Vector2(x, TOP + 70), cue.scene, 0, 200, 10, 3, DIM)
		var position: float = MusicManager.get_position()
		draw_string(font, Vector2(x, TOP + 120), "%s / %s" % [_clock(position), _clock(cue.get_length())], 0, -1, 11, PAPER)
		draw_rect(Rect2(x, TOP + 128, 190, 3), Color(DIM, 0.3))
		draw_rect(Rect2(x, TOP + 128, 190.0 * clampf(position / maxf(cue.get_length(), 0.001), 0.0, 1.0), 3), GOLD)
		draw_string(font, Vector2(x, TOP + 148), "%d BPM, %s" % [roundi(cue.bpm), "loops" if cue.loop else "plays once"], 0, -1, 10, DIM)
	var volume: String = "Volume %d%%" % roundi(MusicManager.music_volume * 100.0)
	draw_string(font, Vector2(x, TOP + 180), volume + ("  (muted)" if MusicManager.muted else ""), 0, -1, 10, DIM)
	draw_string(font, Vector2(43, size.y - 14), "Interact: play / pause.  Left, right: volume.  Cancel: back.", 0, -1, 9, Color(PAPER, 0.5))
