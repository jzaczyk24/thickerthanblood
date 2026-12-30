class_name FieldMenuView
extends Control
## Draws the field menu from [ItemMenu]'s state, on James's art (docs/art05,
## "Menu and results"): the party panel, the command window, time and cash,
## the location and a one-line help strip. It holds no state: every
## [method redraw] rebuilds what it shows. The list the player scrolls
## (items, slot choices, side stories) is ItemMenu's own, drawn on top.

const ART: String = "res://assets/ui/field/"
const IVORY := Color(0.98, 0.95, 0.86)
const CYAN := Color(0.45, 0.89, 0.93)
const GOLD := Color(1.0, 0.83, 0.45)
const RED := Color(1.0, 0.56, 0.47)
const DIM := Color(0.6, 0.65, 0.8)
const BACKDROP := Color(0.04, 0.02, 0.1, 0.78)

const PARTY := Rect2(8, 24, 470, 304)
const COMMANDS := Rect2(470, 12, 162, 228)
const LEDGER := Rect2(470, 246, 162, 66)
const PLACE := Rect2(310, 316, 322, 38)
const HELP := Rect2(8, 3, 456, 20)

## [left, centerY, faceSize] of each row, by party count (manifest ui.rows).
const ROWS: Array = [
	[[21, 170, 128]],
	[[21, 102, 112], [21, 237, 112]],
	[[21, 76, 80], [21, 170, 80], [21, 264, 80]],
	[[21, 63, 64], [21, 134, 64], [21, 205, 64], [21, 276, 64]],
]
const CURSOR_TIP := Vector2(25, 3)
## A character is LOW HP at or below this percentage.
const LOW_PERCENT: int = 25

## EquipmentData.Slot order, two columns.
## Far enough in that the pointing hand beside a left-column value clears the frame.
const GRID_ORIGIN := Vector2(46, 118)
const GRID_STEP := Vector2(214, 33)
const GRID_WIDTH: float = 202.0

var menu: ItemMenu


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Where row [param index] of the command window has its text.
static func command_at(index: int, count: int) -> Vector2:
	var step: float = minf(23.0, 198.0 / float(maxi(count - 1, 1)))
	return Vector2(504.0, 28.0 + index * step)


func redraw() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rect(Rect2(0, 0, 640, 360), BACKDROP)
	_window(&"party", PARTY)
	_window(&"raised", COMMANDS)
	_window(&"raised", LEDGER)
	_window(&"plaque", HELP)
	match menu.mode:
		ItemMenu.Mode.MAIN, ItemMenu.Mode.PICK:
			_party_rows()
		ItemMenu.Mode.EQUIP:
			_header()
			_grid()
		ItemMenu.Mode.STATUS:
			_header()
			_status()
		ItemMenu.Mode.ITEMS, ItemMenu.Mode.SLOT, ItemMenu.Mode.LOOK, ItemMenu.Mode.SKILLS:
			_small_header()
		ItemMenu.Mode.FORMATION:
			_formation()
	_commands()
	_ledger()
	_window(&"plaque", PLACE)
	_text(menu.location_text(), Vector2(PLACE.position.x + 10, PLACE.position.y + 8), 16, IVORY,
			PLACE.size.x - 26, HORIZONTAL_ALIGNMENT_RIGHT)


func _party_rows() -> void:
	var members: Array[CharacterState] = menu.get_party().members
	var layout: Array = ROWS[clampi(members.size(), 1, ROWS.size()) - 1]
	var picking: bool = menu.mode == ItemMenu.Mode.PICK
	for i: int in mini(members.size(), layout.size()):
		var row: Array = layout[i]
		var left: float = row[0]
		var center: float = row[1]
		var face: float = row[2]
		if i > 0:
			var above: Array = layout[i - 1]
			_rect(Rect2(24, roundf((float(above[1]) + center) / 2.0), 432, 1), Color(0.4, 0.5, 0.85, 0.5))
		if picking and i == menu.get_selected():
			_highlight(Rect2(14, center - face / 2.0 - 2, 456, face + 4))
		_member_row(members[i], left, center, face)
		if picking and i == menu.get_selected():
			_cursor(Vector2(left + 8, center))


func _member_row(m: CharacterState, left: float, center: float, face: float) -> void:
	_portrait(m, Rect2(left, center - face / 2.0, face, face))
	var x: float = left + face + 13
	_text(m.data.display_name, Vector2(x, center - 31), 15, IVORY, 300 - x)
	var low: bool = m.health * 100 <= m.get_max_health() * LOW_PERCENT
	_stat_line("HP", m.health, m.get_max_health(), x, center - 10, &"critical" if low else &"hp", RED if low else IVORY)
	_stat_line("SP", m.stamina, m.get_max_stamina(), x, center + 11, &"sp", IVORY)
	_text("LV", Vector2(306, center - 31), 13, CYAN, 30)
	_text(str(m.get_level()), Vector2(340, center - 31), 14, IVORY, 30)
	var condition: String = condition_of(m)
	if condition != "Healthy":
		_text(("▲ " + condition).to_upper(), Vector2(356, center - 31), 12, RED, 98, HORIZONTAL_ALIGNMENT_RIGHT)
	var to_next: int = m.get_xp_to_next()
	_text("Next LV", Vector2(306, center - 10), 13, CYAN, 70)
	_text("MAX" if to_next == 0 else "%d XP" % to_next, Vector2(356, center - 10), 13, IVORY, 98,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(Rect2(306, center + 16, 148, 7), m.get_level_progress(), &"xp")


static func condition_of(m: CharacterState) -> String:
	if m.is_defeated():
		return "KO"
	if m.health * 100 <= m.get_max_health() * LOW_PERCENT:
		return "Low HP"
	return "Healthy"


func _stat_line(label: String, value: int, maximum: int, x: float, y: float, fill: StringName, color: Color) -> void:
	_text(label, Vector2(x, y), 13, CYAN, 24)
	_text("%d/%d" % [value, maximum], Vector2(x + 20, y), 13, color, 80, HORIZONTAL_ALIGNMENT_RIGHT)
	var from: float = x + 106
	_bar(Rect2(from, y + 7, maxf(294 - from, 24), 7), float(value) / float(maxi(maximum, 1)), fill)


## Who walks, in order, as the move being made would leave it: a number, a
## face, a name and the leader's mark. The hand is on the place being chosen.
func _formation() -> void:
	var line: Array[StringName] = menu.formation_preview()
	var before: Array[StringName] = GameState.travel.present()
	var held: StringName = &""
	if menu.move_step != ItemMenu.Move.PERSON and menu.move_from >= 0 and menu.move_from < before.size():
		held = before[menu.move_from]
	_text("Formation", Vector2(26, 34), 15, GOLD, 200)
	var cursor_at: int = menu.move_to if menu.move_step == ItemMenu.Move.CONFIRM else menu.get_selected()
	for i: int in line.size():
		var m: CharacterState = menu.get_party().get_member(line[i])
		if m == null:
			continue
		var top: float = 58.0 + i * 64.0
		if i == cursor_at:
			_highlight(Rect2(20, top - 2, 450, 60))
		var color: Color = GOLD if line[i] == held else IVORY
		_text(str(i + 1), Vector2(46, top + 18), 16, CYAN, 20)
		_portrait(m, Rect2(68, top, 56, 56))
		_text(m.data.display_name, Vector2(136, top + 18), 16, color, 150)
		if i == 0:
			_text("LEADER", Vector2(290, top + 18), 14, GOLD, 80)
		if line[i] == held:
			_text("MOVING", Vector2(374, top + 18), 14, CYAN, 80)
		if i == cursor_at:
			_cursor(Vector2(42, top + 28))
	var keys: String = "Q / R"
	if InteractPrompt.using_gamepad:
		var names: Dictionary[String, String] = {"playstation": "L2 / R2", "nintendo": "ZL / ZR", "xbox": "LT / RT"}
		keys = names[InteractPrompt.pad_family()]
	if line.size() > 1:
		_text("Walking, %s changes the leader." % keys, Vector2(180, 34), 11, DIM, 280)


## The chosen member, large: Equipment and Status.
func _header() -> void:
	var m: CharacterState = menu.get_member()
	_portrait(m, Rect2(22, 30, 80, 80))
	_text(m.data.display_name, Vector2(114, 32), 17, IVORY, 180)
	_text("LV %d" % m.get_level(), Vector2(114, 54), 14, CYAN, 80)
	_text("HP  %d/%d" % [m.health, m.get_max_health()], Vector2(114, 73), 14, IVORY, 180)
	_text("SP  %d/%d" % [m.stamina, m.get_max_stamina()], Vector2(114, 92), 14, IVORY, 180)
	var to_next: int = m.get_xp_to_next()
	_text("Next LV", Vector2(316, 52), 14, CYAN, 140)
	_bar(Rect2(316, 74, 138, 8), m.get_level_progress(), &"xp")
	_text("MAX" if to_next == 0 else "%d XP" % to_next, Vector2(316, 86), 13, IVORY, 138,
			HORIZONTAL_ALIGNMENT_RIGHT)


## One line naming the member, over a list.
func _small_header() -> void:
	var m: CharacterState = menu.get_member()
	_text("%s   LV %d   HP %d/%d   SP %d/%d" % [m.data.display_name, m.get_level(), m.health,
			m.get_max_health(), m.stamina, m.get_max_stamina()], Vector2(190, 32), 12, IVORY, 270,
			HORIZONTAL_ALIGNMENT_RIGHT)


func _grid() -> void:
	var m: CharacterState = menu.get_member()
	var options: PackedStringArray = menu.get_options()
	for i: int in options.size():
		var at: Vector2 = GRID_ORIGIN + Vector2(GRID_STEP.x * (i % 2), GRID_STEP.y * (i / 2))
		var parts: PackedStringArray = options[i].split(": ", true, 1)
		var value: String = parts[1] if parts.size() > 1 else ""
		if value == "-":
			value = "Empty"
		elif value == "bare hands":
			value = "Bare hands"
		var chosen: bool = i == menu.get_selected()
		if chosen:
			_highlight(Rect2(at.x - 4, at.y - 1, GRID_WIDTH + 4, 32))
		_text(parts[0], at, 12, CYAN, GRID_WIDTH)
		var gear: EquipmentData = m.get_equipped(i as EquipmentData.Slot)
		var color: Color = GOLD if chosen else (DIM if gear == null and value == "Empty" else IVORY)
		_text(value, at + Vector2(0, 14), 13, color, GRID_WIDTH)
		if chosen:
			_cursor(at + Vector2(-2, 20))


func _status() -> void:
	var m: CharacterState = menu.get_member()
	var base: StatBlock = m.get_base_stats()
	var now: StatBlock = m.get_stats()
	_text("Permanent", Vector2(140, 118), 12, CYAN, 80, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("Gear", Vector2(230, 118), 12, CYAN, 60, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("Now", Vector2(300, 118), 12, CYAN, 60, HORIZONTAL_ALIGNMENT_RIGHT)
	var y: float = 135
	for pair: Array in StatBlock.LABELS:
		var own: int = base.get(pair[1])
		var total: int = now.get(pair[1])
		_text(pair[0], Vector2(40, y), 13, CYAN, 60)
		_text(str(own), Vector2(140, y), 13, IVORY, 80, HORIZONTAL_ALIGNMENT_RIGHT)
		_text("%+d" % (total - own) if total != own else "-", Vector2(230, y), 13,
				GOLD if total != own else DIM, 60, HORIZONTAL_ALIGNMENT_RIGHT)
		_text(str(total), Vector2(300, y), 13, IVORY, 60, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 18
	var condition: String = condition_of(m)
	_text("Condition", Vector2(26, 268), 12, CYAN, 90)
	_text(condition, Vector2(120, 268), 13, IVORY if condition == "Healthy" else RED, 100)
	_text("Next fight" if m.scent != null else "Temporary effects", Vector2(220, 268), 12, CYAN, 130)
	_text(m.scent.display_name if m.scent != null else "None (battle only)", Vector2(336, 268), 12, GOLD if m.scent != null else DIM, 130)
	_text("Total XP", Vector2(26, 290), 12, CYAN, 90)
	_text(str(m.xp), Vector2(120, 290), 13, IVORY, 100)
	_text("To next", Vector2(220, 290), 12, CYAN, 90)
	_text("MAX" if m.get_xp_to_next() == 0 else str(m.get_xp_to_next()), Vector2(336, 290), 13, IVORY, 100)


func _commands() -> void:
	var commands: Array = menu.get_commands()
	for i: int in commands.size():
		var row: Array = commands[i]
		var id_: String = row[0]
		var at: Vector2 = command_at(i, commands.size())
		var on: bool = menu.mode == ItemMenu.Mode.MAIN and i == menu.get_selected()
		var origin: bool = menu.mode != ItemMenu.Mode.MAIN and id_ == menu.get_origin()
		if on or origin:
			_highlight(Rect2(480, at.y - 9, 142, 18))
		var color: Color = IVORY
		if menu.why_disabled(id_) != "":
			color = DIM
		elif on or origin:
			color = GOLD
		var label: String = row[1]
		_text(label, Vector2(at.x, at.y - 9), 13, color, 126)
		if on:
			_cursor(Vector2(at.x - 3, at.y))


func _ledger() -> void:
	var seconds: int = int(GameState.playtime_seconds)
	_text("Time", Vector2(482, 256), 13, CYAN, 60)
	_text("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60], Vector2(520, 256), 14, IVORY, 98,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_text("Cash", Vector2(482, 280), 13, CYAN, 60)
	_text(money_text(GameState.money), Vector2(520, 280), 14, IVORY, 98, HORIZONTAL_ALIGNMENT_RIGHT)


## "$1,287.50".
static func money_text(cents: int) -> String:
	var whole: String = str(cents / 100)
	var grouped: String = ""
	for i: int in whole.length():
		if i > 0 and (whole.length() - i) % 3 == 0:
			grouped += ","
		grouped += whole[i]
	return "$%s.%02d" % [grouped, cents % 100]


## The portrait for a face [param size] px: the 128 set above 64.
static func portrait_for(data: CharacterData, size_px: float) -> Texture2D:
	var texture: Texture2D = data.portrait
	if texture != null and size_px > 64:
		var larger: String = texture.resource_path.replace("/64/", "/128/")
		if ResourceLoader.exists(larger):
			texture = load(larger) as Texture2D
	return texture


func _portrait(m: CharacterState, rect: Rect2) -> void:
	_rect(rect, Color(0.04, 0.05, 0.24))
	var texture: Texture2D = portrait_for(m.data, rect.size.x)
	if texture != null:
		var picture: TextureRect = _picture(texture, rect)
		picture.name = "Face_%s" % m.data.id
		if m.is_defeated():
			picture.modulate = Color(0.55, 0.45, 0.6)


func _window(style: StringName, rect: Rect2) -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override(&"panel", load(ART + String(style) + ".tres") as StyleBox)
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)


func _bar(rect: Rect2, fraction: float, fill: StringName) -> void:
	_window(&"track", rect)
	var inner: float = (rect.size.x - 4) * clampf(fraction, 0.0, 1.0)
	if inner >= 1.0:
		_stretched(fill, Rect2(rect.position + Vector2(2, 2), Vector2(roundf(inner), rect.size.y - 4)))


## The selection band: its 2 px gold edge stays 2 px however wide it is.
func _highlight(rect: Rect2) -> void:
	var band := NinePatchRect.new()
	band.texture = load(ART + "focus.png") as Texture2D
	band.patch_margin_left = 2
	band.position = rect.position
	band.size = rect.size
	add_child(band)


func _stretched(art: StringName, rect: Rect2) -> void:
	_picture(load(ART + String(art) + ".png") as Texture2D, rect)


func _picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.position = rect.position
	picture.size = rect.size
	add_child(picture)
	return picture


## The pointing hand, its tip at [param tip].
func _cursor(tip: Vector2) -> void:
	var texture: Texture2D = load(ART + "cursor.png") as Texture2D
	var hand: TextureRect = _picture(texture, Rect2(tip - CURSOR_TIP, texture.get_size()))
	hand.name = "Cursor"


func _rect(rect: Rect2, color: Color) -> void:
	var fill := ColorRect.new()
	fill.color = color
	fill.position = rect.position
	fill.size = rect.size
	add_child(fill)


func _text(text: String, at: Vector2, font_size: int, color: Color, width: float,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := make_label(font_size, color)
	label.text = text
	label.horizontal_alignment = align
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = at
	label.size = Vector2(width, font_size + 6)
	add_child(label)
	return label


## Ivory type with a one-pixel drop shadow, as in the target renders.
static func make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_shadow_color", Color(0.03, 0.02, 0.12, 0.9))
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	return label
