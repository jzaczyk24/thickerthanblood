class_name BossHud
extends Control
## The Gantry Plaza overlay on the combat scene (ADR 0021): one health bar
## per movement (the current one live, broken ones empty, later ones full),
## the movement's title, the expression portraits (Sergio left, Volkov
## right, eight beats in order), Volkov's announced move and who it's aimed
## at (in words, never color alone), and the stall report with its way out.
## It also keeps the score in step: each movement's cue, its repeatable
## passage, the transition at the next bar line when a bar breaks, the
## victory cadence, and nothing left queued after a defeat.
##
## [CombatScene] adds it when the fight has a [BossKit].

## The player picked an option on the stall report: &"keep", &"retry" or
## &"leave" (back to Queens, the pre-fight save).
signal stall_choice(choice: StringName)

const PORTRAIT_SIZE := Vector2(56, 56)
const BAR_SIZE := Vector2(86, 5)
## Where the overlay begins; the action log above it has to end by here.
const TOP: float = 85.0
## Width the announced move wraps at, short of Volkov's portrait (x 300).
const INTENT_WIDTH: float = 280.0
## The column's left margin; on a swapped field it sits this far from the right.
const MARGIN: float = 12.0
const ALERT := Color(1, 0.45, 0.35)
const TITLE := Color(1, 0.88, 0.45)
const STALL_OPTIONS: PackedStringArray = ["Keep fighting", "Retry from the pre-fight save", "Return to Queens"]
const STALL_CHOICES: Array[StringName] = [&"keep", &"retry", &"leave"]
## Seconds the left portrait stays on Alex before Sergio's smile (III).
const ALEX_CUT: float = 1.2

var combat: CombatScene
var kit: BossKit
## Drive the music (off in tests that check the HUD alone).
var drive_music: bool = true
var _bars: Array[ProgressBar] = []
var _bar_labels: Array[Label] = []
var _plate: ColorRect
var _title: Label
var _intent: Label
## What's on him right now: his statuses, an opening, a disrupted plan.
var _state: Label
var _staging: Label
var _sergio_face: TextureRect
var _viktor_face: TextureRect
var _marks: Dictionary[Combatant, Label] = {}
## The column's left edge: the left of the screen, or the right when the
## party stands on the left.
var _left: float = MARGIN
var _stall: PanelContainer
var _stall_text: Label
var _stall_menu: Label
var _stall_pick: int = 0
var _guard := PressGuard.new()
var _won: bool = false
var _staging_left: float = 0.0
var _alex_left: float = 0.0


## Builds the overlay for [param boss] on [param scene].
func setup(scene: CombatScene, boss: BossKit) -> void:
	combat = scene
	kit = boss
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	kit.phase_changed.connect(_on_phase_changed)
	kit.beat_changed.connect(_on_beat_changed)
	kit.stalled.connect(_on_stalled)
	combat.battle.action_resolved.connect(func(_a: BattleAction) -> void: refresh())
	combat.battle.turn_started.connect(func(_c: Combatant) -> void: refresh())
	combat.battle.ended.connect(_on_ended)
	_on_beat_changed(kit.beat)
	var opening: PackedStringArray = kit.take_queued_lines()
	if not opening.is_empty():
		show_staging(opening)
	refresh()


func _build() -> void:
	var mirrored: bool = combat.mirrored_field
	_left = 640.0 - MARGIN - INTENT_WIDTH if mirrored else MARGIN
	var x: float = _left
	_plate = ColorRect.new()
	_plate.position = Vector2(x - 6.0, TOP)
	_plate.color = Color(0.045, 0.055, 0.15, 0.89)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_title = _label(TITLE, 10)
	_title.position = Vector2(x, 86)
	add_child(_title)
	for i: int in kit.phase_count():
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = BAR_SIZE
		bar.size = BAR_SIZE
		bar.position = Vector2(x + i * (BAR_SIZE.x + 6), 102)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.85, 0.3, 0.3)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.05, 0.05, 0.08)
		back.border_color = Color(0.6, 0.6, 0.7)
		back.set_border_width_all(1)
		bar.add_theme_stylebox_override(&"fill", fill)
		bar.add_theme_stylebox_override(&"background", back)
		add_child(bar)
		_bars.append(bar)
		var roman := _label(Color(0.8, 0.8, 0.85), 8)
		roman.text = kit.boss().phases[i].title.get_slice(" ", 0)
		roman.position = bar.position + Vector2(0, 5)
		add_child(roman)
		_bar_labels.append(roman)
	_intent = _label(ALERT, 9)
	_intent.position = Vector2(x, 122)
	_intent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intent.size.x = INTENT_WIDTH
	add_child(_intent)
	_state = _label(Color(0.85, 0.88, 1.0), 8)
	_state.position = Vector2(x, 134)
	add_child(_state)
	# Clear of the party's heads on a swapped field.
	_sergio_face = _portrait(Vector2(220 if mirrored else 300, 88))
	_viktor_face = _portrait(Vector2(284 if mirrored else 364, 88))
	_viktor_face.flip_h = false
	_staging = _label(Color(0.95, 0.95, 1), 10)
	_staging.position = Vector2(200, 146)
	_staging.size = Vector2(340, 28)
	_staging.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_staging.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_staging)
	for member: Combatant in combat.battle.party:
		var mark := _label(ALERT, 9)
		mark.text = "TARGET"
		# Beside them, on the boss's side.
		mark.position = combat.party_spot(member.slot) + Vector2(26 if mirrored else -66, -34)
		mark.visible = false
		add_child(mark)
		_marks[member] = mark
	_stall = PanelContainer.new()
	_stall.position = Vector2(120, 96)
	_stall.size = Vector2(400, 120)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.18, 0.97)
	style.border_color = Color.WHITE
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	_stall.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	_stall.add_child(column)
	_stall_text = _label(Color.WHITE, 10)
	_stall_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stall_text.custom_minimum_size = Vector2(380, 0)
	column.add_child(_stall_text)
	_stall_menu = _label(TITLE, 10)
	column.add_child(_stall_menu)
	_stall.visible = false
	add_child(_stall)


func _label(color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 1)
	return label


func _portrait(at: Vector2) -> TextureRect:
	var face := TextureRect.new()
	face.position = at
	face.size = PORTRAIT_SIZE
	face.custom_minimum_size = PORTRAIT_SIZE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(face)
	return face


## Whether [param x] is under the overlay's column, for keeping popups off it.
func covers(x: float) -> bool:
	if _left > MARGIN:
		return x > _plate.position.x - 40.0
	return x < _intent.position.x + INTENT_WIDTH


func bottom_edge() -> float:
	return _state.position.y + (_state.get_line_height() if not _state.text.is_empty() else 0)


# ---- state ------------------------------------------------------------------

## Redraws the bars, title, intent and target marks.
func refresh() -> void:
	if kit == null or kit.owner == null or combat.is_result_pending():
		return
	for i: int in _bars.size():
		var bar: ProgressBar = _bars[i]
		var max_hp: int = kit.boss().phases[i].character.base_stats.max_health
		bar.max_value = max_hp
		if i < kit.phase:
			bar.value = 0
		elif i == kit.phase:
			bar.max_value = kit.owner.state.get_max_health()
			bar.value = kit.owner.state.health
		else:
			bar.value = max_hp
		_bar_labels[i].text = kit.boss().phases[i].title.get_slice(" ", 0) + (" <" if i == kit.phase else "")
	_title.text = "%s  %d/%d" % [kit.phase_data().title, kit.owner.state.health, kit.owner.state.get_max_health()]
	var intent: String = kit.intent_text()
	var vk: VolkovKit = kit as VolkovKit
	if vk != null and not kit.owner.commitment.is_empty() \
			and (kit.owner.commitment["ability"] as AbilityData).id == &"volkov_initiative":
		intent += ". If it lands: " + vk.projected_names()
	if intent != "" and not kit.owner.commitment.is_empty():
		intent += " " + timing_text()
	_intent.text = ("! " + intent) if intent != "" else ""
	_state.text = state_text()
	# Under the announced move, however many lines it took.
	var lines: int = 1 if _intent.text.is_empty() else _intent.get_line_count()
	_intent.size = Vector2(INTENT_WIDTH, lines * _intent.get_line_height())
	_state.position.y = _intent.position.y + maxf(12.0, lines * _intent.get_line_height())
	_plate.size = Vector2(INTENT_WIDTH + 10, bottom_edge() - _plate.position.y + 3)
	var marked: Array[Combatant] = kit.marked()
	var area: bool = not kit.owner.commitment.is_empty() and marked.is_empty() \
			and (kit.owner.commitment["ability"] as AbilityData).target == AbilityData.Target.ALL_ENEMIES
	for member: Combatant in _marks:
		_marks[member].visible = not member.is_out() and (marked.has(member) or area)
		_marks[member].text = "TARGET" if marked.has(member) else "ALL"


## When an announced move can land, counted in party moves (the window the
## party has to answer it). Says when, never what to do about it.
func timing_text() -> String:
	var c: Dictionary = kit.owner.commitment
	if c.is_empty() or combat == null or combat.battle == null or combat.battle.firearms == null:
		return ""
	var left: int = int(c.get("at", 0)) + int(c.get("need", 0)) - combat.battle.firearms.party_decisions
	if left <= 0:
		return "(lands on his next turn)"
	return "(lands after %d more party move%s)" % [left, "" if left == 1 else "s"]


## The visible state of the boss: statuses by full name and (Volkov, I)
## how disrupted his Contingency Plan is. An opening shows on his name.
func state_text() -> String:
	var parts := PackedStringArray()
	var names := PackedStringArray()
	for effect: StatusEffect in kit.owner.statuses:
		names.append(effect.data.display_name.trim_prefix("PLACEHOLDER "))
	if not names.is_empty():
		parts.append("On him: " + ", ".join(names))
	var vk: VolkovKit = kit as VolkovKit
	if vk != null and kit.phase == 0 and vk.disruptions > 0:
		parts.append("plan disrupted x%d" % vk.disruptions)
	return "  ·  ".join(parts)


func show_staging(lines: PackedStringArray) -> void:
	_staging.text = "\n".join(lines)
	_staging_left = 3.0


func _process(delta: float) -> void:
	if _staging_left > 0.0:
		_staging_left -= delta
		if _staging_left <= 0.0:
			_staging.text = ""
	# The break's banners cover the portraits, so the cut to Alex only counts
	# down once they are gone; otherwise it is over before it can be seen.
	if _alex_left > 0.0 and not combat.is_banner_up():
		_alex_left -= delta
		if _alex_left <= 0.0:
			_on_beat_changed(kit.beat)
	if drive_music:
		_keep_music()


func _physics_process(_delta: float) -> void:
	if not _stall.visible:
		return
	if Input.is_action_just_pressed(&"move_down"):
		_stall_pick = wrapi(_stall_pick + 1, 0, STALL_OPTIONS.size())
		_draw_stall()
	elif Input.is_action_just_pressed(&"move_up"):
		_stall_pick = wrapi(_stall_pick - 1, 0, STALL_OPTIONS.size())
		_draw_stall()
	if _guard.take(&"interact"):
		choose_stall(_stall_pick)


# ---- portraits ----------------------------------------------------------------

func _on_beat_changed(beat: int) -> void:
	var data: BossKitData = kit.boss()
	if _alex_left > 0.0:
		return
	if beat < data.left_frames.size():
		_sergio_face.texture = load(data.left_frames[beat]) as Texture2D
	if beat < data.right_frames.size():
		_viktor_face.texture = load(data.right_frames[beat]) as Texture2D


## Stable data order (Sergio, Volkov), independent of screen placement.
func get_portraits() -> Array[Texture2D]:
	return [_sergio_face.texture, _viktor_face.texture] as Array[Texture2D]


func _on_phase_changed(index: int) -> void:
	refresh()
	if index == 2:
		# "Cut to Alex before the smile": Alex first, then Sergio's beat.
		for member: Combatant in combat.battle.party:
			if member.state.data.id == &"alex" and member.state.data.portrait != null:
				_sergio_face.texture = member.state.data.portrait
				_alex_left = ALEX_CUT
	if drive_music:
		_phase_music(index)


# ---- the stall report ------------------------------------------------------------

func _on_stalled(report: Dictionary) -> void:
	_stall_text.text = ("%s: no net progress for %d heal cycles. Your damage in that time: %d. What he recovered: %d. "
			+ "Break his defense, steal Second Opinion or save a burst for the gap between heals. Your pre-fight save is kept.") \
			% [report["phase"], report["cycles"], report["damage"], report["recovered"]]
	_stall_pick = 0
	_draw_stall()
	_stall.visible = true
	_guard.arm(&"interact")
	combat.held = true


func is_stall_showing() -> bool:
	return _stall.visible


func _draw_stall() -> void:
	var rows := PackedStringArray()
	for i: int in STALL_OPTIONS.size():
		rows.append(("> " if i == _stall_pick else "  ") + STALL_OPTIONS[i])
	_stall_menu.text = "\n".join(rows)


## Picks stall option [param index] (0 keep fighting, 1 retry, 2 return).
func choose_stall(index: int) -> void:
	_stall.visible = false
	combat.held = false
	kit.stall_report = {}
	stall_choice.emit(STALL_CHOICES[clampi(index, 0, STALL_CHOICES.size() - 1)])


# ---- the score ------------------------------------------------------------------

## Starts the current movement's cue if something else is playing (the
## lab; a story fight already started I through its encounter).
func start_music() -> void:
	if not drive_music:
		return
	var cue: StringName = kit.phase_data().music_cue
	if not MusicManager.is_playing(cue):
		MusicManager.play(cue, 0.3)


## The bar broke: I leads into II through its last four bars; II moves to
## III at the next bar line. Input never waits for the music.
func _phase_music(index: int) -> void:
	var next: StringName = kit.boss().phases[index].music_cue
	var before: BossPhaseData = kit.boss().phases[index - 1] if index > 0 else null
	MusicManager.clear_section_loop()
	if before != null and MusicManager.is_playing(before.music_cue) and before.cadence_bar > 0 \
			and MusicManager.get_bar() < before.cadence_bar:
		# I's own lead-in (bars 13-16) carries into II when it ends.
		MusicManager.jump_to_bar(before.cadence_bar)
	elif not MusicManager.is_playing(next):
		MusicManager.queue_transition(next, MusicManagerNode.Align.BAR)


## Keeps the movement's repeatable passage on while its cue plays.
func _keep_music() -> void:
	if _won or kit == null:
		return
	var p: BossPhaseData = kit.phase_data()
	if p.vamp_from_bar > 0 and MusicManager.is_playing(p.music_cue) and not MusicManager.has_section_loop() \
			and not MusicManager.has_pending_jump() and not MusicManager.has_pending_transition():
		MusicManager.set_section_loop(p.vamp_from_bar, p.vamp_to_bar)


func _on_ended(outcome: Battle.Outcome) -> void:
	_stall.visible = false
	combat.held = false
	if not drive_music:
		return
	_won = outcome == Battle.Outcome.VICTORY
	MusicManager.clear_section_loop()
	if _won:
		# The cadence is reserved for victory: from the next bar line it
		# plays out and resolves.
		var last: BossPhaseData = kit.phase_data()
		combat.keep_music_on_victory = true
		if MusicManager.is_playing(last.music_cue) and last.cadence_bar > 0:
			MusicManager.jump_to_bar(last.cadence_bar)
	else:
		MusicManager.cancel_transition()
		MusicManager.cancel_jump()
