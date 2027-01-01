class_name MusicManagerNode
extends Node
## Plays the soundtrack. Registered as the [code]MusicManager[/code] autoload
## (ADR 0009), so music keeps playing across scene changes.
##
## Cues come from [MusicManifest] ([code]assets/music/v3/cues.json[/code]) and are
## named by key, number or title. Game code asks for music by intent and never
## touches audio paths:
## [codeblock]
## MusicManager.play(&"150th_street")          # no-op if it's already playing
## MusicManager.enter_battle(&"")              # saves exploration, plays On Sight
## MusicManager.end_battle(true)               # restores exploration where it was
## MusicManager.queue_transition(&"thicker_than_blood_ii_collateral_damage")
## [/codeblock]
##
## Two [AudioStreamPlayer]s on the [code]Music[/code] bus crossfade. Fades,
## aligned transitions and one-shot endings all advance in [method advance],
## which [method _process] calls every frame; tests turn processing off and
## call it themselves.

## A cue started playing (it may still be fading in).
signal cue_started(key: StringName)
## A cue stopped (after any fade out).
signal cue_stopped(key: StringName)
## A non-looping cue reached its end.
signal one_shot_finished(key: StringName)
## A transition queued with [method queue_transition] happened.
signal transition_fired(key: StringName)
## Music volume or mute changed.
signal settings_changed

## Where [method queue_transition] switches.
enum Align {
	NOW, ## Immediately.
	BEAT, ## On the next beat of the current cue.
	BAR, ## On the next bar line.
	PHRASE, ## On the next phrase boundary (see [member MusicConfig.phrase_bars]).
}

const BUS: StringName = &"Music"
const DEFAULT_CONFIG: MusicConfig = preload("res://data/music/music_config.tres")
const SETTINGS_PATH: String = "user://settings.cfg"
const SETTINGS_SECTION: String = "audio"
const SILENT_DB: float = -80.0
## Pass as a fade to use the config's ordinary crossfade.
const DEFAULT_FADE: float = -1.0
## Pass as [code]from_position[/code] to continue a cue where it last stopped.
const RESUME: float = -1.0
## Boundaries closer than this count as "now".
const BOUNDARY_EPSILON: float = 0.02
## Real seconds [method quit_game] gives the audio thread to drop a stopped
## playback before the engine tears down.
const QUIT_SETTLE: float = 0.2


## One of the two players and what it's doing.
class Channel:
	var player: AudioStreamPlayer
	var cue: MusicCue
	## Linear amplitude now, and where the current fade is heading.
	var gain: float = 0.0
	var target: float = 0.0
	var fade_from: float = 0.0
	var fade_time: float = 0.0
	var fade_elapsed: float = 0.0
	## Stop and free the channel when a fade out reaches silence.
	var stop_at_end: bool = false
	var one_shot: bool = false
	## Seconds played since it started, not counting pauses.
	var elapsed: float = 0.0

	func is_busy() -> bool:
		return cue != null

	func fade_to(to: float, seconds: float, stop: bool) -> void:
		fade_from = gain
		target = to
		stop_at_end = stop
		fade_elapsed = 0.0
		fade_time = maxf(seconds, 0.0)
		if fade_time == 0.0:
			gain = target
		apply()

	## Advances the fade. Returns true when a fade out has finished.
	func step(delta: float) -> bool:
		elapsed += delta
		if gain != target and fade_time > 0.0:
			fade_elapsed = minf(fade_elapsed + delta, fade_time)
			gain = lerpf(fade_from, target, fade_elapsed / fade_time)
			apply()
		return stop_at_end and gain == target

	func apply() -> void:
		player.volume_db = maxf(linear_to_db(gain), SILENT_DB) if gain > 0.0 else SILENT_DB


## A cue to come back to: what played before an override.
class Saved:
	var cue: MusicCue
	var position: float = 0.0
	var volume_db: float = 0.0


## A request waiting for something: a beat-aligned transition, or a cue
## asked for while a confirmation cue finishes.
class Request:
	var cue: MusicCue
	var fade: float = 0.0
	var volume_db: float = 0.0
	var from_position: float = 0.0
	## Seconds left before an aligned transition fires.
	var remaining: float = 0.0
	var align: Align = Align.NOW


var manifest: MusicManifest
var config: MusicConfig = DEFAULT_CONFIG
## Where volume and mute are saved. Tests use their own file.
var settings_path: String = SETTINGS_PATH
## 0 to 1, applied to the Music bus.
var music_volume: float = 1.0
var muted: bool = false

var _channels: Array[Channel] = []
var _active: int = 0
## The cue the game asked for and is (or will soon be) hearing; null for
## silence. Separate from what's fading out.
var _current: MusicCue
var _current_volume_db: float = 0.0
var _overrides: Array[Saved] = []
## Where looping cues were when they last stopped, for RESUME.
var _positions: Dictionary[StringName, float] = {}
var _pending: Request
var _held: Request
## What follows [member _opening] when it plays out ([method play_then]).
var _opening: MusicCue
var _following: MusicCue
var _holding: bool = false
var _paused: bool = false
var _ready_done: bool = false
## A repeatable passage (ADR 0021): while [member _loop_cue] plays, reaching
## the end of bar [member _loop_to] goes back to the start of bar
## [member _loop_from] (bars counted from 1).
var _loop_cue: MusicCue
var _loop_from: int = 0
var _loop_to: int = 0
## A jump to bar [member _jump_bar] of [member _jump_cue] at the music
## position [member _jump_at] (the next bar line when it was asked for).
var _jump_cue: MusicCue
var _jump_bar: int = 0
var _jump_at: float = 0.0


func _init(manifest_path: String = MusicManifest.DEFAULT_PATH) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	manifest = MusicManifest.load_from(manifest_path)
	if manifest_path == MusicManifest.DEFAULT_PATH:
		manifest.include(MusicManifest.AUDITION_PATH)
		manifest.include(MusicManifest.PT09_PATH)
		manifest.include(MusicManifest.MARLOWES_PATH)
		manifest.include(MusicManifest.LAMB_CHOP_PATH)
		manifest.include(MusicManifest.TITLE_PATH)
	for error: String in manifest.get_errors():
		push_error("Music manifest: %s" % error)


func _ready() -> void:
	ensure_bus()
	for i: int in 2:
		var channel := Channel.new()
		channel.player = AudioStreamPlayer.new()
		channel.player.name = "Channel%d" % i
		channel.player.bus = BUS
		channel.player.volume_db = SILENT_DB
		channel.player.finished.connect(_on_player_finished.bind(channel))
		add_child(channel.player)
		_channels.append(channel)
	load_settings()
	_ready_done = true


func _process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	# Let go of the streams so nothing is left playing when the game quits.
	for channel: Channel in _channels:
		channel.player.stop()
		channel.player.stream = null
		channel.cue = null
	_current = null


# ---- queries ---------------------------------------------------------------

## The cue playing (or fading in) now; null for silence.
func get_current_cue() -> MusicCue:
	return _current


## The current cue's key, or empty for silence.
func get_current_key() -> StringName:
	return _current.key if _current != null else &""


func is_playing(ref: Variant = null) -> bool:
	if _current == null:
		return false
	return ref == null or manifest.get_cue(ref) == _current


func is_paused() -> bool:
	return _paused


## Seconds into the current cue (within its loop); 0 in silence.
func get_position() -> float:
	var channel: Channel = _current_channel()
	return channel.player.get_playback_position() if channel != null else 0.0


## How many saved cues [method pop_override] can restore.
func get_override_depth() -> int:
	return _overrides.size()


## The cue [method pop_override] would restore, or null (also for silence).
func get_saved_cue() -> MusicCue:
	return (_overrides.back() as Saved).cue if not _overrides.is_empty() else null


func has_pending_transition() -> bool:
	return _pending != null


## The cue a queued transition will switch to, or null.
func get_pending_cue() -> MusicCue:
	return _pending.cue if _pending != null else null


## Seconds until the queued transition fires; -1 with none.
func get_pending_delay() -> float:
	return _pending.remaining if _pending != null else -1.0


## A cue requested while a confirmation cue plays, waiting for it to end.
func get_held_cue() -> MusicCue:
	return _held.cue if _held != null else null


## How many players are making sound, including ones fading out.
func get_busy_channel_count() -> int:
	var count: int = 0
	for channel: Channel in _channels:
		if channel.is_busy():
			count += 1
	return count


## The players, for tests and the audition panel.
func get_players() -> Array[AudioStreamPlayer]:
	var players: Array[AudioStreamPlayer] = []
	for channel: Channel in _channels:
		players.append(channel.player)
	return players


## The file played for [param cue]: the manifest's render, except that the title
## cue uses [member MusicConfig.title_render] when one is set.
func get_render_path(cue: MusicCue) -> String:
	if cue.key == config.title_cue and not config.title_render.is_empty():
		return config.title_render
	return cue.path


## Linear volume of the current cue's player (0 to 1, before the bus).
func get_current_gain() -> float:
	var channel: Channel = _current_channel()
	return channel.gain if channel != null else 0.0


# ---- playback ----------------------------------------------------------------

## Plays [param ref] (a key, number or title), crossfading from whatever is
## playing. Asking for the cue that's already playing never restarts it; it
## only moves to [param volume_db]. Returns false, changing nothing, for an
## unknown cue. While a confirmation cue plays, the request waits for it to
## end unless [param force] is set.
func play(ref: Variant, fade: float = DEFAULT_FADE, volume_db: float = 0.0,
		from_position: float = 0.0, force: bool = false) -> bool:
	var cue: MusicCue = _resolve(ref)
	if cue == null:
		return false
	fade = _fade_or_default(fade)
	if _holding and not force:
		if _current == cue:
			return true
		_held = _request(cue, fade, volume_db, from_position)
		return true
	if force:
		_release_hold()
	_cancel_pending()
	_switch(cue, fade, volume_db, from_position)
	return true


## Plays [param opening] once, at once, and [param bed] when it has played
## out. Anything else that starts or stops the music first cancels the bed.
func play_then(opening: Variant, bed: Variant, fade: float = DEFAULT_FADE, volume_db: float = 0.0) -> bool:
	if not play(opening, fade, volume_db, 0.0, true):
		return false
	_opening = _current
	_following = manifest.get_cue(bed)
	return true


## Same as [method play]; reads better where a crossfade is the point.
func crossfade(ref: Variant, seconds: float, volume_db: float = 0.0) -> bool:
	return play(ref, seconds, volume_db)


## Fades the music out to silence.
func stop(fade: float = DEFAULT_FADE) -> void:
	fade = _fade_or_default(fade)
	_cancel_pending()
	_release_hold()
	_held = null
	_opening = null
	_following = null
	for channel: Channel in _channels:
		if channel.is_busy():
			_fade_out(channel, fade)
	_current = null


## Jumps the current cue to [param seconds]. A queued transition keeps its
## boundary in the music, not in time, so its countdown is worked out again.
func seek(seconds: float) -> void:
	var channel: Channel = _current_channel()
	if channel == null:
		return
	channel.player.seek(clampf(seconds, 0.0, channel.cue.get_length()))
	channel.elapsed = seconds
	if _pending != null:
		_pending.remaining = get_time_to_boundary(_pending.align)


## Freezes the music where it is, fades and queued transitions included.
func pause() -> void:
	_paused = true
	for channel: Channel in _channels:
		channel.player.stream_paused = true


func resume() -> void:
	_paused = false
	for channel: Channel in _channels:
		channel.player.stream_paused = false


## Plays a non-looping cue once, fading out what plays over [param fade_out].
## Asking again while it plays does nothing, so it's heard exactly once.
## Afterwards there's silence. With [param hold], cues asked for while it
## plays wait for it to finish, so a confirmation sound can carry over a scene
## change without the next scene's music cutting it off.
func play_one_shot(ref: Variant, fade_out: float = DEFAULT_FADE, hold: bool = false) -> bool:
	var cue: MusicCue = _resolve(ref)
	if cue == null:
		return false
	if _current == cue:
		return true
	if cue.loop:
		push_warning("Music: %s loops; playing it as a one-shot anyway" % cue.key)
	_cancel_pending()
	_release_hold()
	_held = null
	_switch(cue, 0.0, 0.0, 0.0, _fade_or_default(fade_out))
	var channel: Channel = _current_channel()
	if channel == null:
		return false
	channel.one_shot = true
	_holding = hold
	return true


## Saves what's playing and where, then plays [param ref] over it.
## [method pop_override] brings the saved music back. Overrides nest.
func push_override(ref: Variant, fade: float = DEFAULT_FADE, volume_db: float = 0.0) -> bool:
	var cue: MusicCue = _resolve(ref)
	if cue == null:
		return false
	var saved := Saved.new()
	var channel: Channel = _current_channel()
	if channel != null and not channel.one_shot:
		saved.cue = _current
		saved.position = channel.player.get_playback_position()
		saved.volume_db = _current_volume_db
	elif _held != null:
		# A fight during a confirmation cue: come back to what was waiting.
		saved.cue = _held.cue
		saved.position = _held.from_position
		saved.volume_db = _held.volume_db
		_held = null
	_overrides.append(saved)
	return play(cue, fade, volume_db, 0.0, true)


## Brings back the music saved by the last [method push_override], from where
## it was. Returns false if nothing was saved.
func pop_override(fade: float = DEFAULT_FADE) -> bool:
	if _overrides.is_empty():
		return false
	var saved: Saved = _overrides.pop_back() as Saved
	if saved.cue == null:
		stop(fade)
	else:
		play(saved.cue, fade, saved.volume_db, saved.position, true)
	return true


## Forgets every saved override, so nothing is restored.
func clear_overrides() -> void:
	_overrides.clear()


## Queues a switch to [param ref] on the next [param align] boundary of the
## current cue, for story- and combat-driven changes such as final boss
## phases. The new cue starts from its top on the downbeat. Inside a suite,
## phrases are counted at the suite's slowest tempo, so double-time movements
## get twice as many bars per phrase and the switch lands on the same beat.
## A later request replaces an earlier one; asking for the same cue again
## keeps the original timing. With nothing playing it starts at once.
func queue_transition(ref: Variant, align: Align = Align.PHRASE, fade: float = 0.0) -> bool:
	var cue: MusicCue = _resolve(ref)
	if cue == null:
		return false
	if _pending != null and _pending.cue == cue:
		return true
	if _current == cue:
		_cancel_pending()
		return true
	var request: Request = _request(cue, fade, 0.0, 0.0)
	request.align = align
	request.remaining = get_time_to_boundary(align)
	_release_hold()
	_held = null
	_pending = request
	if request.remaining <= 0.0:
		_fire_pending()
	return true


## Drops a queued transition.
func cancel_transition() -> void:
	_cancel_pending()


## Seconds from now to the next [param align] boundary of the current cue.
func get_time_to_boundary(align: Align) -> float:
	if _current == null or align == Align.NOW:
		return 0.0
	var unit: float = get_boundary_seconds(_current, align)
	if unit <= 0.0:
		return 0.0
	var position: float = get_position()
	var next: float = ceilf(position / unit) * unit
	var wait: float = next - position
	return 0.0 if wait < BOUNDARY_EPSILON else wait


## Length of one [param align] unit of [param cue], in seconds.
func get_boundary_seconds(cue: MusicCue, align: Align) -> float:
	match align:
		Align.BEAT:
			return cue.get_beat_seconds()
		Align.BAR:
			return cue.get_bar_seconds()
		Align.PHRASE:
			return get_phrase_bars(cue) * cue.get_bar_seconds()
	return 0.0


## Bars in one phrase of [param cue]: [member MusicConfig.suite_phrase_bars]
## scaled by tempo inside a suite (4 at 86 BPM, 8 at 172 BPM), otherwise
## [member MusicConfig.phrase_bars].
func get_phrase_bars(cue: MusicCue) -> int:
	if cue.is_in_suite():
		var base: float = manifest.get_suite_base_bpm(cue.suite)
		if base > 0.0:
			return maxi(1, roundi(config.suite_phrase_bars * cue.bpm / base))
	return maxi(1, config.phrase_bars)


# ---- game-level helpers ------------------------------------------------------

## Title music: the configured title cue, quieter than gameplay.
func play_title() -> bool:
	return play(config.title_cue, config.title_fade, config.title_volume_db)


## A place's music, such as a level's. Empty keeps what's playing (interiors
## inherit the street's music). Continues a cue from where it last stopped,
## so stepping into a place with its own music and back out doesn't restart
## the street.
func play_area(ref: Variant) -> bool:
	if ref is StringName and (ref as StringName).is_empty():
		return true
	var cue: MusicCue = _resolve(ref)
	if cue == null:
		return false
	var fade: float = config.title_fade if _current == cue else config.crossfade
	return play(cue, fade, 0.0, RESUME)


## A fight begins: saves exploration and where it was, then plays
## [param ref] (empty for the regular battle cue) quickly.
func enter_battle(ref: Variant = &"") -> bool:
	var battle: Variant = ref
	if ref == null or (ref is StringName and (ref as StringName).is_empty()):
		battle = config.battle_cue
	return push_override(battle, config.battle_fade)


## A fight is over. Won with [param restore]: exploration comes back from
## where it was. Won without: silence, and nothing is restored (the final
## battle). Lost: straight into the Game Over cue; exploration is never heard.
func end_battle(won: bool, restore: bool = true) -> void:
	if not won:
		clear_overrides()
		play_game_over()
	elif restore:
		if not pop_override(config.victory_fade):
			stop(config.victory_fade)
	else:
		clear_overrides()
		stop(config.aligned_fade)


## The Game Over cue, once.
func play_game_over() -> bool:
	return play_one_shot(config.game_over_cue, config.defeat_fade)


## A menu confirmation cue (Continue or Return to Title): the rest of the
## Game Over piano fades over 120 ms, the cue plays once and whatever the next
## scene asks for starts when it ends. Never blocks input.
func play_confirmation(ref: Variant) -> bool:
	return play_one_shot(ref, config.confirmation_fade, true)


## Quits without leaving a playback alive on the audio thread. Quitting while
## a cue plays leaks the stream and its playback (the engine releases them
## only on a later mix), so stop first and give it that mix.
func quit_game() -> void:
	stop(0.0)
	await get_tree().create_timer(QUIT_SETTLE, true, false, true).timeout
	get_tree().quit()


# ---- settings ----------------------------------------------------------------

func set_music_volume(linear: float) -> void:
	music_volume = clampf(linear, 0.0, 1.0)
	_apply_settings()
	save_settings()


func set_muted(value: bool) -> void:
	muted = value
	_apply_settings()
	save_settings()


func load_settings() -> void:
	var file := ConfigFile.new()
	if not settings_path.is_empty() and file.load(settings_path) == OK:
		music_volume = clampf(float(file.get_value(SETTINGS_SECTION, "music_volume", 1.0)), 0.0, 1.0)
		muted = bool(file.get_value(SETTINGS_SECTION, "music_muted", false))
	_apply_settings()


func save_settings() -> void:
	if settings_path.is_empty():
		return
	var file := ConfigFile.new()
	file.load(settings_path)  # Keep other sections; missing is fine.
	file.set_value(SETTINGS_SECTION, "music_volume", music_volume)
	file.set_value(SETTINGS_SECTION, "music_muted", muted)
	var err: Error = file.save(settings_path)
	if err != OK:
		push_warning("Music: couldn't save settings to %s: %s" % [settings_path, error_string(err)])


## Makes sure the Music bus exists (it's in default_bus_layout.tres; this
## covers a layout without it).
static func ensure_bus() -> int:
	var index: int = AudioServer.get_bus_index(BUS)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, &"Master")
	return index


# ---- time --------------------------------------------------------------------

## Moves fades, queued transitions and one-shot endings on by [param delta]
## seconds. Does nothing while paused.
func advance(delta: float) -> void:
	if _paused or not _ready_done:
		return
	for channel: Channel in _channels:
		if not channel.is_busy():
			continue
		if channel.step(delta):
			_release(channel)
		elif channel.one_shot and channel.elapsed >= channel.cue.get_length():
			_finish_one_shot(channel)
		elif not channel.cue.loop and channel.elapsed >= channel.cue.get_length():
			_finish_once(channel)
	_hand_over_after_confirmation()
	_advance_sections()
	if _pending != null:
		_pending.remaining -= delta
		if _pending.remaining <= 0.0:
			_fire_pending()


# ---- sections (the final battle's holds) -------------------------------------

## Repeats bars [param from_bar] to [param to_bar] (counted from 1) of the
## cue playing now while it plays: the holds the score's notes ask for in a
## long movement. Cleared by [method clear_section_loop], a jump, or another
## cue starting.
func set_section_loop(from_bar: int, to_bar: int) -> void:
	if _current == null or from_bar < 1 or to_bar < from_bar:
		clear_section_loop()
		return
	_loop_cue = _current
	_loop_from = from_bar
	_loop_to = to_bar


func clear_section_loop() -> void:
	_loop_cue = null
	_loop_from = 0
	_loop_to = 0


func has_section_loop() -> bool:
	return _loop_cue != null and _loop_cue == _current


## Moves the cue playing now to the start of bar [param bar] (from 1) at its
## next bar line, and lets it play on from there (the lead into the next
## movement, or the ending cadence). Clears any section loop.
func jump_to_bar(bar: int) -> void:
	clear_section_loop()
	if _current == null:
		return
	var unit: float = _current.get_bar_seconds()
	var now: float = get_music_time()
	if unit <= 0.0 or now >= (bar - 1) * unit - BOUNDARY_EPSILON:
		return
	_jump_cue = _current
	_jump_bar = bar
	_jump_at = ceilf(now / unit - BOUNDARY_EPSILON) * unit


func has_pending_jump() -> bool:
	return _jump_cue != null and _jump_cue == _current


func cancel_jump() -> void:
	_jump_cue = null
	_jump_bar = 0


## The bar playing now, counted from 1 (0 in silence).
func get_bar() -> int:
	if _current == null or _current.get_bar_seconds() <= 0.0:
		return 0
	return floori(get_music_time() / _current.get_bar_seconds() + BOUNDARY_EPSILON) + 1


## Seconds into the current cue by the music clock (time played since it
## started, kept by the manager, so it also runs where audio is silent).
func get_music_time() -> float:
	var channel: Channel = _current_channel()
	if channel == null:
		return 0.0
	var length: float = channel.cue.get_length()
	return fposmod(channel.elapsed, length) if channel.cue.loop and length > 0.0 else channel.elapsed


func _advance_sections() -> void:
	if _current == null:
		return
	var unit: float = _current.get_bar_seconds()
	if unit <= 0.0:
		return
	if has_pending_jump() and get_music_time() >= _jump_at - BOUNDARY_EPSILON:
		var to: float = (_jump_bar - 1) * unit
		cancel_jump()
		seek(to)
		return
	if has_section_loop() and get_music_time() >= _loop_to * unit - BOUNDARY_EPSILON:
		seek(get_music_time() - (_loop_to - _loop_from + 1) * unit)


# ---- internals ---------------------------------------------------------------

func _resolve(ref: Variant) -> MusicCue:
	var cue: MusicCue = manifest.get_cue(ref)
	if cue == null:
		push_warning("Music: no cue %s" % str(ref))
	return cue


func _fade_or_default(fade: float) -> float:
	return config.crossfade if fade < 0.0 else fade


func _request(cue: MusicCue, fade: float, volume_db: float, from_position: float) -> Request:
	var request := Request.new()
	request.cue = cue
	request.fade = fade
	request.volume_db = volume_db
	request.from_position = from_position
	return request


func _current_channel() -> Channel:
	if _current == null or _channels.is_empty():
		return null
	var channel: Channel = _channels[_active]
	return channel if channel.cue == _current else null


## Makes [param cue] the current music. Already current: just moves its
## volume. Still fading out on the other player (an interrupted crossfade):
## brings that one back up instead of starting over. Otherwise starts it on
## the free player, cutting anything still fading out there.
func _switch(cue: MusicCue, fade_in: float, volume_db: float, from_position: float,
		fade_out: float = -1.0) -> void:
	if fade_out < 0.0:
		fade_out = fade_in
	_opening = null
	_following = null
	var target: float = db_to_linear(volume_db)
	var active: Channel = _channels[_active]
	var other: Channel = _channels[1 - _active]
	_current_volume_db = volume_db
	if active.cue == cue and active.player.playing:
		active.fade_to(target, fade_in, false)
		_current = cue
		return
	if other.cue == cue and other.player.playing and not other.one_shot:
		other.fade_to(target, fade_in, false)
		if active.is_busy():
			_fade_out(active, fade_out)
		_active = 1 - _active
		_current = cue
		return
	if other.is_busy():
		_release(other)
	if active.is_busy():
		_fade_out(active, fade_out)
	_start(other, cue, from_position, target, fade_in)
	_active = 1 - _active
	_current = cue


func _start(channel: Channel, cue: MusicCue, from_position: float, target: float, fade_in: float) -> void:
	var path: String = get_render_path(cue)
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		push_error("Music: couldn't load %s" % path)
		return
	if from_position == RESUME:
		from_position = float(_positions.get(cue.key, 0.0))
	var length: float = cue.get_length()
	if cue.loop and length > 0.0:
		from_position = fposmod(from_position, length)
	else:
		from_position = clampf(from_position, 0.0, length)
	channel.cue = cue
	channel.one_shot = false
	channel.elapsed = from_position
	channel.gain = 0.0 if fade_in > 0.0 else target
	channel.player.stream = stream
	channel.player.stream_paused = _paused
	channel.fade_to(target, fade_in, false)
	channel.player.play(from_position)
	cue_started.emit(cue.key)


func _fade_out(channel: Channel, seconds: float) -> void:
	if seconds <= 0.0:
		_release(channel)
	else:
		channel.fade_to(0.0, seconds, true)


## Stops a player for good, remembering where a looping cue was.
func _release(channel: Channel) -> void:
	var cue: MusicCue = channel.cue
	if cue == null:
		return
	if cue.loop:
		_positions[cue.key] = channel.player.get_playback_position()
	channel.player.stop()
	channel.cue = null
	channel.one_shot = false
	channel.gain = 0.0
	channel.target = 0.0
	channel.stop_at_end = false
	channel.apply()
	if _current == cue and _channels[_active] == channel:
		_current = null
	cue_stopped.emit(cue.key)


func _finish_one_shot(channel: Channel) -> void:
	var cue: MusicCue = channel.cue
	if cue == null:
		return
	_release(channel)
	one_shot_finished.emit(cue.key)
	var held: Request = _held
	_release_hold()
	_held = null
	if held != null and _current == null:
		_switch(held.cue, held.fade, held.volume_db, held.from_position)


## Return to Title ends on seconds of near silence. Whatever the title has
## asked for comes in at [member MusicConfig.return_to_title_handover] rather
## than at the end of the file, so there is no gap. The master is untouched.
func _hand_over_after_confirmation() -> void:
	var channel: Channel = _current_channel()
	if _held == null or channel == null or not channel.one_shot \
			or channel.cue.key != config.return_to_title_cue \
			or channel.elapsed < config.return_to_title_handover:
		return
	var cue: MusicCue = channel.cue
	var held: Request = _held
	_release_hold()
	_held = null
	# No longer a one-shot: it has been heard, and must not finish twice.
	channel.one_shot = false
	one_shot_finished.emit(cue.key)
	_switch(held.cue, held.fade, held.volume_db, held.from_position)


func _on_player_finished(channel: Channel) -> void:
	if channel.one_shot:
		_finish_one_shot(channel)
	elif channel.cue != null and not channel.cue.loop:
		_finish_once(channel)


## A cue that plays once (not a one-shot) reached its end. A suite movement
## that doesn't loop leads straight into the next one, unless a transition is
## already queued: I. Just Business builds into II. Collateral Damage, which
## loops. The last movement (III. His Father's Son) resolves into silence.
func _finish_once(channel: Channel) -> void:
	var cue: MusicCue = channel.cue
	if cue == null:
		return
	var was_current: bool = _current == cue and _channels[_active] == channel
	var bed: MusicCue = _following if cue == _opening else null
	_release(channel)
	if not was_current or _pending != null:
		return
	if bed != null:
		_switch(bed, config.bed_fade, _current_volume_db, 0.0)
		return
	var next: MusicCue = manifest.get_next_movement(cue)
	if next != null:
		_switch(next, 0.0, _current_volume_db, 0.0, 0.0)
		transition_fired.emit(next.key)


func _fire_pending() -> void:
	var request: Request = _pending
	_pending = null
	_switch(request.cue, request.fade, request.volume_db, 0.0, maxf(request.fade, config.aligned_fade))
	transition_fired.emit(request.cue.key)


func _cancel_pending() -> void:
	_pending = null


func _release_hold() -> void:
	_holding = false


func _apply_settings() -> void:
	var index: int = ensure_bus()
	AudioServer.set_bus_volume_db(index, linear_to_db(music_volume) if music_volume > 0.0 else SILENT_DB)
	AudioServer.set_bus_mute(index, muted or music_volume <= 0.0)
	settings_changed.emit()
