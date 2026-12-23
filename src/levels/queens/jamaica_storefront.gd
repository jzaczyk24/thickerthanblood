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
