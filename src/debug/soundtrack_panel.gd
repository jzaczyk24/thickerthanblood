class_name SoundtrackPanel
extends CanvasLayer
## Developer-only soundtrack audition panel, opened with F4 from the
## [DebugOverlay] in debug builds only. Mouse driven, so it never takes the
## game's keyboard or gamepad input.
##
## Lists all cues by title, with play, pause, resume and stop, the current cue,
## position, bar and beat, BPM and loop status, the music volume and mute
## (saved), and buttons that rehearse the game's music changes: exploration to
## combat, victory and defeat, the confirmation cues and the three movements
## of the final boss suite with phrase-aligned changes.

const FONT_SIZE: int = 9
const SUITE: String = "Thicker Than Blood"
## Crossfade used when auditioning a cue.
const AUDITION_FADE: float = 0.5

## Defaults to the autoload; tests pass their own.
var music: MusicManagerNode

var _selected: MusicCue
var _info: Label
var _track_buttons: Dictionary[StringName, Button] = {}
var _volume: HSlider
var _mute: CheckBox


func _init() -> void:
	# Above the debug overlay.
	layer = 110
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if music == null:
		music = get_node_or_null(^"/root/MusicManager") as MusicManagerNode
	if music == null:
		push_warning("SoundtrackPanel: no MusicManager")
		return
	_build()


func toggle() -> void:
	visible = not visible


func _process(_delta: float) -> void:
	if visible and music != null and _info != null:
		_info.text = describe()
		for key: StringName in _track_buttons:
			_track_buttons[key].modulate = Color(1, 0.9, 0.4) if music.get_current_key() == key else Color.WHITE


## The status readout, as shown.
func describe() -> String:
	var cue: MusicCue = music.get_current_cue()
	var lines := PackedStringArray()
	if cue == null:
		lines.append("Now: silence")
	else:
		var position: float = music.get_position()
		var bar: int = int(position / cue.get_bar_seconds()) + 1
		var beat: int = int(fmod(position, cue.get_bar_seconds()) / cue.get_beat_seconds()) + 1
		lines.append("Now: %s" % cue.get_label())
		lines.append("%s / %s   bar %d beat %d" % [_clock(position), _clock(cue.get_length()), bar, beat])
		lines.append("%d BPM   %d bars   %s%s" % [roundi(cue.bpm), cue.bars,
				"loops" if cue.loop else "plays once", "   PAUSED" if music.is_paused() else ""])
	if music.get_override_depth() > 0:
		var saved: MusicCue = music.get_saved_cue()
		lines.append("Restores: %s" % (saved.title if saved != null else "silence"))
	if music.has_pending_transition():
		lines.append("Queued: %s in %.2f s" % [music.get_pending_cue().title, music.get_pending_delay()])
	if music.get_held_cue() != null:
		lines.append("After the cue: %s" % music.get_held_cue().title)
	return "\n".join(lines)


func _build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(6, 6)
	panel.size = Vector2(628, 348)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.1, 0.92)
	style.set_border_width_all(1)
	style.border_color = Color(0.6, 0.65, 0.8)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 10)
	panel.add_child(columns)

	var tracks := VBoxContainer.new()
	tracks.add_theme_constant_override(&"separation", 1)
	tracks.custom_minimum_size = Vector2(250, 0)
	columns.add_child(tracks)
	tracks.add_child(_label("SOUNDTRACK (debug, F4 closes)", Color(1, 0.88, 0.45)))
	for cue: MusicCue in music.manifest.get_cues():
		var button: Button = _button(cue.get_label(), _on_track.bind(cue))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_track_buttons[cue.key] = button
		tracks.add_child(button)

	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_row([
		_button("Play", _on_play), _button("Pause", music.pause),
		_button("Resume", music.resume), _button("Stop", func() -> void: music.stop()),
	]))
	_info = _label("", Color(0.75, 0.9, 1))
	_info.custom_minimum_size = Vector2(0, 84)
	right.add_child(_info)

	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.05
	_volume.value = music.music_volume
	_volume.custom_minimum_size = Vector2(140, 12)
	_volume.focus_mode = Control.FOCUS_NONE
	_volume.value_changed.connect(music.set_music_volume)
	_mute = CheckBox.new()
	_mute.text = "Mute"
	_mute.button_pressed = music.muted
	_mute.focus_mode = Control.FOCUS_NONE
	_mute.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_mute.toggled.connect(music.set_muted)
	right.add_child(_row([_label("Music volume", Color.WHITE), _volume, _mute]))

	right.add_child(_label("Combat", Color(1, 0.88, 0.45)))
	right.add_child(_row([
		_button("Explore", func() -> void: music.play(&"150th_street", AUDITION_FADE, 0.0, 0.0, true)),
		_button("> Combat", func() -> void: music.enter_battle(&"")),
		_button("> Boss", func() -> void: music.enter_battle(music.config.boss_cue)),
	]))
	right.add_child(_row([
		_button("Victory", func() -> void: music.end_battle(true)),
		_button("Defeat", func() -> void: music.end_battle(false)),
		_button("Continue", func() -> void: music.play_confirmation(music.config.continue_cue)),
		_button("To title", func() -> void: music.play_confirmation(music.config.return_to_title_cue)),
	]))

	right.add_child(_label("Final boss: %s" % SUITE, Color(1, 0.88, 0.45)))
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	var suite_row: Array[Control] = []
	for i: int in movements.size():
		var movement: MusicCue = movements[i]
		if i == 0:
			suite_row.append(_button(movement.movement, func() -> void: music.enter_battle(movement)))
		else:
			suite_row.append(_button("> " + movement.movement, func() -> void: music.queue_transition(movement)))
	suite_row.append(_button("Win (silence)", func() -> void: music.end_battle(true, false)))
	right.add_child(_row(suite_row))
	right.add_child(_label("I starts the fight and leads into II when it ends. > II and\n> III switch on the next phrase: 4 bars at 86 BPM, 8 at 172.", Color(0.7, 0.7, 0.8)))


func _on_track(cue: MusicCue) -> void:
	_selected = cue
	_on_play()


func _on_play() -> void:
	if _selected == null:
		_selected = music.get_current_cue()
	if _selected == null:
		return
	if _selected.loop:
		music.play(_selected, AUDITION_FADE, 0.0, 0.0, true)
	else:
		music.play_one_shot(_selected, 0.3)


func _row(children: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	for child: Control in children:
		row.add_child(child)
	return row


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.25, 0.28, 0.4, 0.9) if state == &"hover" else Color(0.14, 0.16, 0.24, 0.9)
		box.content_margin_left = 4
		box.content_margin_right = 4
		box.content_margin_top = 1
		box.content_margin_bottom = 1
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	return button


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	return label


static func _clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
