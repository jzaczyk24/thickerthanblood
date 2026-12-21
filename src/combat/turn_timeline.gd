class_name TurnTimeline
extends RefCounted
## The ATB clock and every fighter's gauge (ADR 0025; was the turn queue of
## ADR 0010, same arithmetic). Who acts next, by speed.
##
## ATB (ADR 0025): the clock runs in [method advance], never on its own. A
## fighter whose work reaches zero is ready: [Battle] either lets it act at
## once (enemies) or [method hold]s it (a party member waiting for the
## player), and a held fighter no longer stops the clock. A fighter can also
## spend its work [method start_charge]-ing an action that goes off when the
## work runs out, and refill after acting with extra "exposed" work, during
## which it is recovering. [method next] is [method advance] to the next
## event, which is how tests and the Wait mode with instant decisions step.
##
## Every actor has work remaining. Time runs until somebody's work reaches
## zero, taking elapsed time x effective SPD off everyone; that actor takes a
## turn. When it's done it refills with the recovery work of what it did
## (70 quick, 100 standard, 140 heavy). A faster actor can act two or more
## times before a slow one: that is how consecutive enemy actions happen.
##
## Speed is read from the actor every time it's needed, so a speed change
## applies to the remaining work at once and never erases progress made.
##
## No UI, no combat rules: [Battle] owns one and says who is in it. Rules
## that need more (bonus actions, stuns, phase changes) are built from
## [method add], [method remove], [method shift] and [method finish_turn].

## Work everyone starts with, and a revived actor rejoins with.
const START_WORK: float = 100.0
## Recovery work by action weight.
const QUICK: float = 70.0
const STANDARD: float = 100.0
const HEAVY: float = 140.0
## How far [method shift] can push work either way.
const MIN_WORK: float = 0.0
const MAX_WORK: float = 160.0
## Upcoming actions the turn order shows.
const FORECAST_LENGTH: int = 8
## Times this close count as a tie.
const EPSILON: float = 0.000001

## Clock time of one beat: a SPD 10 fighter's standard refill. Durations
## that run on time (ADR 0025) count beats.
const BEAT: float = 10.0

## Effective SPD of an actor: [code]func(actor: Object) -> float[/code].
## Below 1 counts as 1, so nobody stops forever.
var speed_of: Callable

## Actor -> Entry, in encounter order (ties go to whoever was added first).
var _entries: Dictionary[Object, Entry] = {}
var _clock: float = 0.0
var _current: Object = null
var _next_order: int = 0
## Clock time the last [method advance] used.
var last_elapsed: float = 0.0


class Entry:
	var work: float = START_WORK
	## Clock time the actor last finished a turn (or joined).
	var since: float = 0.0
	## Encounter order, for the final tie-break.
	var order: int = 0
	## Size of the gauge being filled: the gauge shows 1 - work / fill.
	## Work above it is recovery (the actor is exposed).
	var fill: float = START_WORK
	## Ready and waiting for a command: the clock passes it by.
	var held: bool = false
	## The work counts down a charged action, not a refill.
	var charging: bool = false
	## Breaks exact ties before the longest wait does (a charged action's
	## priority; 0 otherwise).
	var priority: int = 0

	func copy() -> Entry:
		# Held and charging stay behind: a forecast treats a held actor as
		# acting now and a charge as its next turn.
		var entry := Entry.new()
		entry.work = work
		entry.since = since
		entry.order = order
		entry.fill = fill
		entry.priority = priority
		return entry


func _init(speed: Callable) -> void:
	speed_of = speed


## Puts [param actor] in the timeline with [param work] to go. Adding one
## that's already there only changes its work.
func add(actor: Object, work: float = START_WORK) -> void:
	if _entries.has(actor):
		_entries[actor].work = clampf(work, MIN_WORK, MAX_WORK)
		_entries[actor].fill = maxf(_entries[actor].work, 1.0)
		_entries[actor].held = false
		_entries[actor].charging = false
		return
	var entry := Entry.new()
	entry.work = clampf(work, MIN_WORK, MAX_WORK)
	entry.fill = maxf(entry.work, 1.0)
	entry.since = _clock
	entry.order = _next_order
	_next_order += 1
	_entries[actor] = entry


## Takes [param actor] out (knocked out, fled, phase over). Its pending turn,
## if it was acting, is cancelled.
func remove(actor: Object) -> void:
	_entries.erase(actor)
	if _current == actor:
		_current = null


func has(actor: Object) -> bool:
	return _entries.has(actor)


func get_actors() -> Array[Object]:
	var actors: Array[Object] = []
	actors.assign(_entries.keys())
	return actors


func get_work(actor: Object) -> float:
	return _entries[actor].work if _entries.has(actor) else -1.0


## Time passed since the fight began, in work units per SPD point.
func get_clock() -> float:
	return _clock


## The actor whose turn it is, or null between turns.
func get_current() -> Object:
	return _current


## Runs time forward to the next actor and starts its turn. Call
## [method finish_turn] when it has acted. Null if nobody is in the timeline.
func next() -> Object:
	assert(_current == null, "finish the current turn first")
	var picked: Object = advance(INF)
	_current = picked
	return picked


## Runs the clock for up to [param limit], stopping early when an actor
## that isn't held reaches zero work (it's ready, or its charge is done).
## Returns that actor, its work at zero, or null if time ran out first.
## [member last_elapsed] says how much clock time passed. Exact: the clock
## stops at the event, so cutting the same time into more pieces finds the
## same events in the same order.
func advance(limit: float) -> Object:
	last_elapsed = 0.0
	var picked: Object = _pick(_entries, _clock)
	if picked == null:
		if limit < INF:
			_clock += limit
			last_elapsed = limit
		return null
	var elapsed: float = _time_to_ready(_entries[picked], picked)
	if elapsed > limit + EPSILON:
		_advance(_entries, limit)
		_clock += limit
		last_elapsed = limit
		return null
	_advance(_entries, elapsed)
	_clock += elapsed
	last_elapsed = elapsed
	_entries[picked].work = 0.0
	return picked


## Makes [param actor] the one acting now.
func begin(actor: Object) -> void:
	_current = actor


## Keeps ready [param actor] waiting for a command: full gauge, and the
## clock no longer stops for it.
func hold(actor: Object) -> void:
	if _entries.has(actor):
		_entries[actor].held = true
		_entries[actor].charging = false
		_entries[actor].work = 0.0


func is_held(actor: Object) -> bool:
	return _entries.has(actor) and _entries[actor].held


## [param actor] spends [param work] preparing an action that goes off when
## the work runs out (Alex's bigger calls). Shifts delay it like a turn.
func start_charge(actor: Object, work: float, priority: int = 0) -> void:
	if not _entries.has(actor):
		return
	if _current == actor:
		_current = null
	var entry: Entry = _entries[actor]
	entry.held = false
	entry.charging = true
	entry.priority = priority
	entry.work = clampf(work, 1.0, MAX_WORK)
	entry.fill = entry.work
	entry.since = _clock


func is_charging(actor: Object) -> bool:
	return _entries.has(actor) and _entries[actor].charging


## True while [param actor] is still recovering from what it did (work above
## its gauge): exposed, its gauge not filling yet.
func is_recovering(actor: Object) -> bool:
	return _entries.has(actor) and not _entries[actor].held \
			and _entries[actor].work > _entries[actor].fill + EPSILON


## How full [param actor]'s gauge is, 0 to 1 (a charge fills it too).
## 1 when held or acting, 0 while recovering or not in the fight.
func get_gauge(actor: Object) -> float:
	if not _entries.has(actor):
		return 0.0
	var entry: Entry = _entries[actor]
	if entry.held or actor == _current:
		return 1.0
	return clampf(1.0 - entry.work / maxf(entry.fill, 1.0), 0.0, 1.0)


## Ends [param actor]'s turn: it refills with [param recovery] work, after
## [param exposed] more work of recovery.
func finish_turn(actor: Object, recovery: float = STANDARD, exposed: float = 0.0) -> void:
	if _current == actor:
		_current = null
	if _entries.has(actor):
		var entry: Entry = _entries[actor]
		entry.held = false
		entry.charging = false
		entry.priority = 0
		entry.fill = maxf(clampf(recovery, MIN_WORK, MAX_WORK), 1.0)
		entry.work = clampf(recovery, MIN_WORK, MAX_WORK) + maxf(exposed, 0.0)
		entry.since = _clock


## Advance (negative) or delay (positive) [param actor] by [param amount]
## work, clamped to 0-160. Does nothing to the actor mid-turn or to one
## that is ready and waiting.
func shift(actor: Object, amount: float) -> void:
	if not _entries.has(actor) or actor == _current or _entries[actor].held:
		return
	var entry: Entry = _entries[actor]
	entry.work = clampf(entry.work + amount, MIN_WORK, maxf(MAX_WORK, entry.work))


## The next [param count] actions, soonest first, repeats included. The
## actor taking its turn now comes first. [param recovery] is what the
## current actor's action will cost (preview a quick move as 70); everyone's
## later turns are assumed standard. [param costs] overrides that per actor:
## Object -> float. [param changes] previews what a highlighted move would
## do: Object -> {"shift": float, "speed_percent": int, "join": bool,
## "leave": bool} (join = revived with [constant START_WORK]).
## [param speed_at], if given, is [code]func(actor, turns_done) -> float[/code]:
## the actor's SPD after it has taken that many more turns, so statuses that
## run out partway through are forecast correctly. The current actor's turn
## counts as done.
func forecast(count: int = FORECAST_LENGTH, recovery: float = STANDARD,
		costs: Dictionary = {}, changes: Dictionary = {}, speed_at: Callable = Callable()) -> Array[Object]:
	var upcoming: Array[Object] = []
	var entries: Dictionary[Object, Entry] = {}
	for actor: Object in _entries:
		entries[actor] = _entries[actor].copy()
	var speeds: Dictionary[Object, float] = {}
	var clock: float = _clock
	for actor: Object in changes:
		var change: Dictionary = changes[actor]
		if change.get("leave", false):
			entries.erase(actor)
			continue
		if change.get("join", false) and not entries.has(actor):
			var joined := Entry.new()
			joined.since = clock
			joined.order = _next_order
			entries[actor] = joined
		if entries.has(actor) and actor != _current:
			entries[actor].work = clampf(entries[actor].work + float(change.get("shift", 0.0)), MIN_WORK, MAX_WORK)
		var percent: int = change.get("speed_percent", 0)
		if percent != 0:
			speeds[actor] = _speed(actor) * (100.0 + percent) / 100.0
	var done: Dictionary[Object, int] = {}
	var base_speeds: Dictionary[Object, float] = speeds.duplicate()
	var refresh := func() -> void:
		if not speed_at.is_valid():
			return
		for actor: Object in entries:
			var spd: float = float(speed_at.call(actor, done.get(actor, 0)))
			if base_speeds.has(actor):
				# A previewed change scales whatever the schedule says.
				spd *= base_speeds[actor] / _speed(actor)
			speeds[actor] = spd
	if _current != null and entries.has(_current):
		upcoming.append(_current)
		entries[_current].work = recovery
		entries[_current].since = clock
		done[_current] = 1
	refresh.call()
	while upcoming.size() < count:
		var picked: Object = _pick(entries, clock, speeds)
		if picked == null:
			break
		var elapsed: float = entries[picked].work / _speed(picked, speeds)
		_advance(entries, elapsed, speeds)
		clock += elapsed
		upcoming.append(picked)
		entries[picked].work = costs.get(picked, STANDARD)
		entries[picked].since = clock
		done[picked] = done.get(picked, 0) + 1
		refresh.call()
	return upcoming


func _speed(actor: Object, overrides: Dictionary[Object, float] = {}) -> float:
	if overrides.has(actor):
		return maxf(overrides[actor], 1.0)
	return maxf(float(speed_of.call(actor)), 1.0)


func _time_to_ready(entry: Entry, actor: Object, overrides: Dictionary[Object, float] = {}) -> float:
	return entry.work / _speed(actor, overrides)


## Soonest to reach zero; ties go to the higher priority, then the longest
## wait, then encounter order.
func _pick(entries: Dictionary[Object, Entry], clock: float,
		overrides: Dictionary[Object, float] = {}) -> Object:
	var best: Object = null
	var best_time: float = INF
	for actor: Object in entries:
		var entry: Entry = entries[actor]
		if entry.held:
			continue
		var time: float = _time_to_ready(entry, actor, overrides)
		if best == null or time < best_time - EPSILON:
			best = actor
			best_time = time
		elif absf(time - best_time) <= EPSILON:
			var other: Entry = entries[best]
			var waited: float = clock - entry.since
			var other_waited: float = clock - other.since
			if entry.priority != other.priority:
				if entry.priority > other.priority:
					best = actor
			elif waited > other_waited + EPSILON \
					or (absf(waited - other_waited) <= EPSILON and entry.order < other.order):
				best = actor
	return best


func _advance(entries: Dictionary[Object, Entry], elapsed: float,
		overrides: Dictionary[Object, float] = {}) -> void:
	if elapsed <= 0.0:
		return
	for actor: Object in entries:
		if entries[actor].held:
			continue
		entries[actor].work = maxf(entries[actor].work - elapsed * _speed(actor, overrides), 0.0)
