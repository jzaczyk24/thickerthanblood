class_name BattleResults
extends RefCounted
## What one finished fight actually paid (ADR 0040). GameState opens it when
## a fight ends, writes down each award as it hands it over, and closes it:
## the screen that shows it reads it and pays nothing. Not saved.

## A win on terms, or because everyone left gave up or ran, is a win too.
enum Outcome { VICTORY, NEGOTIATED, DEFEAT, ESCAPED }


## One fighter's share.
class Member extends RefCounted:
	var id: StringName = &""
	var display_name: String = ""
	## For the portrait, and the curve their XP is read on.
	var data: CharacterData
	var curve: LevelCurve
	## Knocked out when the fight ended.
	var fell: bool = false
	var xp_gained: int = 0
	var xp_before: int = 0
	var xp_after: int = 0
	var level_before: int = 1
	var level_after: int = 1
	## Permanent stats, without gear.
	var stats_before: StatBlock
	var stats_after: StatBlock
	## What the levels added, stat by stat: all 0 without a level up.
	var stat_gains: StatBlock = StatBlock.new()

	var _state: CharacterState


	func _init(state: CharacterState) -> void:
		_state = state
		id = state.data.id
		display_name = state.data.display_name
		data = state.data
		curve = state.curve
		fell = state.is_defeated()
		xp_before = state.xp
		level_before = state.get_level()
		stats_before = state.get_base_stats()
		close()


	func close() -> void:
		xp_after = _state.xp
		xp_gained = xp_after - xp_before
		level_after = _state.get_level()
		stats_after = _state.get_base_stats()
		for pair: Array in StatBlock.LABELS:
			var before: int = stats_before.get(pair[1])
			var after: int = stats_after.get(pair[1])
			stat_gains.set(pair[1], after - before)


	func leveled_up() -> bool:
		return level_after > level_before


class ItemCount extends RefCounted:
	var item: ItemData
	var count: int = 0


var encounter_id: StringName = &""
var outcome: Outcome = Outcome.DEFEAT
## This win closed the one-time reward: the first win of a story fight, or
## the first of a challenge that met its rules.
var first_win: bool = false
## Everyone who fought, Sergio first.
var members: Array[Member] = []
## Received, in cents.
var money: int = 0
## Received, in the order they came, one entry per item.
var items: Array[ItemCount] = []
## One line each: bond ranks, lessons and what they opened, a completed
## challenge.
var unlocks := PackedStringArray()


func _init(fight: EncounterData, result: Outcome, fighters: Array[CharacterState]) -> void:
	encounter_id = fight.id
	outcome = result
	for state: CharacterState in fighters:
		members.append(Member.new(state))


func is_win() -> bool:
	return outcome == Outcome.VICTORY or outcome == Outcome.NEGOTIATED


## [param id]'s share, or null if they weren't in the fight.
func get_member(id: StringName) -> Member:
	for member: Member in members:
		if member.id == id:
			return member
	return null


func add_item(item: ItemData, count: int) -> void:
	for entry: ItemCount in items:
		if entry.item == item:
			entry.count += count
			return
	var added := ItemCount.new()
	added.item = item
	added.count = count
	items.append(added)


## Reads the fighters again once everything is paid.
func close() -> void:
	for member: Member in members:
		member.close()
