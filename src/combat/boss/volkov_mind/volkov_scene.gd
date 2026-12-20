class_name VolkovScene
extends RefCounted
## What Volkov can see right now (ADR 0023): each opponent as they look and
## his own condition. Built fresh by [VolkovPerception] before each decision
## from plain values only. Opponents are handles with apparent bands, never
## fighters, health, SP, Heat, cooldowns, bags or hidden modifiers.


## One opponent as he sees them now.
class Sighting:
	extends RefCounted
	var handle: int = 0
	var name: String = ""
	var standing: bool = true
	## 0 unhurt, 1 scuffed, 2 hurt, 3 badly hurt, 4 critical, 5 down.
	var injury: int = 0
	## 0 fresh, 1 winded, 2 spent (breathing, posture: never SP).
	var exhaustion: int = 0
	var guarding: bool = false
	## Who they're standing in front of (a handle), or -1.
	var covering: int = -1
	var exposed: bool = false
	var staggered: bool = false
	## A weapon in hand: &"handgun", &"taser" or &"".
	var in_hand: StringName = &""
	## Worn pieces you can see (weapon, accessories): visible names only.
	var gear: PackedStringArray = []
	## Visible hindrances by look: {"label": String, "harmful": bool,
	## "mine": the id of his own move behind it, if it's one of his (he knows
	## his own work), else &""}.
	var conditions: Array[Dictionary] = []
	## Visible boosts on them (beneficial, temporary).
	var boosts: int = 0
	## Visibly set up for something: a teammate just sent forward to them.
	var set_up: bool = false

	func harmed() -> int:
		return conditions.filter(func(c: Dictionary) -> bool: return bool(c["harmful"])).size()

	func has_mine(id_: StringName) -> bool:
		return conditions.any(func(c: Dictionary) -> bool: return c["mine"] == id_)


## His own condition: he knows his body, his moves and his plans.
class Myself:
	extends RefCounted
	var phase: int = 0
	var health_percent: int = 100
	var stamina: int = 0
	## His own statuses by id.
	var statuses: PackedStringArray = []
	var harmed: bool = false
	## A move he announced and hasn't landed yet.
	var committed: bool = false
	var gun_holstered: bool = false
	## Someone he must face (a duel, a taunt, a call-out), or -1.
	var forced_target: int = -1
	## This movement's moves he could use now: {"id": StringName, "single":
	## bool, "area": bool, "offensive": bool, "self": bool, "cost": int,
	## "ready": bool (affordable, off cooldown)}.
	var moves: Array[Dictionary] = []

	func has(id_: StringName) -> bool:
		return statuses.has(String(id_))

	func can(id_: StringName) -> bool:
		return moves.any(func(m: Dictionary) -> bool: return m["id"] == id_ and bool(m["ready"]))

	func move_info(id_: StringName) -> Dictionary:
		for m: Dictionary in moves:
			if m["id"] == id_:
				return m
		return {}


var me: Myself = Myself.new()
var opponents: Array[Sighting] = []
## Turns he has watched go by.
var turn: int = 0


func standing() -> Array[Sighting]:
	return opponents.filter(func(s: Sighting) -> bool: return s.standing)


func sighting(handle: int) -> Sighting:
	for s: Sighting in opponents:
		if s.handle == handle:
			return s
	return null
