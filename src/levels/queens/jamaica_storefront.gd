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
	_add_counter_stand_in()
	GameState.travel.changed.connect(_stage_darius)
	player.placed.connect(_stage_darius)
	_stage_darius()


## Leading as Darius, there's no shopkeeper to talk to: checking his spot by
## the shelves plays the same script, so the story never dead-ends.
func _add_counter_stand_in() -> void:
	var shopkeeper: Npc = get_node(^"World/Darius")
	var spot := Interactable.new()
	spot.name = "Shelves"
	spot.prompt_verb = "Check"
	spot.position = shopkeeper.position
	var reach := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40, 32)
	reach.shape = shape
	spot.add_child(reach)
	spot.interacted.connect(shopkeeper.talk_to)
	get_node(^"World").add_child(spot)


## Darius stands by the shelves unless the player is controlling him.
## FieldParty refreshes the line first. Keep the saved formation intact.
func _stage_darius() -> void:
	var shopkeeper: Npc = get_node(^"World/Darius")
	var leading: bool = GameState.travel.is_leader(&"darius")
	shopkeeper.set_present(not leading)
	var spot: Interactable = get_node_or_null(^"World/Shelves")
	if spot != null:
		spot.enabled = leading
		spot.collision_layer = Interactable.LAYER_BIT if leading else 0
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
