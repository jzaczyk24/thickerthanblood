class_name SergioKit
extends CombatKit
## Sergio during a fight: the current style, Adaptability's one free change
## per turn, and Made in Queens marks.
##
## A mark comes from exploiting a weakness, intercepting an attack, or
## landing a skill in a different style from his previous action. At most
## one per action.

var style: int = 0
var marks: int = 0
## Already changed style this turn (Adaptability: commit once).
var changed_this_turn: bool = false
## Style of his previous action, or -1 before he has acted.
var last_style: int = -1
## His Father's Hands: the next successful interception earns a second mark
## (reset by each normal Sergio turn).
var double_mark_ready: bool = true
## His Father's Hands: Made in Queens ended the fight; he offers a hand.
var offered_hand: bool = false


func kit() -> SergioKitData:
	return data as SergioKitData


func current_style() -> StyleData:
	return kit().styles[style]


func rank() -> int:
	var ranks: Array[int] = kit().style_ranks
	return ranks[style] if style < ranks.size() else 1


func on_battle_start() -> void:
	style = clampi(kit().starting_style, 0, kit().styles.size() - 1)
	marks = clampi(kit().start_marks, 0, kit().marks_needed)


func on_turn_start() -> void:
	changed_this_turn = false


func stat_percent(field: StringName) -> int:
	var s: StyleData = current_style()
	match field:
		&"attack":
			return s.scaled(s.strength_percent, rank())
		&"defense":
			return s.scaled(s.vitality_percent, rank())
		&"speed":
			return s.scaled(s.speed_percent, rank())
		&"technique":
			return s.scaled(s.technique_percent, rank())
	return 0


func points(kind: StringName) -> int:
	var s: StyleData = current_style()
	match kind:
		&"evasion":
			return s.scaled(s.evasion_points, rank())
		&"counter":
			return s.scaled(s.counter_points, rank())
	return 0


func damage_percent(_ability: AbilityData, single: bool) -> int:
	var s: StyleData = current_style()
	return s.scaled(s.damage_percent, rank()) + (0 if single else s.area_damage_percent)


func stagger_bonus() -> int:
	return current_style().scaled(current_style().stagger_points, rank())


func status_bonus() -> int:
	return current_style().scaled(current_style().status_points, rank())


func item_bonus_percent() -> int:
	return current_style().scaled(current_style().item_percent, rank())


func recovery_extra() -> float:
	return float(current_style().recovery_extra)


func threat() -> int:
	return current_style().scaled(current_style().threat, rank()) if current_style().threat > 1 else current_style().threat


func guards_interceptions() -> bool:
	return current_style().guards_interceptions


func on_action(action: BattleAction) -> void:
	if action.kind == BattleAction.Kind.ULTIMATE or action.kind == BattleAction.Kind.FREE:
		return
	var earned: bool = false
	var intercepted: bool = false
	for hit: BattleAction.Hit in action.hits:
		if hit.source(action) == owner and hit.weakness and not hit.missed:
			earned = true
		if hit.target == owner and hit.intercepted_for != null and not hit.missed:
			earned = true
			intercepted = true
	if action.actor == owner and action.kind == BattleAction.Kind.SPECIAL and last_style >= 0 \
			and style != last_style and action.hits.any(func(h: BattleAction.Hit) -> bool: return h.landed()):
		earned = true
	if action.actor == owner and action.is_normal():
		last_style = style
		double_mark_ready = true
	# His Father's Hands: the sole exception to one mark per action. One
	# incoming action never awards more than two; the cap stays four.
	var gain: int = 1
	var double: PassiveData = owner.passive(&"interception_double_mark")
	if intercepted and double != null and double_mark_ready:
		gain = 2
		double_mark_ready = false
	var cap: int = kit().marks_needed if double == null or double.limit <= 0 else mini(double.limit, kit().marks_needed)
	if earned and marks < cap:
		marks = mini(marks + gain, cap)
		action.notes.append("Made in Queens %d/%d." % [marks, kit().marks_needed])


## Switches to style [param index] for a moment to see the turn order it
## would give, then switches back. Reads no random numbers.
func preview_style(index: int) -> Array[Combatant]:
	var was: int = style
	style = index
	var order: Array[Combatant] = battle.preview_turn_order(TurnTimeline.STANDARD + recovery_extra())
	style = was
	return order


func get_signature() -> Array[KitOption]:
	var options: Array[KitOption] = []
	for i: int in kit().styles.size():
		var s: StyleData = kit().styles[i]
		var ranks: Array[int] = kit().style_ranks
		var r: int = ranks[i] if i < ranks.size() else 1
		var option := KitOption.make("%s%s  rank %d" % [s.display_name, " (now)" if i == style else "", r],
				"%s: %s Free, once a turn." % [s.display_name, s.description])
		option.free = true
		if i == style:
			option.enabled = false
			option.why = "Already in %s." % s.display_name
		elif changed_this_turn:
			option.enabled = false
			option.why = "Adaptability: one style change a turn."
		var index: int = i
		option.preview = func() -> Array[Combatant]: return preview_style(index)
		options.append(option)
	return options


func use_signature(index: int, _target: Combatant) -> BattleAction:
	if changed_this_turn or index == style or index < 0 or index >= kit().styles.size():
		return null
	style = index
	changed_this_turn = true
	var action := BattleAction.new(BattleAction.Kind.FREE, owner, owner)
	action.notes.append("%s switches to %s." % [owner.get_display_name(), current_style().display_name])
	return action


func meter_text() -> String:
	return "%s %d/%d" % [current_style().display_name.left(5), marks, kit().marks_needed]


func describe() -> String:
	return "Style %s (rank %d). Made in Queens %d/%d. Neighborhoods %d/%d." % [current_style().display_name,
			rank(), marks, kit().marks_needed, kit().neighborhoods_completed, kit().neighborhoods.size()]


func empty_meter() -> void:
	marks = 0


func ultimate_ready() -> bool:
	return marks >= kit().marks_needed


func why_no_ultimate() -> String:
	if ultimate_ready():
		return ""
	return "%s needs %d more mark%s (weakness, interception, or a skill in a new style)." % [
			kit().ultimate_name, kit().marks_needed - marks, "" if kit().marks_needed - marks == 1 else "s"]


func ultimate_target() -> int:
	return AbilityData.Target.ENEMY


## A base strike that finds the weakest resistance, one hit per completed
## neighborhood tree (each with its backdrop), then the watch. Worked out
## once against the target's defense, then divided across the hits.
func run_ultimate(target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ULTIMATE, owner, target)
	action.title = kit().ultimate_name
	action.cut_ins.append(cut_in("", kit().ultimate_portrait, kit().ultimate_banner))
	marks = 0
	var done: int = clampi(kit().neighborhoods_completed, 0, kit().neighborhoods.size())
	for i: int in done:
		action.backdrops.append(kit().neighborhoods[i])
	var move := AbilityData.new()
	move.display_name = kit().ultimate_name
	move.power_percent = kit().base_strike_power + kit().neighborhood_power * done + kit().watch_power
	move.hits = 2 + done
	move.never_misses = true
	move.tags.assign(Battle.BASIC_TAGS)
	var weak: bool = not target.state.data.weaknesses.is_empty()
	battle.strike(action, owner, target, move,
			{"single": true, "weakness": weak, "bypass": 0 if weak else kit().base_strike_bypass})
	# His Father's Hands: the watch adjustment stays, then the little
	# combination his father taught him.
	var lesson: PassiveData = owner.passive(&"ultimate_note")
	if lesson != null:
		action.notes.append(lesson.description)
		offered_hand = battle.get_living_enemies().is_empty()
	action.effects.append(&"flash")
	return battle.finish(action, TurnTimeline.STANDARD)


## His Father's Hands: if Made in Queens ended the fight, Sergio offers a
## hand to the nearest kneeling friend (a fallen ally first, else the most
## hurt). No free revive.
func victory_note() -> String:
	if not offered_hand:
		return ""
	var friend: Combatant = null
	for member: Combatant in battle.party:
		if member == owner or member.departed:
			continue
		if friend == null or (member.is_out() and not friend.is_out()) \
				or (member.is_out() == friend.is_out() and _fraction(member) < _fraction(friend)):
			friend = member
	return "PLACEHOLDER: %s offers %s a hand." % [owner.get_display_name(),
			friend.get_display_name() if friend != null else "the crew"]


func _fraction(c: Combatant) -> float:
	return float(c.state.health) / float(maxi(c.state.get_max_health(), 1))
