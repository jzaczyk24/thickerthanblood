extends ListMenu
## The development tools menu: F2, or both sticks clicked in and held. Added
## by [Level] by path, only when [member Level.dev_tools_allowed] says so.
## Pauses the game while open. Cancel goes back a page; menu_open closes.
## See docs/DEV_TOOLS.md.

const Tools: GDScript = preload("res://src/debug/dev_tools.gd")
const CollisionView: GDScript = preload("res://src/debug/dev_collision_view.gd")
const Roaming: GDScript = preload("res://src/debug/roaming_prototype.gd")
const KEY: Key = KEY_F2
## Seconds both sticks must stay clicked.
const CHORD_HOLD: float = 0.6
const TITLES: Dictionary[StringName, String] = {
	&"root": "DEV TOOLS", &"teleport": "Teleport", &"flags": "Story flags", &"flag": "Flag",
	&"stories": "Side stories", &"story": "Story", &"party": "Party", &"member": "Member",
	&"inventory": "Inventory", &"bag": "Bag (left/right: -/+)", &"items": "Add item",
	&"equipment": "Add equipment", &"encounters": "Encounter test", &"save": "Save file",
	&"confirm_save": "Overwrite the saved game?",
}
const FOOTER: String = "Cancel: back · Tab/Start: close"

## Whether collision is drawn; kept across level changes.
static var show_collision: bool = false

var level: Level

## Open pages, root first: each [page, argument, cursor].
var _pages: Array[Array] = []
## This page's rows: {label, pick, left, right} (callables optional).
var _rows: Array[Dictionary] = []
var _view: Node2D
var _sticks: Dictionary[JoyButton, bool] = {}
var _held_for: float = 0.0
var _chord_used: bool = false
## A dialogue to play once the menu has closed.
var _dialogue: String = ""


func _init() -> void:
	super()
	name = "DevMenu"
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if show_collision:
		_apply_collision.call_deferred()


func _exit_tree() -> void:
	if is_open():
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if key != null and key.pressed and not key.echo and key.keycode == KEY:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif button != null and button.button_index in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
		_sticks[button.button_index] = button.pressed


func _process(delta: float) -> void:
	var both: bool = _sticks.get(JOY_BUTTON_LEFT_STICK, false) and _sticks.get(JOY_BUTTON_RIGHT_STICK, false)
	if not both:
		_held_for = 0.0
		_chord_used = false
		return
	_held_for += delta
	if _held_for >= CHORD_HOLD and not _chord_used:
		_chord_used = true
		if is_open():
			close()
		else:
			open()


## Opens over plain walking only: not in a conversation, another menu or a
## staged scene.
func can_open() -> bool:
	return Tools.allowed() and not get_tree().paused and level.player.controls_enabled \
			and (level.dialogue_box == null or not level.dialogue_box.is_open())


func open() -> void:
	if is_open() or not can_open():
		return
	get_tree().paused = true
	player = level.player
	_pages.clear()
	_push(&"root")


func close() -> void:
	if not is_open():
		return
	super.close()
	# Unpause a tick later, so the closing press reaches nothing underneath.
	await get_tree().physics_frame
	if not is_open():
		get_tree().paused = false


func get_page() -> StringName:
	return _pages.back()[0] if is_open() else &""


func _physics_process(_delta: float) -> void:
	if not is_open():
		if _dialogue != "" and not get_tree().paused:
			_play(_dialogue)
			_dialogue = ""
		return
	var pick: bool = _guard.take(&"interact")
	var cancel: bool = _guard.take(&"cancel")
	# Esc is both cancel and menu_open: back comes first.
	var shut: bool = _guard.take(&"menu_open")
	if cancel:
		_back()
	elif shut:
		close()
	elif pick:
		_on_pick(get_selected())
	elif Input.is_action_just_pressed(&"move_down"):
		_move(1)
	elif Input.is_action_just_pressed(&"move_up"):
		_move(-1)
	elif Input.is_action_just_pressed(&"move_left"):
		_side(&"left", -10)
	elif Input.is_action_just_pressed(&"move_right"):
		_side(&"right", 10)


func _on_pick(index: int) -> void:
	_run(index, &"pick")


## Left and right change the row's value where it has one, else skip ten rows.
func _side(which: StringName, jump: int) -> void:
	if _rows[get_selected()].has(which):
		_run(get_selected(), which)
	else:
		_select(clampi(get_selected() + jump, 0, _rows.size() - 1))


func _run(index: int, which: StringName) -> void:
	if index < 0 or index >= _rows.size() or not _rows[index].has(which):
		return
	set_message("")
	(_rows[index][which] as Callable).call()
	if is_open():
		_refresh()


func _push(page: StringName, argument: Variant = null) -> void:
	if not _pages.is_empty():
		_pages.back()[2] = get_selected()
	_pages.append([page, argument, 0])
	_refresh()
	_select(0)


func _back() -> void:
	if _pages.size() <= 1:
		close()
		return
	_pages.pop_back()
	set_message("")
	var cursor: int = _pages.back()[2]
	_refresh()
	_select(clampi(cursor, 0, _rows.size() - 1))


func _refresh() -> void:
	var page: StringName = _pages.back()[0]
	_rows = _build_rows(page, _pages.back()[1])
	if _rows.is_empty():
		_rows = [_row("(nothing here)")]
	var labels := PackedStringArray()
	for row: Dictionary in _rows:
		labels.append(row["label"])
	var title: String = TITLES[page]
	if page in [&"flag", &"story", &"member"]:
		title += " · %s" % str(_pages.back()[1])
	show_list(title, labels, FOOTER)


static func _row(label: String, actions: Dictionary = {}) -> Dictionary:
	var row: Dictionary = actions.duplicate()
	row["label"] = label
	return row


func _link(label: String, page: StringName, argument: Variant = null) -> Dictionary:
	return _row(label, {"pick": func() -> void: _push(page, argument)})


func _build_rows(page: StringName, argument: Variant) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match page:
		&"root":
			for name: StringName in [&"teleport", &"flags", &"stories", &"party", &"inventory", &"encounters"]:
				rows.append(_link(TITLES[name], name))
			rows.append(_row("Show collision: %s" % ("on" if show_collision else "off"),
					{"pick": toggle_collision}))
			var roaming: Node = get_tree().root.get_node_or_null(Roaming.NODE_NAME)
			rows.append(_row("Roaming groups (prototype): %s" % ("on" if roaming != null else "off"),
					{"pick": toggle_roaming}))
			if roaming != null:
				rows.append(_row("Roaming: next timed route (now %d)" % roaming.route, {"pick": roaming.start_route}))
			rows.append(_link(TITLES[&"save"], &"save"))
		&"teleport":
			for place: Dictionary in Tools.destinations():
				rows.append(_row(place["label"], {"pick": _teleport.bind(place["scene"], place["spawn"])}))
		&"flags":
			for flag: StringName in Tools.flag_names():
				rows.append(_link("%s = %s" % [flag, GameState.get_flag(flag)], &"flag", flag))
		&"flag":
			var flag: StringName = argument
			rows.append(_row("Value: %s" % str(GameState.get_flag(flag, "(cleared)"))))
			rows.append(_row("Toggle on/off", {"pick": Tools.toggle_flag.bind(flag)}))
			rows.append(_row("Number (left/right)", {"left": Tools.step_flag.bind(flag, -1),
					"right": Tools.step_flag.bind(flag, 1)}))
			rows.append(_row("Clear", {"pick": Tools.clear_flag.bind(flag)}))
		&"stories":
			rows.append(_row("Load development test stories", {"pick": _load_dev_stories}))
			for quest: QuestData in Quests.get_all():
				rows.append(_link("%s: %s" % [quest.id, Tools.story_state(quest.id)], &"story", quest.id))
		&"story":
			var id: StringName = argument
			rows.append(_row("State: %s" % Tools.story_state(id)))
			rows.append(_row("Stage up", {"pick": Tools.step_stage.bind(id, 1)}))
			rows.append(_row("Stage down", {"pick": Tools.step_stage.bind(id, -1)}))
			rows.append(_row("Reset", {"pick": Tools.reset_story.bind(id)}))
			rows.append(_row("Complete (pays rewards)", {"pick": _complete.bind(id)}))
			if Tools.dialogue_path(id) != "":
				rows.append(_row("Play dialogue", {"pick": play_dialogue.bind(id)}))
		&"party":
			for member: CharacterState in GameState.party.members:
				rows.append(_link("%s  L%d  HP %d/%d" % [member.data.id, member.get_level(), member.health,
						member.get_max_health()], &"member", member.data.id))
			for id: StringName in Tools.absent_members():
				rows.append(_row("Add %s" % id, {"pick": Tools.add_member.bind(id)}))
		&"member":
			var member: CharacterState = GameState.party.get_member(argument)
			var level_step: Callable = func(step: int) -> void: Tools.set_level(member, member.get_level() + step)
			var xp_step: Callable = func(step: int) -> void: Tools.set_xp(member, member.xp + step)
			rows.append(_row("Level %d (left/right)" % member.get_level(),
					{"left": level_step.bind(-1), "right": level_step.bind(1)}))
			rows.append(_row("XP %d (left/right: 100)" % member.xp,
					{"left": xp_step.bind(-100), "right": xp_step.bind(100)}))
			rows.append(_row("Full heal (HP %d/%d, SP %d/%d)" % [member.health, member.get_max_health(),
					member.stamina, member.get_max_stamina()], {"pick": Tools.full_heal.bind(member)}))
			rows.append(_row("Knock out", {"pick": Tools.knock_out.bind(member)}))
		&"inventory":
			rows.append(_link("Bag", &"bag"))
			rows.append(_link("Add item", &"items"))
			rows.append(_link("Add equipment", &"equipment"))
		&"bag":
			for item: ItemData in GameState.inventory.get_items():
				rows.append(_row("%s x%d" % [item.display_name, GameState.inventory.get_count(item)],
						{"left": Tools.remove_item.bind(item), "right": _add.bind(item)}))
		&"items":
			for item: ItemData in Tools.all_items():
				rows.append(_row("%s (%d)" % [item.display_name, GameState.inventory.get_count(item)],
						{"pick": _add.bind(item)}))
		&"equipment":
			for item: EquipmentData in EquipmentCatalog.get_all():
				rows.append(_row("%s [%s]" % [item.display_name, item.id], {"pick": _add.bind(item)}))
		&"encounters":
			for path: String in Tools.encounter_paths():
				rows.append(_row(path.trim_prefix(Tools.ENCOUNTER_DIR).get_basename(),
						{"pick": _fight.bind(path)}))
		&"save":
			for line: String in Tools.save_summary():
				rows.append(_row(line))
			rows.append(_link("Save now", &"confirm_save"))
		&"confirm_save":
			rows.append(_row("Cancel", {"pick": _back}))
			rows.append(_row("Save now", {"pick": _save}))
	return rows


## The roaming groups prototype: off until picked here; its node outlives
## level changes and combat.
func toggle_roaming() -> void:
	var existing: Node = get_tree().root.get_node_or_null(Roaming.NODE_NAME)
	if existing != null:
		existing.despawn()
		existing.free()
	else:
		get_tree().root.add_child(Roaming.new())


## Turns the collision drawing on or off.
func toggle_collision() -> void:
	show_collision = not show_collision
	_apply_collision()


func _apply_collision() -> void:
	if show_collision and _view == null:
		_view = CollisionView.new() as Node2D
		_view.set(&"root", level)
		level.add_child(_view)
	elif not show_collision and _view != null:
		_view.queue_free()
		_view = null


## Plays story [param id]'s development dialogue once the menu has closed.
func play_dialogue(id: StringName) -> void:
	if level.dialogue_box == null:
		set_message("This level has no dialogue box.")
		return
	_dialogue = Tools.dialogue_path(id)
	close()


func _play(path: String) -> void:
	var script: DialogueScript = DialogueScript.load_file(path)
	var box: DialogueBox = level.dialogue_box
	if not Tools.allowed() or script == null or not script.is_valid() or box.is_open():
		return
	var notes := PackedStringArray()
	var on_event: Callable = func(event: StringName) -> void: notes.append_array(WorldEvents.handle(event))
	box.event_raised.connect(on_event)
	box.closed.connect(func() -> void:
		box.event_raised.disconnect(on_event)
		# A fight the script asked for starts now, as after talking to someone.
		if WorldEvents.requested_fight != null and WorldEvents.begin_requested_fight(get_tree(), level.player):
			return
		if not notes.is_empty():
			box.play.call_deferred(DialogueScript.parse("== start\n" + "\n".join(notes).replace(":", " ·") + "\n")),
		CONNECT_ONE_SHOT)
	box.play(script)


func _load_dev_stories() -> void:
	Tools.load_dev_stories()


func _complete(id: StringName) -> void:
	set_message("\n".join(Tools.complete_story(id)))


func _add(item: ItemData) -> void:
	set_message("Added %s." % item.display_name if Tools.add_item(item) else "The party already has it.")


func _save() -> void:
	var saved: bool = Tools.save_now(level.player.global_position, level.player.facing)
	_back()
	set_message("Saved." if saved else "Could not save.")


## Unpauses and hides, for leaving the level.
func _drop() -> void:
	_open = false
	visible = false
	get_tree().paused = false


func _teleport(scene: String, spawn: StringName) -> void:
	if Tools.set_destination(scene, spawn):
		_drop()
		get_tree().change_scene_to_file.call_deferred(scene)


func _fight(path: String) -> void:
	if Tools.start_encounter(path, level.player.global_position, level.player.facing):
		_drop()
		get_tree().change_scene_to_file.call_deferred(GameState.COMBAT_SCENE)
