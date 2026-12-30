class_name ItemMenu
extends ListMenu
## The field menu, opened with menu_open while walking: every party member
## on the left, the commands on the right (James, playtest 05; drawn by
## [FieldMenuView]). Items feeds food or puts a carried piece on a chosen
## member. Equipment lists their eight slots (docs/COMBAT_DESIGN.md,
## "Equipment"); picking one lists what could go there, with a comparison of
## stats, passives and the party's next turns for whichever piece is
## highlighted; it also changes the slot's look. With company, Equipment,
## Status and Skills first ask who; the shoulder buttons change who without
## leaving the section. Cancel steps back one screen. The world is paused
## while the menu is open.
## Resale goods live in their own Valuables category (ADR 0018): one row
## opens it, showing each one's base value, rarity and inspection copy.
## Valuables do nothing here; picking one twice discards it.

signal used(item: ItemData)

## Set the first time the menu opens, which retires the corner tag's hint.
const OPENED_FLAG: StringName = &"menu_opened"

enum Mode { MAIN, SLOT, LOOK, VALUABLES, QUESTS, CHALLENGES, KEY_ITEMS, ITEMS, PICK, EQUIP, STATUS, SKILLS, FORMATION }
## Formation: choose a person, choose where they go, confirm.
enum Move { PERSON, PLACE, CONFIRM }

## Rows of a list shown at once; the rest scroll.
const LIST_ROWS: int = 7
const LIST_ROW_HEIGHT: float = 18.0
## Button names by pad family, for the help strip.
const PAD_BACK: Dictionary[String, String] = {"playstation": "○", "nintendo": "A", "xbox": "B"}
const PAD_SHOULDERS: Dictionary[String, String] = {"playstation": "L1/R1", "nintendo": "L/R", "xbox": "LB/RB"}

var mode: Mode = Mode.MAIN
var move_step: Move = Move.PERSON
## Formation: the line position of who is being moved, and where to.
var move_from: int = -1
var move_to: int = -1
## Who Equipment, Status, Skills and Items act on (index into the party).
var member_index: int = 0
## The slot being changed in SLOT and LOOK modes.
var slot: EquipmentData.Slot = EquipmentData.Slot.HEADGEAR

## What each row is: a command string (MAIN), an item, a slot, a member
## (PICK), or for SLOT and LOOK the piece (null for "take off" / "show what's
## worn").
var _rows: Array = []
## The valuable picked once in VALUABLES mode: picked again, it's discarded.
var _discarding: ItemData
## Wired by the level.
var pause_menu: PauseMenu
## Wired by the level: names the place and holds the map.
var level: Level
## The row each submenu was opened from, to come back to.
var _main_row: int = 0
var _slot_row: int = 0
var _item_row: int = 0
## PICK: where the chosen member goes (ITEMS with [member _pending], or a
## section).
var _pick_for: Mode = Mode.EQUIP
var _pending: ItemData
## The command the open submenu belongs to.
var _origin: String = ""
var _view: FieldMenuView
var _root: Control
var _hint: Label
## Set while the menu stays up as another screen (Relationships).
var _keep_paused: bool = false
## This menu paused the tree, so it unpauses it.
var _paused_tree: bool = false
var _map_up: CanvasLayer
## First Broken Titanium Laptop inspection with Darius in the party, verbatim
## from docs/QUEENS_DEEP_CUTS.md. Played once (flag).
const LAPTOP_FLAG: StringName = &"seen_broken_laptop_with_darius"
const LAPTOP_LINES: String = "DARIUS: Why’s the screen pointing the other way?\nSERGIO: Convertible.\nDARIUS: Motherfucker.\n"
## The last scene played here (for tests); shown in the level's dialogue box.
var last_lines: String = ""


func _init() -> void:
	super()
	# The menu pauses the world; it has to keep running itself.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _build() -> void:
	_root = Control.new()
	_root.name = "Panel"
	_root.size = SCREEN
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_view = FieldMenuView.new()
	_view.menu = self
	_view.size = SCREEN
	_root.add_child(_view)
	_title = FieldMenuView.make_label(14, FieldMenuView.GOLD)
	_title.clip_text = true
	_more_up = FieldMenuView.make_label(11, FieldMenuView.CYAN)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 0)
	_more_down = FieldMenuView.make_label(11, FieldMenuView.CYAN)
	_message = FieldMenuView.make_label(12, FieldMenuView.GOLD)
	_message.clip_text = true
	_footer = FieldMenuView.make_label(11, FieldMenuView.IVORY)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = FieldMenuView.make_label(12, FieldMenuView.IVORY)
	_hint.clip_text = true
	for node: Control in [_title, _more_up, _list, _more_down, _footer, _message, _hint]:
		_root.add_child(node)


func _input(event: InputEvent) -> void:
	if is_open():
		InteractPrompt.note_input(event)


func _physics_process(delta: float) -> void:
	if not is_open():
		if _map_up != null:
			if not _map_up.call(&"is_open") and is_instance_valid(player) and player.controls_enabled:
				_map_up = null
				open()
				_select(maxi(_rows.find("map"), 0))
			return
		if is_instance_valid(player) and player.controls_enabled and not get_tree().paused \
				and _guard.take(&"menu_open"):
			open()
		return
	# Back first: Esc is both cancel and menu_open, and in a submenu it steps
	# out one level rather than closing everything.
	if mode != Mode.MAIN and _guard.take(&"cancel"):
		_back()
		return
	if _guard.take(&"menu_open"):
		close()
		return
	if _guard.take(&"menu_prev"):
		_cycle(-1)
		return
	if _guard.take(&"menu_next"):
		_cycle(1)
		return
	if mode == Mode.EQUIP:
		if Input.is_action_just_pressed(&"move_left"):
			_select(wrapi(_selected - 1, 0, _options.size()))
		elif Input.is_action_just_pressed(&"move_right"):
			_select(wrapi(_selected + 1, 0, _options.size()))
	super(delta)


## The slot grid is two wide: up and down stay in their column.
func _move(step: int) -> void:
	if mode == Mode.FORMATION and move_step == Move.CONFIRM:
		return
	super(step * 2 if mode == Mode.EQUIP else step)


## The line as it would be after the move being made: ids, leader first.
func formation_preview() -> Array[StringName]:
	var line: Array[StringName] = GameState.travel.present()
	if mode != Mode.FORMATION or move_step == Move.PERSON or move_from < 0 or move_from >= line.size():
		return line
	var at: int = move_to if move_step == Move.CONFIRM else _selected
	var who: StringName = line.pop_at(move_from)
	line.insert(clampi(at, 0, line.size()), who)
	return line


## Why the line can't be changed now ("" if it can).
func formation_blocked() -> String:
	if GameState.travel.is_locked():
		return GameState.travel.lock_reason()
	if GameState.travel.present().size() < 2:
		return "Walking alone: there is nothing to reorder."
	return ""


func _show_formation(row: int = 0) -> void:
	mode = Mode.FORMATION
	move_step = Move.PERSON
	move_from = -1
	move_to = -1
	_rows.clear()
	var options := PackedStringArray()
	for id: StringName in GameState.travel.present():
		_rows.append(id)
		options.append(String(id))
	show_list("", options, "")
	_select(clampi(row, 0, _rows.size() - 1))
	set_message(formation_blocked())


func _pick_formation(index: int) -> void:
	if formation_blocked() != "":
		set_message(formation_blocked())
		return
	match move_step:
		Move.PERSON:
			move_from = index
			move_step = Move.PLACE
			set_message("")
			_select(index)
		Move.PLACE:
			if index == move_from:
				_show_formation(index)
				return
			move_to = index
			move_step = Move.CONFIRM
			_select(index)
		Move.CONFIRM:
			var line: Array[StringName] = formation_preview()
			var done: bool = GameState.travel.reorder(line)
			_show_formation(move_to)
			set_message("Line changed." if done else formation_blocked())


## Shoulder buttons: the next member, in the same section.
func _cycle(step: int) -> void:
	var count: int = get_party().members.size()
	if count < 2 or mode in [Mode.MAIN, Mode.FORMATION, Mode.VALUABLES, Mode.QUESTS, Mode.CHALLENGES, Mode.KEY_ITEMS]:
		return
	member_index = wrapi(member_index + step, 0, count)
	set_message("")
	match mode:
		Mode.PICK:
			_select(member_index)
		Mode.ITEMS:
			_update_footer()
			_layout()
		Mode.SLOT:
			var at: int = _selected
			_show_slot()
			_select(mini(at, _options.size() - 1))
		Mode.LOOK:
			_show_looks()
		Mode.EQUIP:
			_show_equip(_selected)
		Mode.STATUS:
			_show_status()
		Mode.SKILLS:
			_show_skills()


## The relationship menu, opened from its command (ADR 0017).
var relationships: RelationshipMenu


func open_relationships() -> RelationshipMenu:
	if relationships == null:
		relationships = RelationshipMenu.new()
		relationships.process_mode = Node.PROCESS_MODE_ALWAYS
		relationships.player = player
		relationships.closed.connect(_on_relationships_closed)
		if get_parent() != null:
			add_sibling(relationships)
		else:
			add_child(relationships)
	_keep_paused = true
	close()
	_keep_paused = false
	relationships.open()
	return relationships


## Closing Relationships goes back to the field menu, on its row.
func _on_relationships_closed() -> void:
	if is_open():
		return
	open()
	_select(maxi(_rows.find("relationships"), 0))


func get_party() -> Party:
	return GameState.party


## The member being looked at.
func get_member() -> CharacterState:
	var members: Array[CharacterState] = get_party().members
	return members[clampi(member_index, 0, members.size() - 1)]


func open() -> void:
	GameState.set_flag(OPENED_FLAG)
	mode = Mode.MAIN
	_map_up = null
	_origin = ""
	_pending = null
	member_index = clampi(member_index, 0, get_party().members.size() - 1)
	if is_inside_tree() and not get_tree().paused:
		get_tree().paused = true
		_paused_tree = true
	_show_main()


func close() -> void:
	if not is_open():
		return
	super.close()
	if _keep_paused or not _paused_tree:
		return
	# Unpause a tick later, so the closing press reaches nothing underneath.
	await get_tree().physics_frame
	if not is_open() and _paused_tree and (relationships == null or not relationships.is_open()):
		_unpause()


func _unpause() -> void:
	_paused_tree = false
	if pause_menu == null or not pause_menu.is_open():
		get_tree().paused = false


func _exit_tree() -> void:
	if _paused_tree:
		_unpause()


## The command window: [id, label] rows, top to bottom.
func get_commands() -> Array:
	var out: Array = [["items", "Items"], ["equipment", "Equipment"], ["status", "Status"],
			["skills", "Skills"], ["formation", "Formation"], ["relationships", "Relationships"], ["map", "Map"], ["save", "Save"],
			["key_items", "Key Items"], ["valuables", "Valuables"], ["quests", "Side stories"],
			["challenges", "Challenges"]]
	if pause_menu != null:
		out.append(["pause", "Pause"])
	return out


## The command whose submenu is open.
func get_origin() -> String:
	return _origin


## Why command [param id] can't be used now ("" if it can).
func why_disabled(id: String) -> String:
	if id == "save" and (GameState.encounter != null or not is_instance_valid(player)
			or GameState.level_path.is_empty()):
		return "Can't save here."
	if id == "map" and _map() == null:
		return "No map here."
	return ""


func _map() -> NeighborhoodMap:
	if not is_instance_valid(level):
		return null
	return level.neighborhood_map if level.neighborhood_map != null else level.area_map


## "Whitestone · 150th St": where the player is standing.
func location_text() -> String:
	var map: NeighborhoodMap = _map()
	if map == null:
		return ""
	if map is AreaMap:
		var area: AreaMap = map as AreaMap
		return "%s · %s" % [area.area(), area.place()]
	var spot: String = String(map.inside["name"]) if not map.inside.is_empty() else map.current_street()
	return map.hood.display_name if spot.is_empty() else "%s · %s" % [map.hood.display_name, spot]


func _show_main() -> void:
	mode = Mode.MAIN
	_origin = ""
	_pending = null
	_rows.clear()
	var options := PackedStringArray()
	for command: Array in get_commands():
		var id: String = command[0]
		var label: String = command[1]
		match id:
			"relationships":
				label += "..."
			"save":
				label = "Save game"
			"key_items":
				label += " (%d)" % GameState.inventory.get_key_items().size()
			"valuables":
				label += " (%d)" % GameState.inventory.get_valuables().size()
			"quests":
				label += " (%d)..." % Quests.journal().size()
			"challenges":
				label += " (%d/%d)..." % [Challenges.done_count(), Challenges.get_all().size()]
			"pause":
				label = "Return to title or quit..."
		options.append(label)
		_rows.append(id)
	show_list("", options, "")


## The bag, minus valuables.
func _show_items() -> void:
	mode = Mode.ITEMS
	_rows.clear()
	var options := PackedStringArray()
	for item: ItemData in GameState.inventory.get_non_valuables():
		var line: String = "%s   x%d" % [item.display_name, GameState.inventory.get_count(item)]
		if item is EquipmentData:
			var gear: EquipmentData = item
			line += "   (%s%s)" % [EquipmentData.kind_name(gear.kind),
					", " + gear.describe_modifiers() if gear.describe_modifiers() != "" else ""]
		elif item.keepsake:
			line += "   (keepsake)"
		options.append(line)
		_rows.append(item)
	if _rows.is_empty():
		options.append("(nothing)")
		_rows.append(null)
	options.append("Back")
	_rows.append("back")
	show_list("Items", options, "")
	_update_footer()


## Who? Rows are the party, drawn as the party panel.
func _show_pick(purpose: Mode) -> void:
	mode = Mode.PICK
	_pick_for = purpose
	_rows.clear()
	var options := PackedStringArray()
	for m: CharacterState in get_party().members:
		options.append(m.data.display_name)
		_rows.append(m)
	show_list("", options, "")
	_select(clampi(member_index, 0, _rows.size() - 1))


func _show_equip(row: int = -1) -> void:
	# The list below moves the cursor first, which would forget the slot.
	var at_row: int = int(slot) if row < 0 else row
	mode = Mode.EQUIP
	var m: CharacterState = get_member()
	_rows.clear()
	var options := PackedStringArray()
	for value: int in EquipmentData.Slot.values():
		var at := value as EquipmentData.Slot
		options.append(_slot_line(m, at))
		_rows.append(at)
	show_list("", options, "")
	_select(at_row)


func _show_status() -> void:
	mode = Mode.STATUS
	_rows.clear()
	var m: CharacterState = get_member()
	show_list("", PackedStringArray(), "%s\nLV %d  XP %d  to next %d  %s" % [_stats_text(m), m.get_level(), m.xp,
			m.get_xp_to_next(), FieldMenuView.condition_of(m)])


## Combat skills: cost, and what has to be true to use them.
func _show_skills() -> void:
	mode = Mode.SKILLS
	var m: CharacterState = get_member()
	_rows.clear()
	var options := PackedStringArray()
	var moves: Array[AbilityData] = []
	moves.assign(m.data.skills)
	if m.data.special != null and not moves.has(m.data.special) and moves.is_empty():
		moves.append(m.data.special)
	for move: AbilityData in moves:
		options.append("%s   %d SP" % [move.display_name, move.stamina_cost])
		_rows.append(move)
	for move: AbilityData in m.get_weapon_skills():
		options.append("%s   %d SP   (weapon)" % [move.display_name, move.stamina_cost])
		_rows.append(move)
	var kit: KitData = m.data.kit
	if kit is SergioKitData:
		var sergio: SergioKitData = kit as SergioKitData
		for i: int in sergio.styles.size():
			options.append("Style: %s   rank %d" % [sergio.styles[i].display_name,
					sergio.style_ranks[i] if i < sergio.style_ranks.size() else 1])
			_rows.append(sergio.styles[i])
	elif kit is AlexKitData:
		for contact: ContactData in (kit as AlexKitData).get_equipped():
			options.append("Call: %s   %d Influence" % [contact.contact_name, contact.influence_cost])
			_rows.append(contact)
	if kit != null and kit.ultimate_name != "":
		options.append("Ultimate: %s" % kit.ultimate_name)
		_rows.append(kit)
	options.append("Back")
	_rows.append("back")
	show_list("Skills", options, "")
	_select(0)


## What has to be true in a fight before the ultimate can be used.
static func ultimate_condition(kit: KitData) -> String:
	if kit is SergioKitData:
		return "Needs %d marks in a fight." % (kit as SergioKitData).marks_needed
	if kit is AlexKitData:
		return "Needs %d Influence in a fight." % (kit as AlexKitData).max_influence
	if kit is DariusKitData:
		return "Needs %d Heat in a fight." % (kit as DariusKitData).max_heat
	if kit is TinaKitData:
		return "Needs %d golden marks in a fight." % (kit as TinaKitData).golden_marks
	return ""


static func _described(text: String) -> String:
	return "" if text.begins_with("PLACEHOLDER") else text


static func _slot_line(m: CharacterState, at: EquipmentData.Slot) -> String:
	var worn: EquipmentData = m.get_equipped(at)
	var shown: String = worn.display_name if worn else "-"
	# The empty weapon slot: bare hands, or His Father's Hands once earned.
	if at == EquipmentData.Slot.WEAPON and worn == null:
		var hands: EquipmentData = m.get_weapon()
		shown = hands.display_name if hands != null else "bare hands"
	var line: String = "%s: %s" % [EquipmentData.slot_name(at), shown]
	if m.has_look_override(at):
		line += "  [look: %s]" % m.get_look(at).display_name
	return line


## [param with_vitals] off for screens whose header already shows name, HP and SP.
static func _stats_text(m: CharacterState, with_vitals: bool = true) -> String:
	var stats: StatBlock = m.get_stats()
	var line: String = "STR %d  VIT %d  SPD %d  TEC %d  LCK %d" % [
			stats.attack, stats.defense, stats.speed, stats.technique, stats.luck]
	if not with_vitals:
		return line
	return "%s  HP %d/%d   SP %d/%d\n%s" % [m.data.display_name,
			m.health, m.get_max_health(), m.stamina, m.get_max_stamina(), line]


## SLOT mode: what could go in [member slot] for the member.
func _show_slot() -> void:
	mode = Mode.SLOT
	var m: CharacterState = get_member()
	_rows.clear()
	var options := PackedStringArray()
	if m.get_equipped(slot) != null:
		var bare: String = ""
		if slot == EquipmentData.Slot.WEAPON:
			bare = "  (His Father’s Hands)" if m.fathers_hands and m.data.id == &"player" else "  (bare hands)"
		options.append("(take off)" + bare)
		_rows.append(null)
	for item: ItemData in GameState.inventory.get_items():
		if item is EquipmentData and (item as EquipmentData).fits(slot):
			var gear: EquipmentData = item
			var why: String = m.why_cannot_wear(gear, slot)
			options.append("%s%s" % [gear.display_name, "  (can't)" if why != "" else ""])
			_rows.append(gear)
	# Unique pieces another member wears can be handed over (the watch).
	for other: CharacterState in get_party().members:
		if other == m:
			continue
		for gear: EquipmentData in other.get_worn():
			if gear.unique and gear.fits(slot):
				options.append("%s  (from %s)" % [gear.display_name, other.data.display_name])
				_rows.append(gear)
	options.append("Change look...")
	_rows.append("look")
	options.append("Back")
	_rows.append("back")
	show_list(EquipmentData.slot_name(slot), options, "")
	_select(0)
	if slot == EquipmentData.Slot.WEAPON:
		_maybe_reveal_hands(m)


## The first look at Sergio's empty weapon slot after the memory
## (STORY_BIBLE.md, "His Father's Hands"), verbatim.
const HANDS_REVEAL_FLAG: StringName = &"seen_fathers_hands_slot"
const HANDS_REVEAL: String = "He taught you more than you realized."


func _maybe_reveal_hands(m: CharacterState) -> void:
	if m.data.id != &"player" or not m.has_fathers_hands() or GameState.is_flag_set(HANDS_REVEAL_FLAG):
		return
	GameState.set_flag(HANDS_REVEAL_FLAG)
	set_message(HANDS_REVEAL)


## LOOK mode: looks the party has acquired for [member slot].
func _show_looks() -> void:
	mode = Mode.LOOK
	var m: CharacterState = get_member()
	_rows.clear()
	var options := PackedStringArray(["(show what's worn)"])
	_rows.append(null)
	for look: EquipmentData in get_party().get_looks_for(m, slot):
		options.append(look.display_name)
		_rows.append(look)
	options.append("Back")
	_rows.append("back")
	show_list("%s look (no stat change)" % EquipmentData.slot_name(slot), options, "")
	_select(0)


## The Valuables category: base value and rarity per row, the highlighted
## one's inspection copy below.
func show_valuables() -> void:
	mode = Mode.VALUABLES
	_discarding = null
	_rows.clear()
	var options := PackedStringArray()
	var bag: Inventory = GameState.inventory
	var total: int = 0
	for item: ValuableData in bag.get_valuables():
		var count: int = bag.get_count(item)
		total += item.base_usd * count
		options.append("%s   x%d   $%d   %s" % [item.display_name, count, item.base_usd,
				ValuableData.rarity_name(item.rarity)])
		_rows.append(item)
	if _rows.is_empty():
		options.append("(nothing to flip)")
		_rows.append(null)
	options.append("Back")
	_rows.append("back")
	show_list("Valuables   base value $%d" % total, options, "")
	_update_footer()


## The Key Items category: story items, with their descriptions. They do
## nothing here: a quest event uses them and takes them back.
func show_key_items() -> void:
	mode = Mode.KEY_ITEMS
	_rows.clear()
	var options := PackedStringArray()
	var bag: Inventory = GameState.inventory
	for item: ItemData in bag.get_key_items():
		var count: int = bag.get_count(item)
		options.append(item.display_name if count == 1 else "%s   x%d" % [item.display_name, count])
		_rows.append(item)
	if _rows.is_empty():
		options.append("(nothing)")
		_rows.append(null)
	options.append("Back")
	_rows.append("back")
	show_list("Key Items", options, "")
	_update_footer()


## The tracked side stories (ADR 0019): what each one wants next. Ambient
## discoveries never show up here.
func show_quests() -> void:
	mode = Mode.QUESTS
	_rows.clear()
	var options := PackedStringArray()
	for quest: QuestData in Quests.journal():
		options.append("%s%s" % [quest.title, "   (done)" if Quests.is_done(quest.id) else ""])
		_rows.append(quest)
	if _rows.is_empty():
		options.append("(nothing yet)")
		_rows.append(null)
	options.append("Back")
	_rows.append("back")
	show_list("Side stories", options, "")
	_update_footer()


## Optional fights (ADR 0020): every one, with its record and whether it's
## open, locked or won. Completion tracking for the challenges.
func show_challenges() -> void:
	mode = Mode.CHALLENGES
	_rows.clear()
	var options := PackedStringArray()
	var lines: PackedStringArray = Challenges.journal()
	var all: Array[ChallengeData] = Challenges.get_all()
	for i: int in all.size():
		options.append(lines[i])
		_rows.append(all[i])
	options.append("Back")
	_rows.append("back")
	show_list("Challenges %d/%d" % [Challenges.done_count(), all.size()], options, "")
	_update_footer()


func _back() -> void:
	set_message("")
	match mode:
		Mode.LOOK:
			_show_slot()
			_select(_slot_row)
		Mode.SLOT:
			_show_equip()
		Mode.FORMATION:
			match move_step:
				Move.CONFIRM:
					move_step = Move.PLACE
					_select(move_to)
				Move.PLACE:
					_show_formation(move_from)
				_:
					_return_to_main()
		Mode.EQUIP, Mode.STATUS, Mode.SKILLS:
			if get_party().members.size() > 1:
				_show_pick(mode)
			else:
				_return_to_main()
		Mode.PICK:
			if _pending != null:
				_pending = null
				_show_items()
				_select(_item_row)
			else:
				_return_to_main()
		_:
			_return_to_main()


func _return_to_main() -> void:
	_show_main()
	_select(clampi(_main_row, 0, _rows.size() - 1))


## Back to the slot grid from a finished change, keeping its message.
func _finish_change() -> void:
	var message: String = get_message()
	_show_equip()
	set_message(message)


func _select(index: int) -> void:
	_selected = index
	if mode == Mode.PICK and index >= 0 and index < get_party().members.size():
		member_index = index
	if mode == Mode.EQUIP and index >= 0 and index < EquipmentData.Slot.size():
		slot = index as EquipmentData.Slot
	for i: int in _list.get_child_count():
		var row: Label = _list.get_child(i) as Label
		row.text = _options[i]
		row.add_theme_color_override(&"font_color", FieldMenuView.GOLD if i == _selected else FieldMenuView.IVORY)
	if is_open():
		_update_footer()
	_layout()


func show_list(title: String, options: PackedStringArray, footer: String = "") -> void:
	super(title, options, footer)
	for child: Node in _list.get_children():
		var row: Label = child as Label
		row.add_theme_font_size_override(&"font_size", 13)
		row.custom_minimum_size = Vector2(408, LIST_ROW_HEIGHT)
		row.add_theme_color_override(&"font_shadow_color", Color(0.03, 0.02, 0.12, 0.9))
	_layout()


## Places the list and text for the current screen, scrolls the list to the
## cursor and redraws the windows.
func _layout() -> void:
	if _view == null:
		return
	var listing: bool = mode in [Mode.SLOT, Mode.LOOK, Mode.VALUABLES, Mode.QUESTS, Mode.CHALLENGES,
			Mode.KEY_ITEMS, Mode.ITEMS, Mode.SKILLS]
	_list.visible = listing
	_title.visible = listing
	_title.position = Vector2(24, 31)
	_title.size = Vector2(160 if mode in [Mode.ITEMS, Mode.SLOT, Mode.LOOK, Mode.SKILLS] else 432, 20)
	_list.position = Vector2(48, 54)
	_list.size = Vector2(408, LIST_ROW_HEIGHT * LIST_ROWS)

	var count: int = _list.get_child_count()
	var rows: int = mini(count, LIST_ROWS)
	_first = clampi(_first, maxi(_selected - rows + 1, 0), maxi(_selected, 0))
	_first = clampi(_first, 0, maxi(count - rows, 0))
	for i: int in count:
		(_list.get_child(i) as Label).visible = i >= _first and i < _first + rows
	var scrolling: bool = count > rows
	_more_up.visible = scrolling and listing
	_more_down.visible = scrolling and listing
	_more_up.text = MORE_UP if _first > 0 else ""
	_more_down.text = MORE_DOWN if _first + rows < count else ""
	_more_up.position = Vector2(398, 52)
	_more_down.position = Vector2(398, 166)

	var footer_at := Rect2(24, 188, 438, 124)
	if mode == Mode.EQUIP:
		footer_at = Rect2(24, 252, 438, 62)
	_footer.position = footer_at.position
	_footer.size = footer_at.size
	_footer.max_lines_visible = floori(footer_at.size.y / 15.0)
	_footer.visible = not _footer.text.is_empty() and (listing or mode == Mode.EQUIP)

	# The help strip: the latest message, else what the buttons do.
	_message.position = Vector2(16, 5)
	_message.size = Vector2(440, 18)
	_message.visible = not _message.text.is_empty()
	_hint.position = Vector2(16, 5)
	_hint.size = Vector2(440, 18)
	_hint.text = hint_text()
	_hint.visible = not _message.visible

	_view.redraw()
	if listing and _selected >= _first and _selected < _first + rows:
		_view._cursor(Vector2(44, 54 + (_selected - _first) * LIST_ROW_HEIGHT + LIST_ROW_HEIGHT / 2.0))


## The help strip: why the highlighted command is off, or the buttons.
func hint_text() -> String:
	if mode == Mode.MAIN and _selected >= 0 and _selected < _rows.size() and _rows[_selected] is String:
		var why: String = why_disabled(_rows[_selected])
		if why != "":
			return why
	var pad: bool = InteractPrompt.using_gamepad
	var back: String = PAD_BACK[InteractPrompt.pad_family()] if pad else InteractPrompt.key_name(&"cancel").replace("Escape", "Esc")
	var text: String = "%s Select   %s Back" % [InteractPrompt.interact_glyph(), back]
	if get_party().members.size() > 1 and mode in [Mode.PICK, Mode.ITEMS, Mode.SLOT, Mode.LOOK, Mode.EQUIP,
			Mode.STATUS, Mode.SKILLS]:
		text += "   %s Member" % (PAD_SHOULDERS[InteractPrompt.pad_family()] if pad else "%s/%s" % [
				InteractPrompt.key_name(&"menu_prev"), InteractPrompt.key_name(&"menu_next")])
	if mode == Mode.PICK:
		text = "Choose who.   " + text
	elif mode == Mode.FORMATION:
		text = ["Who moves?", "To which place?", "Press again to confirm."][move_step] + "   " + text
	return text


## The comparison for the highlighted piece, or the member's stats.
func _update_footer() -> void:
	if mode in [Mode.MAIN, Mode.PICK, Mode.STATUS, Mode.FORMATION]:
		return
	var index: int = get_selected()
	if index < 0 or index >= _rows.size():
		return
	var row: Variant = _rows[index]
	var m: CharacterState = get_member()
	var text: String = _stats_text(m, mode != Mode.EQUIP)
	match mode:
		Mode.ITEMS:
			if row is EquipmentData:
				var gear: EquipmentData = row
				text = "%s on %s\n%s" % [gear.display_name, m.data.display_name,
						EquipmentComparison.make(m, m.default_slot(gear), gear, get_party()).describe()]
			elif row is ItemData:
				var held: ItemData = row
				text = held.description if held.description != "" \
						and not held.description.begins_with("PLACEHOLDER") else _stats_text(m)
		Mode.EQUIP:
			if row is int and row == EquipmentData.Slot.WEAPON:
				text = weapon_text(m, m.get_weapon())
				_maybe_reveal_hands(m)
		Mode.SLOT:
			if row is EquipmentData or (row == null and index == 0 and m.get_equipped(slot) != null):
				var gear: EquipmentData = row as EquipmentData
				text = EquipmentComparison.make(m, slot, gear, get_party()).describe()
				if gear != null and gear.kind == EquipmentData.Kind.WEAPON:
					text = weapon_text(m, gear, false) + "\n" + text
				elif gear != null and gear.description != "" and not gear.description.begins_with("PLACEHOLDER"):
					text = gear.description + "\n" + text
		Mode.LOOK:
			var worn: EquipmentData = m.get_equipped(slot)
			text = "Wearing: %s. Looks never change stats." % (worn.display_name if worn else "-")
		Mode.SKILLS:
			text = ""
			if row is AbilityData:
				var move: AbilityData = row
				text = "%d SP. %s\n%s" % [move.stamina_cost, "Not enough SP." if m.stamina < move.stamina_cost
						else "Ready.", _described(move.description)]
			elif row is StyleData:
				text = _described((row as StyleData).description)
			elif row is ContactData:
				var contact: ContactData = row
				text = "%s: %s\n%d Influence in a fight. Ready again after %d of Alex's turns." % [contact.contact_name,
						contact.ability.display_name, contact.influence_cost, contact.cooldown]
			elif row is KitData:
				var kit: KitData = row
				text = "%s\n%s" % [ultimate_condition(kit), _described(kit.ultimate_description)]
		Mode.QUESTS:
			text = "Side stories you've taken on."
			if row is QuestData:
				var quest: QuestData = row
				text = "%s · %s\n%s" % [quest.neighborhood, quest.giver, Quests.objective(quest.id)]
				for line: String in Quests.optional_lines(quest.id):
					text += "\n" + line
				if quest.fund_label != "" and Quests.is_started(quest.id):
					var cents: int = Quests.fund(quest.id)
					text += "\n%s: $%d.%02d" % [quest.fund_label, cents / 100, cents % 100]
		Mode.CHALLENGES:
			text = "Optional fights. Won, open or locked."
			if row is ChallengeData:
				var challenge: ChallengeData = row
				text = "%s · %s\n%s" % [challenge.neighborhood, challenge.host, challenge.rule_text]
				var why: String = Challenges.why_locked(challenge.id)
				if not Challenges.is_done(challenge.id) and why != "":
					text += "\n" + why
		Mode.KEY_ITEMS:
			text = "Needed for the story. They can't be sold, thrown out or used here."
			if row is ItemData:
				var key: ItemData = row
				text = "%s\n%s" % [key.display_name, key.description]
		Mode.VALUABLES:
			text = "Only good for flipping at a buyer."
			if row is ValuableData:
				var item: ValuableData = row
				text = "%s   base $%d   %s" % [item.display_name, item.base_usd, ValuableData.rarity_name(item.rarity)]
				if item.description != "":
					text += "\n" + item.description
				_maybe_laptop_scene(item)
	set_footer(text)


func _on_pick(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	match mode:
		Mode.MAIN:
			_pick_command(index)
		Mode.FORMATION:
			_pick_formation(index)
		Mode.ITEMS:
			_pick_item(index)
		Mode.PICK:
			_pick_member(index)
		Mode.EQUIP:
			slot = index as EquipmentData.Slot
			_selected = 0
			_show_slot()
		Mode.SLOT:
			_pick_slot(index)
		Mode.LOOK:
			_pick_look(index)
		Mode.VALUABLES:
			_pick_valuable(index)
		Mode.QUESTS, Mode.CHALLENGES, Mode.KEY_ITEMS, Mode.SKILLS:
			if _rows[index] is String:
				_back()


func _pick_valuable(index: int) -> void:
	var row: Variant = _rows[index]
	if not row is ItemData:
		if row is String:
			_back()
		return
	var item: ItemData = row
	if _discarding != item:
		_discarding = item
		set_message("Pick again to throw out: %s" % item.display_name)
		return
	var thrown: bool = GameState.inventory.discard(item)
	show_valuables()
	set_message(("Threw out: %s" % item.display_name) if thrown else "%s can't be thrown out." % item.display_name)


## Darius looks at the broken laptop the first time it's inspected with him
## in the party.
func _maybe_laptop_scene(item: ValuableData) -> void:
	if item.id != &"broken_titanium_laptop" or GameState.is_flag_set(LAPTOP_FLAG) \
			or get_party().get_member(&"darius") == null:
		return
	GameState.set_flag(LAPTOP_FLAG)
	last_lines = LAPTOP_LINES
	var level: Level = get_tree().current_scene as Level if is_inside_tree() else null
	if level != null and level.dialogue_box != null:
		close()
		level.dialogue_box.play(DialogueScript.parse("== start\n" + LAPTOP_LINES))


func _pick_command(index: int) -> void:
	var id: String = _rows[index]
	var why: String = why_disabled(id)
	if why != "":
		set_message(why)
		return
	set_message("")
	_main_row = index
	_origin = id
	# A submenu starts at the top; Back returns to this row.
	_selected = 0
	_first = 0
	match id:
		"items":
			_show_items()
		"equipment":
			_open_section(Mode.EQUIP)
		"status":
			_open_section(Mode.STATUS)
		"skills":
			_open_section(Mode.SKILLS)
		"formation":
			_show_formation()
		"relationships":
			open_relationships()
		"map":
			_open_map()
		"save":
			_origin = ""
			_selected = index
			save_game()
		"key_items":
			show_key_items()
		"valuables":
			show_valuables()
		"quests":
			show_quests()
		"challenges":
			show_challenges()
		"pause":
			close()
			pause_menu.open()


func _open_section(section: Mode) -> void:
	if get_party().members.size() > 1:
		_show_pick(section)
	else:
		_show_section(section)


func _show_section(section: Mode) -> void:
	match section:
		Mode.EQUIP:
			_show_equip()
		Mode.STATUS:
			_show_status()
		Mode.SKILLS:
			_show_skills()


## The map is its own screen: close, open it, come back when it closes.
func _open_map() -> void:
	var map: NeighborhoodMap = _map()
	close()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_open() or not is_instance_valid(map):
		return
	map.open()
	if map.is_open():
		_map_up = map


func _pick_member(index: int) -> void:
	member_index = index
	if _pending == null:
		_show_section(_pick_for)
		return
	var item: ItemData = _pending
	_pending = null
	_show_items()
	_select(_item_row)
	_apply_item(item)


func _pick_item(index: int) -> void:
	var row: Variant = _rows[index]
	if row is String:
		_back()
		return
	if not row is ItemData:
		return
	var item: ItemData = row
	_item_row = index
	if not item is EquipmentData:
		if item.refuse_use_line != "":
			set_message(item.refuse_use_line)
			return
		if item.keepsake or item.quest_item:
			set_message(item.description if item.description != "" else "%s. Not for sale." % item.display_name)
			return
	if get_party().members.size() > 1:
		_pending = item
		set_message("")
		_show_pick(Mode.ITEMS)
		return
	_apply_item(item)


## Feeds [param item] to the chosen member, or puts it on them.
func _apply_item(item: ItemData) -> void:
	var m: CharacterState = get_member()
	if item is EquipmentData:
		var gear: EquipmentData = item
		var why: String = get_party().why_cannot_equip(m, gear)
		if why == "" and get_party().equip(m, gear):
			set_message("Put on: %s (%s)" % [gear.display_name, gear.describe_modifiers()])
		else:
			set_message(why)
		_reopen()
		return
	var health_before: int = m.health
	var stamina_before: int = m.stamina
	if GameState.inventory.use(item, m):
		# With company, say whose it was.
		var who: String = "%s, " % m.data.display_name if get_party().members.size() > 1 else ""
		if item.fragrance != null:
			var reaction: String = ""
			if item.id == &"swing_for_men":
				reaction = {
					&"player": "what, someone said it smelled nice on me",
					&"alex": '“SOMEONE” who usually smells like iodine',
					&"darius": "Bro, that smells like gasoline",
					&"tina": "oooo, what is that????",
				}.get(m.data.id, "")
			set_message("%s: %s" % [m.data.display_name, reaction] if reaction != "" else
					"%s · %s · next fight" % [m.data.display_name, item.display_name])
		else:
			set_message("%s: %s (%s%s)" % [item.get_use_verb(), item.display_name, who, ItemData.describe_restored(
					m.health - health_before, m.stamina - stamina_before)])
		used.emit(item)
	else:
		if item.fragrance != null and m.scent != null:
			set_message("%s already has %s on." % [m.data.display_name, m.scent.display_name])
		else:
			set_message("Not needed right now.")
	_reopen()


## Writes the one save slot with the player standing where they are now
## (task 20). Not while a fight is in progress or with nobody on the map.
func save_game() -> bool:
	if GameState.encounter != null or not is_instance_valid(player) or GameState.level_path.is_empty():
		set_message("Can't save here.")
		return false
	var data: Dictionary = SaveGame.snapshot(GameState, player.global_position, player.facing)
	if SaveGame.write(data):
		set_message("Game saved.")
		return true
	set_message("Couldn't save the game.")
	return false


func _pick_slot(index: int) -> void:
	var row: Variant = _rows[index]
	var m: CharacterState = get_member()
	if row is String:
		if row == "look":
			_slot_row = index
			_selected = 0
			_show_looks()
		else:
			_back()
		return
	if row == null:
		var worn: EquipmentData = m.get_equipped(slot)
		if worn != null and get_party().unequip(m, slot):
			set_message("Took off: %s" % worn.display_name)
	else:
		var gear: EquipmentData = row
		var why: String = get_party().why_cannot_equip(m, gear, slot)
		if why == "" and get_party().equip(m, gear, slot):
			set_message("Put on: %s" % gear.display_name)
		else:
			set_message(why)
			return
	_finish_change()


func _pick_look(index: int) -> void:
	var row: Variant = _rows[index]
	if row is String:
		_back()
		return
	var look: EquipmentData = row as EquipmentData
	if get_party().set_look(get_member(), slot, look):
		set_message("Look: %s" % (look.display_name if look != null else "what's worn"))
	_finish_change()


## Rebuilds the item list, keeping the message and the row.
func _reopen() -> void:
	var message: String = get_message()
	var at: int = _selected
	_show_items()
	_select(clampi(at, 0, _rows.size() - 1))
	set_message(message)


## A weapon's card: its description, the inscription, its family and basic
## attack, and whether [param m] is proficient. [param weapon] null: bare
## hands. [param full] adds the passives.
static func weapon_text(m: CharacterState, weapon: EquipmentData, full: bool = true) -> String:
	var lines := PackedStringArray()
	var family: EquipmentData.Family = EquipmentData.Family.UNARMED
	if weapon != null and weapon.family != EquipmentData.Family.NONE:
		family = weapon.family
	var rules: FamilyData = EquipmentCatalog.get_family(family)
	if weapon == null:
		lines.append("Bare hands.")
	elif not weapon.description.begins_with("PLACEHOLDER"):
		lines.append(weapon.description)
	if weapon != null and weapon.inscription != "":
		lines.append(weapon.inscription)
	if rules != null:
		var recovery: float = EquipmentComparison.recovery_with(m, EquipmentData.Slot.WEAPON, weapon) \
				if weapon == null or m.get_equipped(EquipmentData.Slot.WEAPON) != weapon else m.get_basic_recovery()
		lines.append("%s · %s recovery%s" % [rules.display_name, EquipmentComparison.recovery_name(recovery),
				" · proficient" if m.is_proficient(family) else ""])
	if full and weapon != null:
		var said := PackedStringArray()
		for passive: PassiveData in weapon.passives:
			var what: String = passive.affects if passive.affects != "" else passive.display_name
			if passive.effect != &"ultimate_note" and passive.helps(m.data) and not said.has(what):
				said.append(what)
		if not said.is_empty():
			lines.append("Passives: " + ", ".join(said))
	return "\n".join(lines)
