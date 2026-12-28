class_name ResultsScreen
extends FieldMenuView
## What a fight paid, on James's menu art (docs/art05, "Menu and results",
## victory2.png and victory4.png): each fighter's XP and level, stat gains,
## money, items and unlocks. It only reads a [BattleResults] (ADR 0040) and
## pays nothing, so revealing, skipping or leaving it changes nothing.
##
## XP runs up over [member reveal_seconds], through every level on the way.
## What doesn't fit goes on a second details page (shoulders or left/right).

## Seconds the XP takes to run up.
const REVEAL_SECONDS: float = 1.6

const PANEL := Rect2(10, 26, 462, 300)
const REWARDS := Rect2(472, 14, 158, 312)
const PROMPT := Rect2(312, 318, 318, 34)
const REWARD_X: float = 485.0
const REWARD_WIDTH: float = 134.0
## The rewards column ends here.
const REWARD_BOTTOM: float = 314.0
## Widest a row's line of stat gains may be before the details page takes it.
const GAINS_WIDTH: float = 200.0
const RIGHT_X: float = 306.0
## Darker than the field menu's: the battle HUD under it must not read through.
const SHADE := Color(0.04, 0.02, 0.1, 0.94)

## 0 shows the final numbers at once.
var reveal_seconds: float = REVEAL_SECONDS
var results: BattleResults

var _notes := PackedStringArray()
var _unlocks := PackedStringArray()
var _progress: float = 0.0
var _page: int = 0
var _has_details: bool = false


static func earned_anything(record: BattleResults) -> bool:
	if record.money > 0 or not record.items.is_empty() or not record.unlocks.is_empty():
		return true
	return record.members.any(func(m: BattleResults.Member) -> bool: return m.xp_gained > 0)


## [param notes] are the fight's own closing remarks; unlock lines also in
## [param elsewhere] are shown by someone else and left out here.
func show_results(record: BattleResults, notes := PackedStringArray(),
		elsewhere := PackedStringArray()) -> void:
	results = record
	_notes = notes.duplicate()
	_unlocks = PackedStringArray()
	for line: String in record.unlocks:
		if not elsewhere.has(line):
			_unlocks.append(line)
	_has_details = _rewards_height(true) > REWARD_BOTTOM or record.members.any(
			func(m: BattleResults.Member) -> bool: return _width(_gains(m), 12) > GAINS_WIDTH)
	_page = 0
	_progress = 1.0 if reveal_seconds <= 0.0 else 0.0
	redraw()


func is_revealed() -> bool:
	return _progress >= 1.0


func complete_reveal() -> void:
	if not is_revealed():
		_progress = 1.0
		redraw()


func has_details() -> bool:
	return _has_details


func get_page() -> int:
	return _page


## Called each tick by the combat scene while the screen is up.
func page_from_input() -> void:
	if not _has_details:
		return
	for action: StringName in [&"menu_next", &"menu_prev", &"move_right", &"move_left"] as Array[StringName]:
		if Input.is_action_just_pressed(action):
			complete_reveal()
			_page = 1 - _page
			redraw()
			return


func _process(delta: float) -> void:
	if results == null or is_revealed():
		return
	_progress = minf(_progress + delta / reveal_seconds, 1.0)
	redraw()


func redraw() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rect(Rect2(0, 0, 640, 360), SHADE)
	_text(_header_text(), Vector2(17, 3), 14, GOLD, 440)
	_window(&"party", PANEL)
	_window(&"raised", REWARDS)
	if _page == 0:
		_member_rows()
	else:
		_details()
	_rewards()
	_window(&"raised", PROMPT)
	_text("Confirm  ›  Continue", Vector2(PROMPT.position.x, PROMPT.position.y + 6), 16, IVORY,
			PROMPT.size.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	var footer := PackedStringArray(_notes)
	if _has_details:
		footer.insert(0, "LB/RB  %s" % ("Details" if _page == 0 else "Back"))
	for i: int in mini(footer.size(), 2):
		_text(footer[i], Vector2(12, 328 + i * 15), 12, IVORY, PROMPT.position.x - 20)


func _header_text() -> String:
	var shared: int = results.members[0].xp_gained if not results.members.is_empty() else 0
	var title: String = "VICTORY" if results.is_win() else (
			"ESCAPED" if results.outcome == BattleResults.Outcome.ESCAPED else "DEFEAT")
	if results.members.all(func(m: BattleResults.Member) -> bool: return m.xp_gained == shared):
		return "%s    +%d XP EACH" % [title, shared]
	return title


func _member_rows() -> void:
	var layout: Array = ROWS[clampi(results.members.size(), 1, ROWS.size()) - 1]
	for i: int in mini(results.members.size(), layout.size()):
		var row: Array = layout[i]
		var center: float = row[1]
		if i > 0:
			var above: Array = layout[i - 1]
			_rect(Rect2(24, roundf((float(above[1]) + center) / 2.0), 432, 1), Color(0.4, 0.5, 0.85, 0.5))
		_result_row(results.members[i], row[0], center, row[2])


func _result_row(m: BattleResults.Member, left: float, center: float, face: float) -> void:
	_face(m, Rect2(left, center - face / 2.0, face, face))
	var x: float = left + face + 13
	var shown: int = roundi(lerpf(m.xp_before, m.xp_after, _progress))
	var level: int = m.curve.get_level(shown)
	var up: bool = level > m.level_before
	_text(m.display_name, Vector2(x, center - 31), 15, IVORY, RIGHT_X - x - 8)
	_text(level_text(m.level_before, level), Vector2(x, center - 10), 14, CYAN, 150)
	var gains: String = _gains(m) if is_revealed() else ""
	if gains.is_empty():
		_text("XP +%d" % (shown - m.xp_before), Vector2(x, center + 12), 12, IVORY, GAINS_WIDTH)
	else:
		_text(gains, Vector2(x, center + 12), 12, GOLD, GAINS_WIDTH)
	_text("↑ LEVEL UP" if up else "Next LV", Vector2(RIGHT_X, center - 31), 13, GOLD if up else CYAN, 148)
	_xp_line("Before", m, m.xp_before, center - 10, &"previous")
	_xp_line("After", m, shown, center + 9, &"xp")


## XP into the level [param xp] sits in, and that level's bar.
func _xp_line(label: String, m: BattleResults.Member, xp: int, y: float, fill: StringName) -> void:
	_text(label, Vector2(RIGHT_X, y), 12, IVORY, 50)
	_text(str(xp - m.curve.get_xp_for(m.curve.get_level(xp))), Vector2(RIGHT_X + 44, y), 12, IVORY, 36,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(RIGHT_X + 86, y + 6, 62, 7), m.curve.get_progress(xp), fill)


func _face(m: BattleResults.Member, rect: Rect2) -> void:
	_rect(rect, Color(0.04, 0.05, 0.24))
	var texture: Texture2D = portrait_for(m.data, rect.size.x)
	if texture != null:
		var picture: TextureRect = _picture(texture, rect)
		picture.name = "Face_%s" % m.id
		if m.fell:
			picture.modulate = Color(0.55, 0.45, 0.6)


static func _gains(m: BattleResults.Member) -> String:
	var parts := PackedStringArray()
	for pair: Array in StatBlock.LABELS:
		var gain: int = m.stat_gains.get(pair[1])
		if gain != 0:
			parts.append("%s%+d" % [pair[0], gain])
	return "  ".join(parts)


## "LV 1", or "LV 1 → 2" when the fight raised it.
static func level_text(before: int, after: int) -> String:
	return "LV %d" % before if after == before else "LV %d → %d" % [before, after]


## Every stat before and after, and the unlocks the column had no room for.
func _details() -> void:
	for i: int in StatBlock.LABELS.size():
		_text(StatBlock.LABELS[i][0], Vector2(108 + i * 51, 36), 12, CYAN, 46, HORIZONTAL_ALIGNMENT_RIGHT)
	var y: float = 56
	for m: BattleResults.Member in results.members:
		_text(m.display_name, Vector2(22, y), 13, IVORY, 84)
		_text(level_text(m.level_before, m.level_after), Vector2(22, y + 16), 11, CYAN, 84)
		for i: int in StatBlock.LABELS.size():
			var key: StringName = StatBlock.LABELS[i][1]
			var gain: int = m.stat_gains.get(key)
			var now: int = m.stats_after.get(key)
			_text(str(now), Vector2(108 + i * 51, y), 13, IVORY, 46, HORIZONTAL_ALIGNMENT_RIGHT)
			if gain != 0:
				_text("%+d" % gain, Vector2(108 + i * 51, y + 16), 11, GOLD, 46, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 38
	if _unlocks.is_empty():
		return
	y += 6
	_text("Unlocked", Vector2(22, y), 13, CYAN, 200)
	_wrapped("\n".join(_unlocks), Vector2(22, y + 18), 12, IVORY, 436, PANEL.end.y - y - 24)


func _rewards() -> void:
	var y: float = 24
	_text("Rewards", Vector2(REWARD_X, y), 14, CYAN, REWARD_WIDTH)
	y += 27
	var nothing: bool = results.money == 0 and results.items.is_empty()
	_text("No cash or items" if nothing else money_text(results.money), Vector2(REWARD_X, y),
			13 if nothing else 14, DIM if nothing else IVORY, REWARD_WIDTH)
	y += 48
	if not results.items.is_empty():
		_text("Items", Vector2(REWARD_X, y), 14, CYAN, REWARD_WIDTH)
		y += 27
		for entry: BattleResults.ItemCount in results.items:
			var line: String = "%s ×%d" % [entry.item.display_name, entry.count]
			y += _wrapped(line, Vector2(REWARD_X, y), 13, IVORY, REWARD_WIDTH, REWARD_BOTTOM - y) + 4
		y += 18
	if _unlocks.is_empty():
		return
	_text("Unlocked", Vector2(REWARD_X, y), 14, CYAN, REWARD_WIDTH)
	y += 27
	if _rewards_height(true) > REWARD_BOTTOM:
		_wrapped("See details", Vector2(REWARD_X, y), 13, GOLD, REWARD_WIDTH, REWARD_BOTTOM - y)
		return
	for line: String in _unlocks:
		y += _wrapped(line, Vector2(REWARD_X, y), 13, GOLD, REWARD_WIDTH, REWARD_BOTTOM - y) + 4


## Where the column would end, laid out as [method _rewards] does it.
func _rewards_height(with_unlocks: bool) -> float:
	var y: float = 99
	if not results.items.is_empty():
		y += 45
		for entry: BattleResults.ItemCount in results.items:
			y += _height("%s ×%d" % [entry.item.display_name, entry.count], 13, REWARD_WIDTH) + 4
	if with_unlocks and not _unlocks.is_empty():
		y += 27
		for line: String in _unlocks:
			y += _height(line, 13, REWARD_WIDTH) + 4
	return y


func _width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _height(text: String, font_size: int, width: float) -> float:
	return ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y


## A label over as many lines as it needs, up to [param room]; returns its
## height.
func _wrapped(text: String, at: Vector2, font_size: int, color: Color, width: float, room: float) -> float:
	var label := make_label(font_size, color)
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.position = at
	var height: float = _height(text, font_size, width)
	label.size = Vector2(width, clampf(height + 2, 0.0, maxf(room, 0.0)))
	add_child(label)
	return height


## Every line on screen, for tests.
func get_text() -> String:
	var lines := PackedStringArray()
	for child: Node in get_children():
		if child is Label:
			lines.append((child as Label).text)
	return "\n".join(lines)
