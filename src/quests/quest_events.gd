class_name QuestEvents
extends RefCounted
## [code]~ do[/code] events for the personal weapon stories (ADR 0020):
## the Walking Stick's tenant moves and Darius's stock for Paid in Full.
## [WorldEvents] forwards the events named here.

const WALKING_STICK: StringName = &"the_walking_stick"
## Stage 2 of the Walking Stick: every tenant move.
const TENANT_MOVES: int = 3
const TENANT_MOVE: String = "walking_stick_move_"
const PAID_IN_FULL: StringName = &"paid_in_full"
const DARIUS_STOCK: String = "res://data/items/quest/darius_stock.tres"
## Set when the stock reaches the storefront; the next visit is "the next
## morning" ([JamaicaStorefront]).
const OVERNIGHT: StringName = &"paid_in_full_overnight"


static func handles(name: String) -> bool:
	return name.begins_with(TENANT_MOVE) or name in ["check_darius_stock", "hand_over_darius_stock"]


static func tenant_move_flag(n: int) -> StringName:
	return StringName(TENANT_MOVE + str(n))


static func tenant_moves_done() -> int:
	var done: int = 0
	for n: int in range(1, TENANT_MOVES + 1):
		if GameState.is_flag_set(tenant_move_flag(n)):
			done += 1
	return done


static func handle(name: String) -> PackedStringArray:
	var notes := PackedStringArray()
	if name.begins_with(TENANT_MOVE):
		var n: int = int(name.substr(TENANT_MOVE.length()))
		if Quests.stage(WALKING_STICK) != 2 or GameState.is_flag_set(tenant_move_flag(n)):
			return notes
		GameState.set_flag(tenant_move_flag(n))
		notes.append("Tenant moves · %d/%d" % [tenant_moves_done(), TENANT_MOVES])
		if tenant_moves_done() >= TENANT_MOVES:
			Quests.advance(WALKING_STICK, 3)
		return notes
	var stock: ItemData = load(DARIUS_STOCK)
	match name:
		"check_darius_stock":
			GameState.set_flag(&"has_darius_stock", GameState.inventory.has(stock))
		"hand_over_darius_stock":
			if Quests.stage(PAID_IN_FULL) == 2 and GameState.inventory.remove(stock):
				notes.append("Handed over %s." % stock.display_name)
				Quests.advance(PAID_IN_FULL, 3)
				GameState.set_flag(OVERNIGHT)
			GameState.set_flag(&"has_darius_stock", false)
	return notes
