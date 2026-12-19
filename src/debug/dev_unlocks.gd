class_name DevUnlocks
extends RefCounted
## Developer-only weapon unlocks (ADR 0014): masteries, His Father's Hands
## and grail or personal weapons in the saved game, without playing the
## stories that award them. They set the same persistent flags and use the
## same [method Party.acquire] as real rewards, so whatever reads them can't
## tell the difference. Refused outside debug builds.


static func allowed() -> bool:
	return OS.is_debug_build()


## Masters or forgets [param family] for Sergio.
static func set_mastery(family: EquipmentData.Family, on: bool) -> bool:
	if not allowed():
		return false
	if on:
		GameState.set_flag(GameStateNode.mastery_flag(family))
	else:
		GameState.clear_flag(GameStateNode.mastery_flag(family))
	return true


## Masters the first [param count] families of [constant GameStateNode.MASTERABLE]
## and forgets the rest (0 forgets them all).
static func set_mastery_count(count: int) -> bool:
	if not allowed():
		return false
	for i: int in GameStateNode.MASTERABLE.size():
		set_mastery(GameStateNode.MASTERABLE[i], i < count)
	return true


static func mastery_count() -> int:
	var n: int = 0
	for family: EquipmentData.Family in GameStateNode.MASTERABLE:
		if GameState.is_flag_set(GameStateNode.mastery_flag(family)):
			n += 1
	return n


static func set_fathers_hands(on: bool) -> bool:
	if not allowed():
		return false
	if on:
		GameState.set_flag(GameStateNode.FATHERS_HANDS_FLAG)
	else:
		GameState.clear_flag(GameStateNode.FATHERS_HANDS_FLAG)
	return true


## Sergio's basic Taser use (Tina's relationship arc).
## Meets every unlock condition of the His Father's Hands memory except the
## visit itself: Sergio's personal story done, all six neighborhood trees.
static func ready_fathers_hands_memory() -> bool:
	if not allowed():
		return false
	GameState.set_flag(FathersHandsMemory.STORY_FLAG)
	for tree: TrainingData in Progression.get_training():
		GameState.progression.add_training(tree.id, tree.steps)
	return true


static func set_taser_trained(on: bool) -> bool:
	if not allowed():
		return false
	if on:
		GameState.set_flag(GameStateNode.TASER_FLAG)
	else:
		GameState.clear_flag(GameStateNode.TASER_FLAG)
	return true


## Puts the piece with [param id_] in the party's bag (once for a unique
## piece). Returns false if refused, unknown or already owned.
static func grant(id_: StringName) -> bool:
	if not allowed():
		return false
	var item: EquipmentData = EquipmentCatalog.find(id_)
	if item == null or item.tags.has(&"mastery"):
		return false
	return GameState.party.acquire(item)


## Every grail and personal weapon the party doesn't have yet. Returns how
## many were added.
static func grant_all_grails() -> int:
	var added: int = 0
	for item: EquipmentData in EquipmentCatalog.get_all():
		if item.tracks_acquisition and grant(item.id):
			added += 1
	return added


# ---- relationships and training (ADR 0017) ---------------------------------------

## Puts the saved game's [param bond_id] arc at [param rank] (its rewards
## earned the same way real progress earns them).
static func set_bond_rank(bond_id: StringName, rank: int) -> bool:
	if not allowed():
		return false
	GameState.progression.set_rank(bond_id, rank)
	return true


static func set_training(tree_id: StringName, lessons: int) -> bool:
	if not allowed():
		return false
	GameState.progression.set_training(tree_id, lessons)
	return true


## Every arc and tree complete (Thicker Than Blood unlocked), or all back to zero.
static func set_all_progression(complete: bool) -> bool:
	if not allowed():
		return false
	for bond: BondData in Progression.get_bonds():
		GameState.progression.set_rank(bond.id, bond.max_rank() if complete else 0)
	for tree: TrainingData in Progression.get_training():
		GameState.progression.set_training(tree.id, tree.steps if complete else 0)
	return true


## Fires a progression event in the saved game, as a quest would.
static func trigger_event(event_id: StringName) -> PackedStringArray:
	if not allowed():
		return PackedStringArray()
	return GameState.progression.trigger(event_id)
