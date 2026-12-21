class_name VolkovPerception
extends RefCounted
## The observation gateway (ADR 0023, docs/VOLKOV_MIND.md): the only part of
## Volkov's intelligence that touches the combat engine. It turns resolved
## actions into [VolkovObservation]s and the present into a [VolkovScene],
## keeping fighters behind handles (their place in the line-up). Nothing
## else of his mind gets a Battle, a Combatant, a CharacterState, a bag or a
## singleton.
##
## Never read: action notes (they carry meters, Influence, Heat), ability or
## status ids of party moves, damage numbers, exact health, SP or Heat,
## cooldowns, passives, equipment modifiers, the holster's concealed
## handgun, the RNG, the turn forecast, free kit choices (they never
## resolve), menu state.

## Apparent injury bands: health percent at or above each threshold.
const INJURY_BANDS: Array[int] = [100, 75, 50, 25]
## Apparent exhaustion: SP percent at or above (fresh, winded), else spent.
const EXHAUSTION_BANDS: Array[int] = [50, 20]
## Visible worn pieces (accessories you can see, and the weapon in use).
const VISIBLE_SLOTS: Array[int] = [EquipmentData.Slot.WEAPON, EquipmentData.Slot.ACCESSORY_1,
		EquipmentData.Slot.ACCESSORY_2]
## A worn piece with this tag is visibly operated when its wearer calls for help.
const DEVICE_TAG: StringName = &"handheld_device"
## A status nobody across the plaza can see (Juke's readiness).
const UNSEEN_TAG: StringName = &"unseen"
## Filtered items kept for the developer view.
const FILTERED_KEEP: int = 120

var _battle: Battle
var _owner: Combatant
## Handle -> fighter (the executor's side only).
var _fighters: Dictionary[int, Combatant] = {}
## Move -> the number he gave it the first time he saw it (form).
var _forms: Dictionary[AbilityData, int] = {}
var _seq: int = 0
var _turns: int = 0
## What each opponent looked like after the last action: handle ->
## {"injury", "standing", "conditions": PackedStringArray, "gear": PackedStringArray}.
var _last: Dictionary[int, Dictionary] = {}
## Withheld information, for the developer view only (never to the mind).
var filtered: PackedStringArray = []


func _init(battle: Battle, owner: Combatant) -> void:
	_battle = battle
	_owner = owner
	for member: Combatant in battle.party:
		_fighters[member.slot] = member
	for h: int in _fighters:
		_last[h] = _look(_fighters[h])


## The executor's way back from a handle to a fighter.
func fighter(handle: int) -> Combatant:
	return _fighters.get(handle) as Combatant


func handle_of(c: Combatant) -> int:
	if c == null:
		return VolkovObservation.UNSEEN
	if c == _owner:
		return VolkovObservation.SELF
	return c.slot if c.is_party() and _fighters.get(c.slot) == c else VolkovObservation.UNSEEN


static func injury_band(health: int, max_health: int) -> int:
	if health <= 0:
		return 5
	var percent: int = health * 100 / maxi(max_health, 1)
	for i: int in INJURY_BANDS.size():
		if percent >= INJURY_BANDS[i]:
			return i
	return 4


static func exhaustion_band(stamina: int, max_stamina: int) -> int:
	var percent: int = stamina * 100 / maxi(max_stamina, 1)
	for i: int in EXHAUSTION_BANDS.size():
		if percent >= EXHAUSTION_BANDS[i]:
			return i
	return 2


## How big a blow looked against how much the person could take.
static func size_band(amount: int, max_health: int) -> int:
	if amount <= 0:
		return 0
	var percent: int = amount * 100 / maxi(max_health, 1)
	return 1 if percent < 8 else (2 if percent < 20 else 3)


# ---- the present ------------------------------------------------------------

## What he sees right now. [param moves]: this movement's moves (his own).
func scene() -> VolkovScene:
	var view := VolkovScene.new()
	view.turn = _turns
	for h: int in _fighters:
		view.opponents.append(_sighting(h, _fighters[h]))
	var me := VolkovScene.Myself.new()
	me.health_percent = _owner.state.health * 100 / maxi(_owner.state.get_max_health(), 1)
	me.stamina = _owner.state.stamina
	for effect: StatusEffect in _owner.statuses:
		me.statuses.append(String(effect.data.id))
		me.harmed = me.harmed or effect.data.harmful
	me.committed = not _owner.commitment.is_empty()
	me.gun_holstered = _owner.has_holstered_handgun()
	me.forced_target = handle_of(_battle.constrained_target(_owner))
	for skill: AbilityData in _owner.get_skills():
		me.moves.append({"id": skill.id, "single": skill.is_single_target(),
				"area": skill.target == AbilityData.Target.ALL_ENEMIES, "offensive": skill.is_offensive(),
				"self": skill.target == AbilityData.Target.SELF, "cost": _owner.cost_of(skill),
				"ready": _owner.can_afford(skill) and _owner.cooldown_left(skill) == 0})
	view.me = me
	return view


func _sighting(h: int, c: Combatant) -> VolkovScene.Sighting:
	var s := VolkovScene.Sighting.new()
	s.handle = h
	s.name = c.get_display_name()
	s.standing = not c.is_out()
	s.injury = injury_band(c.state.health, c.state.get_max_health())
	s.exhaustion = exhaustion_band(c.state.stamina, c.state.get_max_stamina())
	s.guarding = c.guarding
	s.covering = c.covering.slot if c.covering != null and c.covering.is_party() else -1
	s.exposed = c.exposed
	s.staggered = c.staggered
	s.in_hand = c.in_hand
	s.gear = _visible_gear(c)
	s.set_up = c.tab_target != null
	for effect: StatusEffect in c.statuses:
		if (effect.data.permanent and not effect.data.harmful) or effect.data.tags.has(UNSEEN_TAG):
			continue
		if effect.data.harmful:
			var id_: StringName = effect.data.id
			s.conditions.append({"label": effect.data.display_name, "harmful": true,
					"mine": id_ if String(id_).begins_with("volkov_") else &""})
		else:
			s.boosts += 1
	return s


func _visible_gear(c: Combatant) -> PackedStringArray:
	var names := PackedStringArray()
	for slot: int in VISIBLE_SLOTS:
		var item: EquipmentData = c.state.get_equipped(slot as EquipmentData.Slot)
		if item != null:
			names.append(item.display_name)
	return names


func _look(c: Combatant) -> Dictionary:
	var conditions := PackedStringArray()
	for effect: StatusEffect in c.statuses:
		if effect.data.harmful and not effect.data.tags.has(UNSEEN_TAG):
			conditions.append(effect.data.display_name)
	return {"injury": injury_band(c.state.health, c.state.get_max_health()), "standing": not c.is_out(),
			"conditions": conditions, "gear": _visible_gear(c)}


# ---- what happened ------------------------------------------------------------

## Everything he could have seen in [param action], in order.
func observe(action: BattleAction) -> Array[VolkovObservation]:
	var out: Array[VolkovObservation] = []
	if action.kind == BattleAction.Kind.FREE:
		_filter("a free choice made off the clock")
		return out
	if action.kind == BattleAction.Kind.CHARGE:
		# He sees it when it lands (ADR 0025); the preparation alone isn't a move.
		_filter("a charge being prepared")
		return out
	_turns += 1
	if not action.notes.is_empty():
		_filter("%d message line(s) not read (meters, Influence, Heat, numbers)" % action.notes.size())
	var actor: Combatant = action.actor
	var turn_seq: int = 0
	if actor != null and actor.is_party():
		turn_seq = _their_turn(action, out)
	for hit: BattleAction.Hit in action.hits:
		_hit(action, hit, turn_seq, out)
	_interventions(action, out)
	_diff(action, out)
	return out


## Strike, technique, call... and who it was aimed at.
func _their_turn(action: BattleAction, out: Array[VolkovObservation]) -> int:
	var actor: Combatant = action.actor
	var h: int = handle_of(actor)
	var about: StringName = _about(action)
	var turn: VolkovObservation = _make(VolkovObservation.ACTED, h, handle_of(action.target), out)
	turn.about = about
	if action.ability != null:
		if not _forms.has(action.ability):
			_forms[action.ability] = _forms.size() + 1
		turn.form = _forms[action.ability]
		_filter("move identity withheld (form %d)" % turn.form)
	if about == VolkovObservation.STRIKE:
		var weapon: EquipmentData = actor.state.get_equipped(EquipmentData.Slot.WEAPON)
		turn.gear = weapon.display_name if weapon != null else ""
	if action.kind == BattleAction.Kind.CALL:
		var device: String = _device(actor)
		if device != "":
			var used: VolkovObservation = _make(VolkovObservation.GEAR_USED, h, VolkovObservation.UNSEEN, out)
			used.gear = device
			used.related = turn.seq
		_make(VolkovObservation.REINFORCE_REQUESTED, h, VolkovObservation.UNSEEN, out).related = turn.seq
		_make(VolkovObservation.REINFORCE_ARRIVED, h, VolkovObservation.UNSEEN, out).related = turn.seq
	var partner: Combatant = action.get_meta(&"duo_partner") as Combatant if action.has_meta(&"duo_partner") else null
	if partner != null:
		_make(VolkovObservation.COORDINATED, h, handle_of(partner), out).related = turn.seq
	elif action.target != null and action.target != actor and action.target.is_party() \
			and action.target.tab_target != null:
		_make(VolkovObservation.COORDINATED, h, handle_of(action.target), out).related = turn.seq
	return turn.seq


func _about(action: BattleAction) -> StringName:
	match action.kind:
		BattleAction.Kind.ATTACK:
			return VolkovObservation.STRIKE
		BattleAction.Kind.GUARD:
			return VolkovObservation.COVER if action.target != null and action.target != action.actor \
					else VolkovObservation.GUARD
		BattleAction.Kind.ITEM:
			return VolkovObservation.ITEM
		BattleAction.Kind.CALL:
			return VolkovObservation.CALL
		BattleAction.Kind.FIREARM:
			return VolkovObservation.GUN
		BattleAction.Kind.ULTIMATE:
			return VolkovObservation.ALL_OUT
	var skill: AbilityData = action.ability
	if skill == null:
		return &""
	if skill.tags.has(&"call"):
		return VolkovObservation.CALL
	if skill.is_offensive():
		if skill.target == AbilityData.Target.ALL_ENEMIES:
			return VolkovObservation.AREA
		var hurts: bool = action.hits.any(func(h: BattleAction.Hit) -> bool: return h.damage > 0 or h.missed)
		return VolkovObservation.TECHNIQUE if hurts else VolkovObservation.HINDER
	var mends: bool = action.hits.any(func(h: BattleAction.Hit) -> bool: return h.healed > 0 or h.revived)
	return VolkovObservation.TREATMENT if mends else VolkovObservation.SUPPORT


func _device(c: Combatant) -> String:
	for slot: int in VISIBLE_SLOTS:
		var item: EquipmentData = c.state.get_equipped(slot as EquipmentData.Slot)
		if item != null and item.tags.has(DEVICE_TAG):
			return item.display_name
	return ""


func _hit(action: BattleAction, hit: BattleAction.Hit, turn_seq: int, out: Array[VolkovObservation]) -> void:
	var on: Combatant = hit.target
	var by: Combatant = hit.source(action)
	if on == _owner and by != null and by.is_party():
		if hit.interrupted:
			# Visible: his held move was pushed back (ADR 0025).
			_make(VolkovObservation.CUT_IN, handle_of(by), VolkovObservation.SELF, out)
		var seen: VolkovObservation
		if hit.missed:
			seen = _make(VolkovObservation.MISSED, handle_of(by), VolkovObservation.SELF, out)
		elif hit.damage > 0:
			seen = _make(VolkovObservation.CONNECTED, handle_of(by), VolkovObservation.SELF, out)
			seen.magnitude = size_band(hit.damage, _owner.state.get_max_health())
			seen.telling = hit.critical
		else:
			return
		seen.related = turn_seq
		seen.about = _blow_kind(action)
		_filter("exact damage withheld")
		return
	if by == _owner and on.is_party():
		var h: int = handle_of(on)
		var seen: VolkovObservation
		if hit.auto_dodged:
			seen = _make(VolkovObservation.EVADED, h, VolkovObservation.SELF, out)
			_filter("why it was avoided withheld")
		elif hit.missed:
			seen = _make(VolkovObservation.MISSED, VolkovObservation.SELF, h, out)
		elif hit.guarded:
			seen = _make(VolkovObservation.BLOCKED, h, VolkovObservation.SELF, out)
			seen.magnitude = size_band(hit.damage, on.state.get_max_health())
		elif hit.damage > 0:
			seen = _make(VolkovObservation.CONNECTED, VolkovObservation.SELF, h, out)
			seen.magnitude = size_band(hit.damage, on.state.get_max_health())
			seen.telling = hit.critical
		elif hit.resisted:
			seen = _make(VolkovObservation.RESISTED, h, VolkovObservation.SELF, out)
		else:
			seen = null
		if seen != null:
			seen.about = _blow_kind(action)
		if hit.intercepted_for != null and hit.intercepted_for.is_party():
			var cover: VolkovObservation = _make(VolkovObservation.COVERED, h, handle_of(hit.intercepted_for), out)
			cover.about = _blow_kind(action)
		if hit.saved_by != null and hit.saved_by.is_party():
			_make(VolkovObservation.INTERVENED, handle_of(hit.saved_by), h, out)
		return
	if on.is_party() and by != null and by.is_party():
		if hit.revived:
			_make(VolkovObservation.BACK_UP, handle_of(by), handle_of(on), out).related = turn_seq
		elif hit.healed > 0:
			var mend: VolkovObservation = _make(VolkovObservation.RECOVERED, handle_of(by), handle_of(on), out)
			mend.magnitude = size_band(hit.healed, on.state.get_max_health())
			mend.related = turn_seq


func _blow_kind(action: BattleAction) -> StringName:
	if action.ability == null:
		return VolkovObservation.STRIKE
	return VolkovObservation.AREA if action.ability.target == AbilityData.Target.ALL_ENEMIES \
			else VolkovObservation.TECHNIQUE


## Someone (not the one whose turn it was) visibly stepping in: a party
## member's own portrait cutting in. Only the speaker is read.
func _interventions(action: BattleAction, out: Array[VolkovObservation]) -> void:
	for c: Dictionary in action.cut_ins:
		var speaker: String = String(c.get("speaker", ""))
		if speaker == "":
			continue
		for h: int in _fighters:
			var f: Combatant = _fighters[h]
			if f != action.actor and f.get_display_name() == speaker \
					and not out.any(func(o: VolkovObservation) -> bool:
						return o.kind == VolkovObservation.INTERVENED and o.who == h):
				_make(VolkovObservation.INTERVENED, h, VolkovObservation.UNSEEN, out)


## What changed in how each of them looks.
func _diff(action: BattleAction, out: Array[VolkovObservation]) -> void:
	var stepped_in: int = VolkovObservation.UNSEEN
	for o: VolkovObservation in out:
		if o.kind == VolkovObservation.INTERVENED:
			stepped_in = o.who
	for h: int in _fighters:
		var c: Combatant = _fighters[h]
		var before: Dictionary = _last[h]
		var now: Dictionary = _look(c)
		var was: int = int(before["injury"])
		var is_now: int = int(now["injury"])
		if was != is_now:
			var hurt: VolkovObservation = _make(VolkovObservation.INJURY, VolkovObservation.UNSEEN, h, out)
			hurt.injury_before = was
			hurt.injury = is_now
			var explained: bool = out.any(func(o: VolkovObservation) -> bool:
					return o.on == h and o.kind in [VolkovObservation.RECOVERED, VolkovObservation.BACK_UP])
			if is_now < was and is_now < 5 and not explained:
				var mend: VolkovObservation = _make(VolkovObservation.RECOVERED, stepped_in, h, out)
				mend.magnitude = mini(was - is_now, 3)
		if bool(before["standing"]) and not bool(now["standing"]):
			_make(VolkovObservation.DOWN, VolkovObservation.UNSEEN, h, out)
		elif not bool(before["standing"]) and bool(now["standing"]) \
				and not out.any(func(o: VolkovObservation) -> bool: return o.kind == VolkovObservation.BACK_UP and o.on == h):
			_make(VolkovObservation.BACK_UP, stepped_in, h, out)
		var mine: bool = action.actor == _owner
		for label: String in now["conditions"]:
			if not (before["conditions"] as PackedStringArray).has(label):
				var hurt_by: int = VolkovObservation.SELF if mine else handle_of(action.actor)
				_make(VolkovObservation.IMPAIRED, hurt_by, h, out).label = label
		for label: String in before["conditions"]:
			if not (now["conditions"] as PackedStringArray).has(label):
				_make(VolkovObservation.IMPAIRMENT_REMOVED, stepped_in, h, out).label = label
		for piece: String in before["gear"]:
			if not (now["gear"] as PackedStringArray).has(piece):
				_make(VolkovObservation.GEAR_DESTROYED, VolkovObservation.SELF if mine else VolkovObservation.UNSEEN,
						h, out).gear = piece
		_last[h] = now


## The executor reports a piece he went for that someone's care kept in play.
func gear_denied(handle: int, piece: String, by: int) -> VolkovObservation:
	var seen := VolkovObservation.new()
	_seq += 1
	seen.seq = _seq
	seen.turn = _turns
	seen.kind = VolkovObservation.GEAR_DENIED
	seen.who = by
	seen.on = handle
	seen.gear = piece
	return seen


func _make(kind: StringName, who: int, on: int, out: Array[VolkovObservation]) -> VolkovObservation:
	var seen := VolkovObservation.new()
	_seq += 1
	seen.seq = _seq
	seen.turn = _turns
	seen.kind = kind
	seen.who = who
	seen.on = on
	out.append(seen)
	return seen


func _filter(what: String) -> void:
	filtered.append("t%d: %s" % [_turns, what])
	if filtered.size() > FILTERED_KEEP:
		filtered = filtered.slice(filtered.size() - FILTERED_KEEP)
