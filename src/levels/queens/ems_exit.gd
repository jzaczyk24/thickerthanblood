extends Door
## The EMS station's way out. Once Tina's personal story is finished, the
## flashlight changes hands on the way through these doors, once per save.
## The reward itself is the quest's; this only shows it (docs/EMS_STATION.md).

const QUEST: StringName = &"tina_personal_story"
const SEEN: StringName = &"ems_handoff_seen"
const ART: Texture2D = preload("res://assets/environment/ems_station/handoff.png")

var _showing: bool = false


static func handoff_due() -> bool:
	return Quests.is_done(QUEST) and not GameState.is_flag_set(SEEN)


func use() -> void:
	if _showing:
		return
	var level: Level = get_tree().current_scene as Level if is_inside_tree() else null
	if level != null and handoff_due():
		_showing = true
		var view: ViewInsert = ViewInsert.open(level, ART)
		view.closed.connect(_leave)
		return
	super()


func _leave() -> void:
	GameState.set_flag(SEEN)
	_showing = false
	use()
