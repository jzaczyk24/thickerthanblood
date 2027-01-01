class_name GantryGate
extends RefCounted
## The one way into the finale from the park (GP01). The arena offers it only
## after all four have had their last free night in Queens, and asks before
## committing. Ordinary midnight exploration never qualifies.
##
## The free night sequences aren't built yet (James writes them); each sets
## its own flag here when it ends.

const FINALE_SCENE: String = "res://src/levels/gantry/gantry_finale.tscn"
## Set by each member's free night when they say goodnight.
const FREE_NIGHT_FLAGS: Dictionary[StringName, StringName] = {
	&"player": &"free_night_sergio_done", &"alex": &"free_night_alex_done",
	&"darius": &"free_night_darius_done", &"tina": &"free_night_tina_done",
}
const WON_FLAG: StringName = &"gantry_won"
## A copy of the save made at the point of no return, which later saves
## never overwrite.
const BACKUP_SUFFIX: String = ".before_gantry"
const AFTER_SPAWN: StringName = &"after_finale"


static func free_night_over() -> bool:
	for id: StringName in FREE_NIGHT_FLAGS:
		if not GameState.is_flag_set(FREE_NIGHT_FLAGS[id]):
			return false
	return true


static func ready() -> bool:
	return free_night_over() and not GameState.is_flag_set(WON_FLAG)


static func backup_path() -> String:
	return SaveGame.path + BACKUP_SUFFIX


## The recoverable pre-finale save: the slot itself, so Continue comes back
## to the transfer bridge, plus the copy. False, and nothing committed, if
## either can't be written.
static func keep_save(at: Vector2, facing: Vector2) -> bool:
	for id: StringName in FREE_NIGHT_FLAGS:
		GameState.join_party(id)
	var data: Dictionary = SaveGame.snapshot(GameState, at, facing)
	if not SaveGame.write(data):
		return false
	var slot: String = SaveGame.path
	SaveGame.path = backup_path()
	var kept: bool = SaveGame.write(data)
	SaveGame.path = slot
	return kept
