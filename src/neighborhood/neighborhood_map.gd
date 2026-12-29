class_name NeighborhoodMap
extends CanvasLayer
## The neighborhood map: M, or the pad's top face button, while walking.
## Draws the whole playable neighborhood from its [Neighborhood] table (the
## same data the corner signs use), where Sergio is and which way he faces,
## the shops he has come across, bus stops, neighbors with a side story to
## start and what the current ones want next. [Level] adds one to every
## street and shop the table knows.
##
## Holds the player's controls while open, so nobody moves and no fight can
## start, and until every button that could have closed it is let go, so
## closing never talks to anyone or opens the item menu.
##
## Also the small corner tag: the street's name when it changes, and the
## map button until the map has been opened once.

signal opened
signal closed

const LOCK: StringName = &"neighborhood_map"
const OPENED_FLAG: StringName = &"map_opened"
const FOUND_PREFIX: String = "map_found_"
const CLOSERS: Array[StringName] = [&"map_open", &"cancel", &"menu_open"]
## A place counts as found once it is this near, in tiles: on screen.
const SEEN_TILES: Vector2 = Vector2(9.0, 5.0)
const STREET_SECONDS: float = 3.0
## The pad's top face button per family. Godot's button 3.
const PAD_GLYPHS: Dictionary[String, String] = {"playstation": "Triangle", "nintendo": "X", "xbox": "Y"}

var level: Level
var hood: Neighborhood
## The street map being walked, "" inside a shop.
var map_id: String = ""
## The place whose inside this is, {} on the street.
var inside: Dictionary = {}

var _open: bool = false
var _closing: bool = false
var _guard := PressGuard.new()
var _page: NeighborhoodMapPage
var _tag: PanelContainer
var _tag_label: Label
var _street: String = ""
var _street_left: float = 0.0


func setup(for_level: Level, neighborhood: Neighborhood) -> void:
	level = for_level
	hood = neighborhood
	map_id = hood.map_id_of(level.scene_file_path)
	inside = hood.place_inside(level.scene_file_path) if map_id == "" else {}
	if map_id == "" and inside.is_empty():
		inside = hood.place_of_room(level.scene_file_path)


func _ready() -> void:
	layer = 38
	_page = _make_page()
	_page.name = "Page"
	_page.map = self
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.visible = false
	add_child(_page)
	_build_tag()
	_guard.arm(&"map_open")
	if not inside.is_empty():
		GameState.set_flag(found_flag(inside["id"]))


func _make_page() -> NeighborhoodMapPage:
	return NeighborhoodMapPage.new()


## The first opening retires the corner tag's hint.
func _mark_opened() -> void:
	GameState.set_flag(OPENED_FLAG)


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or not can_open():
		return
	_open = true
	layer = 62
	level.player.lock_controls(LOCK)
	for action: StringName in CLOSERS:
		_guard.arm(action)
	_mark_opened()
	_page.visible = true
	_page.queue_redraw()
	_tag.visible = false
	opened.emit()


func close() -> void:
	if not _open:
		return
	_open = false
	_closing = true
	_page.visible = false
	layer = 38
	closed.emit()


func can_open() -> bool:
	return is_instance_valid(level.player) and level.player.controls_enabled and level.player.visible \
			and (level.dialogue_box == null or not level.dialogue_box.is_open())


## Where Sergio is, in the neighborhood's shared tiles: his feet on the
## street, the front door while he's inside a shop.
func player_spot() -> Vector2:
	if map_id != "":
		return hood.to_shared(map_id, level.player.global_position)
	return hood.shared_cell(inside)


func is_found(place: Dictionary) -> bool:
	return bool(place.get("known", false)) or GameState.is_flag_set(found_flag(place["id"]))


static func found_flag(place_id: String) -> StringName:
	return StringName(FOUND_PREFIX + place_id)


## What the map marks for side stories right now. "new" is a neighbor with
## one to start; "active" is where a started one goes next, only when the
## player has been told ("area" > 0: somewhere around there).
func story_marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for story: Dictionary in hood.stories:
		var quest: StringName = story["quest"]
		if Quests.is_done(quest) or not Quests.is_available(quest):
			continue
		var stage: int = Quests.stage(quest)
		var spot: Dictionary = Neighborhood.story_spot(story, stage)
		if not spot.is_empty():
			out.append({"quest": quest, "kind": "active" if stage > 0 else "new",
				"at": hood.shared_cell(spot), "area": spot["area"]})
	return out


## The current side stories' objectives, for the panel. Unwritten ones are
## left out rather than shown as placeholders.
func objectives() -> PackedStringArray:
	var out := PackedStringArray()
	for story: Dictionary in hood.stories:
		var quest: StringName = story["quest"]
		if Quests.is_active(quest):
			var text: String = Quests.objective(quest)
			if not text.is_empty() and not text.begins_with("PLACEHOLDER"):
				out.append(text)
	return out


## The street Sergio is on, "" when he's off any.
func current_street() -> String:
	if map_id == "":
		return ""
	var near: Array[Dictionary] = hood.streets_at(player_spot(), 2.0)
	return "" if near.is_empty() else String(near[0]["name"])


## "M" or the pad's button, for the device last used.
func button_name() -> String:
	if level.interact_prompt != null and level.interact_prompt.using_gamepad:
		return PAD_GLYPHS[InteractPrompt.pad_family()]
	return InteractPrompt.key_name(&"map_open")


## "Tab" or the pad's Start, for the party menu (equipment, the Phonebook).
func menu_button_name() -> String:
	if level.interact_prompt != null and level.interact_prompt.using_gamepad:
		return {"playstation": "Options", "nintendo": "+", "xbox": "Menu"}[InteractPrompt.pad_family()]
	return InteractPrompt.key_name(&"menu_open")


func close_button_name() -> String:
	if level.interact_prompt != null and level.interact_prompt.using_gamepad:
		return {"playstation": "Circle", "nintendo": "A", "xbox": "B"}[InteractPrompt.pad_family()]
	return "Esc"


## The corner tag's words, "" when it's down.
func tag_text() -> String:
	return _tag_label.text if _tag.visible else ""


## A pausing screen (the party menu) does not cover the whole bottom edge, so
## the tag steps out of its way; [method _process] brings it back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _tag != null:
		_tag.visible = false


func _physics_process(_delta: float) -> void:
	if _closing:
		if CLOSERS.any(func(action: StringName) -> bool: return Input.is_action_pressed(action)) \
				or Input.is_action_pressed(&"interact"):
			return
		_closing = false
		_guard.arm(&"map_open")
		level.player.unlock_controls(LOCK)
		return
	if _open:
		if Input.is_action_just_pressed(&"move_left"):
			_page.legend_page -= 1
		elif Input.is_action_just_pressed(&"move_right"):
			_page.legend_page += 1
		for action: StringName in CLOSERS:
			if _guard.take(action):
				close()
				return
		return
	if _guard.take(&"map_open"):
		open()
	_notice_places()


func _process(delta: float) -> void:
	if _open:
		_page.queue_redraw()
		return
	var street: String = current_street()
	if street != "" and street != _street:
		_street = street
		_street_left = STREET_SECONDS
	_street_left = maxf(_street_left - delta, 0.0)
	var parts := PackedStringArray()
	if _street_left > 0.0:
		parts.append(_street)
	if not GameState.is_flag_set(OPENED_FLAG):
		parts.append("%s  Map" % button_name())
	if level.item_menu != null and not GameState.is_flag_set(ItemMenu.OPENED_FLAG):
		parts.append("%s  Menu" % menu_button_name())
	_tag.visible = not parts.is_empty() and can_open()
	if _tag.visible:
		_tag_label.text = "     ".join(parts)
		_tag.reset_size()
		_tag.position = HudSafeArea.bottom_left(_tag)


## Marks the shops on screen, or whose sign is, as found.
func _notice_places() -> void:
	if map_id == "" or not level.player.controls_enabled:
		return
	var at: Vector2 = player_spot()
	for place: Dictionary in hood.places:
		if place["map"] == map_id:
			if _in_sight(hood.shared_cell(place) - at) or (place.has("sign")
					and _in_sight(hood.shared_cell({"map": map_id, "cell": place["sign"]}) - at)):
				GameState.set_flag(found_flag(place["id"]))


static func _in_sight(gap: Vector2) -> bool:
	return absf(gap.x) <= SEEN_TILES.x and absf(gap.y) <= SEEN_TILES.y


func _build_tag() -> void:
	_tag = PanelContainer.new()
	_tag.name = "Tag"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = InteractPrompt.BOX_COLOR
	box.border_color = InteractPrompt.BORDER_COLOR
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(2)
	box.content_margin_left = 6
	box.content_margin_right = 6
	_tag.add_theme_stylebox_override(&"panel", box)
	_tag.visible = false
	add_child(_tag)
	_tag_label = Label.new()
	_tag_label.add_theme_font_size_override(&"font_size", 10)
	_tag_label.add_theme_color_override(&"font_color", InteractPrompt.TEXT_COLOR)
	_tag.add_child(_tag_label)
