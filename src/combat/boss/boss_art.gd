class_name BossArt
extends RefCounted
## The approved boss renders on the battlefield (docs/bosses/BOSS_ART.md).
## Their sheets are built by tools/extract_boss_art.py, face left and are
## never mirrored, so a fight against one puts the boss on the right and the
## party on the left ([CombatScene]), as the Gantry storyboard stages it.

const DIR: String = "res://assets/bosses/"
## Set on a SpriteFrames whose art faces left.
const FACES_LEFT: StringName = &"faces_left"
## Character id -> sheet. Volkov starts the fight as &"volkov" and each later
## movement brings its own character.
const VOLKOV: Dictionary[StringName, String] = {
	&"volkov": "viktor/volkov_i", &"volkov_i": "viktor/volkov_i",
	&"volkov_ii": "viktor/volkov_ii", &"volkov_iii": "viktor/volkov_iii",
}
## The chapter renders, left to right on the source sheet.
const CHAPTER: Array[StringName] = [&"foreman", &"boxer", &"burgundy", &"umbrella"]


## The battle frames [param data] wears: the approved render where there is
## one, otherwise its own.
static func frames_for(data: CharacterData) -> SpriteFrames:
	if VOLKOV.has(data.id) and data.battle_frames != null:
		return load(DIR + VOLKOV[data.id] + ".tres") as SpriteFrames
	return data.battle_frames


static func chapter_frames(id: StringName) -> SpriteFrames:
	return load(DIR + "chapter/%s.tres" % id) as SpriteFrames


static func faces_left(frames: SpriteFrames) -> bool:
	return frames != null and frames.get_meta(FACES_LEFT, false)
