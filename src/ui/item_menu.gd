class_name ItemMenu
extends ListMenu
## The party's items and equipment, opened with menu_open while walking.
## Picking food feeds it to the chosen member; picking a carried piece puts
## it on them in its usual slot. Below the items: who is chosen (when more
## than one is in the party; pick to switch), then their eight slots
## (docs/COMBAT_DESIGN.md, "Equipment"). Picking a slot lists what could go
## there, with a comparison of stats, passives and the party's next turns
## for whichever piece is highlighted; it also changes the slot's look.
## Cancel steps back out. A stand-in for the pause menu (task 13).
## Resale goods live in their own Valuables category (ADR 0018): one row
## opens it, showing each one's base value, rarity and inspection copy.
## Valuables do nothing here; picking one twice discards it.

signal used(item: ItemData)

enum Mode { MAIN, SLOT, LOOK, VALUABLES, QUESTS, CHALLENGES, KEY_ITEMS }

var mode: Mode = Mode.MAIN
## Whose equipment is showing (index into the party).
var member_index: int = 0
## The slot being changed in SLOT and LOOK modes.
var slot: EquipmentData.Slot = EquipmentData.Slot.HEADGEAR

var _items: Array[ItemData] = []
## MAIN rows: what each row is. SLOT and LOOK rows: the piece (null for
## "take off" / "show what's worn") or a command string.
var _rows: Array = []
## The valuable picked once in VALUABLES mode: picked again, it's discarded.
var _discarding: ItemData
## Wired by the level.
var pause_menu: PauseMenu
## The row each submenu was opened from, to come back to.
var _main_row: int = 0
var _slot_row: int = 0
## First Broken Titanium Laptop inspection with Darius in the party, verbatim
## from docs/QUEENS_DEEP_CUTS.md. Played once (flag).
const LAPTOP_FLAG: StringName = &"seen_broken_laptop_with_darius"
const LAPTOP_LINES: String = "DARIUS: Why’s the screen pointing the other way?\nSERGIO: Convertible.\nDARIUS: Motherfucker.\n"
## The last scene played here (for tests); shown in the level's dialogue box.
var last_lines: String = ""


func _physics_process(delta: float) -> void:
	if not is_open():
		if is_instance_valid(player) and player.controls_enabled and _guard.take(&"menu_open"):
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
	super(delta)


## The relationship menu, opened from the last row (ADR 0017).
var relationships: RelationshipMenu


func open_relationships() -> RelationshipMenu:
	if relationships == null:
		relationships = RelationshipMenu.new()
		relationships.player = player
		relationships.closed.connect(_on_relationships_closed)
		if get_parent() != null:
			add_sibling(relationships)
		else:
			add_child(relationships)
	close()
	relationships.open()
	return relationships


## Closing Relationships goes back to the item menu, on its row.
func _on_relationships_closed() -> void:
	if is_open():
		return
	open()
	_select(maxi(_rows.find("relationships"), 0))


func get_party() -> Party:
	return GameState.party


## The member whose equipment is showing.
func get_member() -> CharacterState:
	var members: Array[CharacterState] = get_party().members
	return members[clampi(member_index, 0, members.size() - 1)]


func open() -> void:
	mode = Mode.MAIN
	_show_main()


func _show_main() -> void:
	var m: CharacterState = get_member()
	_items = GameState.inventory.get_non_valuables()
	_rows.clear()
	var options := PackedStringArray()
	for item: ItemData in _items:
		var line: String = "%s   x%d" % [item.display_name, GameState.inventory.get_count(item)]
		if item is EquipmentData:
			var gear: EquipmentData = item
			line += "   (%s%s)" % [EquipmentData.kind_name(gear.kind),
					", " + gear.describe_modifiers() if gear.describe_modifiers() != "" else ""]
		elif item.keepsake:
			line += "   (keepsake)"
		options.append(line)
		_rows.append(item)
	if _items.is_empty():
		options.append("(nothing)")
		_rows.append(null)
	options.append("Valuables (%d)" % GameState.inventory.get_valuables().size())
	_rows.append("valuables")
	options.append("Key Items (%d)" % GameState.inventory.get_key_items().size())
	_rows.append("key_items")
	if get_party().members.size() > 1:
		options.append("Items and gear for: %s  (pick to switch)" % m.data.display_name)
		_rows.append("member")
	for value: int in EquipmentData.Slot.values():
		var at := value as EquipmentData.Slot
		options.append(_slot_line(m, at))
		_rows.append(at)
	options.append("Side stories (%d)..." % Quests.journal().size())
	_rows.append("quests")
	options.append("Challenges (%d/%d)..." % [Challenges.done_count(), Challenges.get_all().size()])
	_rows.append("challenges")
	options.append("Relationships...")
	_rows.append("relationships")
	options.append("Save game")
	_rows.append("save")
	if pause_menu != null:
		options.append("Return to title or quit...")
		_rows.append("pause")
	show_list("Items", options, _stats_text(m))
	_update_footer()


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


static func _stats_text(m: CharacterState) -> String:
	var stats: StatBlock = m.get_stats()
	return "%s  HP %d/%d   SP %d/%d\nSTR %d  VIT %d  SPD %d  TEC %d  LCK %d" % [m.data.display_name,
			m.health, m.get_max_health(), m.stamina, m.get_max_stamina(),
			stats.attack, stats.defense, stats.speed, stats.technique, stats.luck]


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
	if mode == Mode.LOOK:
		_show_slot()
		_select(_slot_row)
	else:
		mode = Mode.MAIN
		_show_main()
		_select(clampi(_main_row, 0, _rows.size() - 1))


## Back to the main list from a finished change, keeping its message.
func _finish_change() -> void:
	mode = Mode.MAIN
	_reopen()
	_select(clampi(_main_row, 0, _rows.size() - 1))


func _select(index: int) -> void:
	super(index)
	if is_open():
		_update_footer()


## The comparison for the highlighted piece, or the member's stats.
func _update_footer() -> void:
	var index: int = get_selected()
	if index < 0 or index >= _rows.size():
		return
	var row: Variant = _rows[index]
	var m: CharacterState = get_member()
	var text: String = _stats_text(m)
	match mode:
		Mode.MAIN:
			if row is EquipmentData:
				var gear: EquipmentData = row
				text = "%s on %s\n%s" % [gear.display_name, m.data.display_name,
						EquipmentComparison.make(m, m.default_slot(gear), gear, get_party()).describe()]
			elif row is int and row == EquipmentData.Slot.WEAPON:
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
		Mode.QUESTS:
			text = "Side stories you've taken on."
			if row is QuestData:
				var quest: QuestData = row
				text = "%s · %s\n%s" % [quest.neighborhood, quest.giver, Quests.objective(quest.id)]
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
			_pick_main(index)
		Mode.SLOT:
			_pick_slot(index)
		Mode.LOOK:
			_pick_look(index)
		Mode.VALUABLES:
			_pick_valuable(index)
		Mode.QUESTS, Mode.CHALLENGES, Mode.KEY_ITEMS:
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


func _pick_main(index: int) -> void:
	var row: Variant = _rows[index]
	var m: CharacterState = get_member()
	if row is String and row == "member":
		member_index = wrapi(member_index + 1, 0, get_party().members.size())
		_reopen()
		return
	if row is String and row == "relationships":
		open_relationships()
		return
	if row is String and row == "pause":
		close()
		pause_menu.open()
		return
	if row is String and row == "save":
		save_game()
		return
	if row is String and row in ["valuables", "key_items", "quests", "challenges"] or row is int:
		# A submenu starts at the top; Back returns to this row.
		_main_row = index
		_selected = 0
	if row is String and row == "valuables":
		show_valuables()
		return
	if row is String and row == "key_items":
		show_key_items()
		return
	if row is String and row == "quests":
		show_quests()
		return
	if row is String and row == "challenges":
		show_challenges()
		return
	if row is int:
		slot = row as EquipmentData.Slot
		_show_slot()
		return
	if not row is ItemData:
		return
	var item: ItemData = row
	if item is EquipmentData:
		var gear: EquipmentData = item
		var why: String = get_party().why_cannot_equip(m, gear)
		if why == "" and get_party().equip(m, gear):
			set_message("Put on: %s (%s)" % [gear.display_name, gear.describe_modifiers()])
		else:
			set_message(why)
		_reopen()
		return
	if item.refuse_use_line != "":
		set_message(item.refuse_use_line)
		_reopen()
		return
	if item.keepsake or item.quest_item:
		set_message(item.description if item.description != "" else "%s. Not for sale." % item.display_name)
		_reopen()
		return
	var health_before: int = m.health
	var stamina_before: int = m.stamina
	if GameState.inventory.use(item, m):
		# With company, say whose it was.
		var who: String = "%s, " % m.data.display_name if get_party().members.size() > 1 else ""
		set_message("%s: %s (%s%s)" % [item.get_use_verb(), item.display_name, who, ItemData.describe_restored(
				m.health - health_before, m.stamina - stamina_before)])
		used.emit(item)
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


## Rebuilds the main list, keeping the message.
func _reopen() -> void:
	var message: String = get_message()
	_show_main()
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
