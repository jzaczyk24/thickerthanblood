class_name JamaicaStorefront
extends NeighborhoodLevel
## Darius's Jamaica storefront (Paid in Full, ADR 0020). Handing over his stock
## sets [constant QuestEvents.OVERNIGHT]; the next visit is "the next
## morning": Darius's truck is already there and the boxes are out ([BoxHaul]).


func _ready() -> void:
	# Continue and the end of a fight are the same visit. Read before super().
	if not is_resuming():
		morning()
	super()
	GameState.travel.changed.connect(_stage_darius)
	player.placed.connect(_stage_darius)
	_stage_darius()


## Darius stands by the shelves unless the player is controlling him.
## FieldParty refreshes the line first. Keep the saved formation intact.
func _stage_darius() -> void:
	var shopkeeper: Npc = get_node(^"World/Darius")
	shopkeeper.set_present(not GameState.travel.is_leader(&"darius"))
	if field_party != null:
		for follower: Follower in field_party.active():
			if follower.get_meta(&"member") == &"darius":
				follower.hide()


## Moves Paid in Full on to the boxes if the stock went in on an earlier
## visit. Returns true when it did.
static func morning() -> bool:
	if not GameState.is_flag_set(QuestEvents.OVERNIGHT):
		return false
	GameState.clear_flag(QuestEvents.OVERNIGHT)
	if Quests.stage(QuestEvents.PAID_IN_FULL) != 3:
		return false
	Quests.advance(QuestEvents.PAID_IN_FULL, 4)
	return true
