class_name WorldInspector
extends CanvasLayer
## Development readout of the persistent world (ADR 0031): where the player
## is, side stories and their stages, places found and every story flag.
## F7 in debug builds; never created in release builds. Read only.

const KEY: Key = KEY_F7

var level: Level
var _panel: PanelContainer
var _label: Label


func _ready() -> void:
	layer = 70
	visible = false
	_panel = PanelContainer.new()
	_panel.position = Vector2(8, 8)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 9)
	_panel.add_child(_label)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY:
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		_label.text = report()


## The readout as text.
func report() -> String:
	var lines := PackedStringArray()
	var hood: Neighborhood = Neighborhood.for_level(level.scene_file_path)
	var cell: Vector2i = Vector2i((level.player.global_position / Neighborhood.TILE).floor())
	lines.append("%s  cell %d,%d" % [level.scene_file_path.get_file().get_basename(), cell.x, cell.y])
	if hood != null:
		var street: String = level.neighborhood_map.current_street() if level.neighborhood_map != null else ""
		lines.append("%s  %s" % [hood.display_name, street if street != "" else "(no street)"])
		var found := PackedStringArray()
		for place: Dictionary in hood.places:
			if GameState.is_flag_set(NeighborhoodMap.found_flag(place["id"])):
				found.append(place["id"])
		lines.append("found: %s" % ", ".join(found))
	var party := PackedStringArray()
	for member: CharacterState in GameState.party.members:
		party.append("%s %d/%d" % [member.data.id, member.health, member.get_max_health()])
	lines.append("party: %s" % ", ".join(party))
	for quest: QuestData in Quests.get_all():
		var state: String = "done" if Quests.is_done(quest.id) else ("stage %d" % Quests.stage(quest.id))
		if not Quests.is_available(quest.id):
			state = "locked"
		lines.append("%s: %s" % [quest.id, state])
	var flags: Dictionary[StringName, Variant] = GameState.get_flags()
	var keys: Array = flags.keys()
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var row := PackedStringArray()
	for flag: StringName in keys:
		if not String(flag).begins_with("quest_"):
			row.append(String(flag) if flags[flag] is bool and flags[flag] else "%s=%s" % [flag, flags[flag]])
		if row.size() == 4:
			lines.append("  ".join(row))
			row.clear()
	if not row.is_empty():
		lines.append("  ".join(row))
	return "\n".join(lines)
