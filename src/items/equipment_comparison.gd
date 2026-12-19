class_name EquipmentComparison
extends RefCounted
## What changes if a party member puts a piece on (or leaves a slot empty):
## every stat, the passives gained and lost, who among them actually
## benefits, and the party's next turns before and after
## (docs/COMBAT_DESIGN.md: "Show a queue preview when changing speed gear",
## "Show the affected actions in the comparison panel"). Changes nothing.

var member: CharacterState
var slot: EquipmentData.Slot
## The piece being tried, or null for an empty slot.
var candidate: EquipmentData
## What's worn there now, or null.
var current: EquipmentData
var before: StatBlock
var after: StatBlock
## Passives that come with the candidate and not the current piece.
var gained: Array[PassiveData] = []
## Passives the current piece has that the candidate doesn't.
var lost: Array[PassiveData] = []
## Party members by display name, soonest first, for the next
## [constant TurnTimeline.FORECAST_LENGTH] turns, with the change and without.
var order_before: PackedStringArray = []
var order_after: PackedStringArray = []
## Why it can't be worn here ("" if it can).
var blocked: String = ""


## Compares [param item] (null: empty) in [param at] on [param who]. The
## turn preview uses the rest of [param party] (may be null: just them).
static func make(who: CharacterState, at: EquipmentData.Slot, item: EquipmentData,
		party: Party = null) -> EquipmentComparison:
	var c := EquipmentComparison.new()
	c.member = who
	c.slot = at
	c.candidate = item
	c.current = who.get_equipped(at)
	c.before = who.get_stats()
	c.after = who.stats_with(at, item)
	if item != null:
		c.blocked = party.why_cannot_equip(who, item, at) if party != null else who.why_cannot_wear(item, at)
		if c.blocked == "Already worn there.":
			c.blocked = ""
	var old: Array[PassiveData] = []
	if c.current != null:
		old = c.current.passives
	var new: Array[PassiveData] = []
	if item != null:
		new = item.passives
	for p: PassiveData in new:
		if not old.has(p):
			c.gained.append(p)
	for p: PassiveData in old:
		if not new.has(p):
			c.lost.append(p)
	var members: Array[CharacterState] = [who]
	if party != null:
		members = party.members.duplicate()
		if not members.has(who):
			members.append(who)
	c.order_before = _forecast(members, who, c.before.speed)
	c.order_after = _forecast(members, who, c.after.speed)
	return c


## Stat changes as "VIT 8 > 13 (+5)", only for stats that change.
func describe_stats() -> PackedStringArray:
	var out := PackedStringArray()
	for pair: Array in StatBlock.LABELS:
		var a: int = before.get(pair[1])
		var b: int = after.get(pair[1])
		if a != b:
			out.append("%s %d>%d (%+d)" % [pair[0], a, b, b - a])
	return out


## Passive changes with who benefits and what they touch: "+ Shock Watch
## (Unarmed attacks)", "+ Swiss Automatic: only Alex benefits".
func describe_passives() -> PackedStringArray:
	var out := PackedStringArray()
	for p: PassiveData in gained:
		out.append("+ " + _passive_line(p))
	for p: PassiveData in lost:
		out.append("- " + _passive_line(p))
	return out


## True if the turn preview differs.
func changes_turn_order() -> bool:
	return order_before != order_after


## Everything, in a few lines, for a menu footer.
func describe() -> String:
	var lines := PackedStringArray()
	if blocked != "":
		lines.append(blocked)
	var stats: PackedStringArray = describe_stats()
	lines.append("  ".join(stats) if not stats.is_empty() else "No stat change.")
	lines.append_array(describe_passives())
	if changes_turn_order():
		lines.append("Turns: %s" % " ".join(_initials(order_before)))
		lines.append("    -> %s" % " ".join(_initials(order_after)))
	return "\n".join(lines)


func _passive_line(p: PassiveData) -> String:
	var line: String = p.display_name
	if p.affects != "":
		line += " (%s)" % p.affects
	if not p.helps(member.data):
		line += ": no use to %s" % member.data.display_name
	elif not p.benefits.is_empty():
		line += ": only %s benefits" % CharacterState.display_name_for(p.benefits[0])
	if p.dormant_reason != "":
		line += " [not active yet]"
	return line


static func _initials(names: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for n: String in names:
		out.append(n.left(3))
	return out


## The party's next turns on a fresh timeline, with [param who] at
## [param speed].
static func _forecast(members: Array[CharacterState], who: CharacterState, speed: int) -> PackedStringArray:
	var timeline := TurnTimeline.new(func(actor: Object) -> float:
		var state: CharacterState = actor as CharacterState
		return float(maxi(speed if state == who else state.get_stats().speed, 1)))
	for m: CharacterState in members:
		timeline.add(m)
	var names := PackedStringArray()
	for actor: Object in timeline.forecast(TurnTimeline.FORECAST_LENGTH):
		names.append((actor as CharacterState).data.display_name)
	return names
