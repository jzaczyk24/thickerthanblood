class_name StatusEffect
extends RefCounted
## One [StatusData] on a fighter: where it came from and how many of the
## fighter's turns it has left, for the inspection panel.

var data: StatusData
## Who put it on, or null (an item, the encounter).
var source: Combatant
var turns_left: int


func _init(status: StatusData, from: Combatant) -> void:
	data = status
	source = from
	turns_left = status.duration


func describe() -> String:
	var from: String = (" from %s" % source.get_display_name()) if source != null else ""
	return "%s%s, %d turn%s" % [data.display_name, from, turns_left, "" if turns_left == 1 else "s"]
