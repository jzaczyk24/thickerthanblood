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
## The challenge opponents (docs/bosses/CHALLENGES_ART.md), by enemy id. Wired
## here, not into data/enemies/challenges, which the builder regenerates.
const CHALLENGE: Array[StringName] = [&"retired_boxer", &"sparring_partner", &"wrestler_1", &"wrestler_2",
		&"wrestler_3", &"wrestling_champion", &"mastery_whitestone", &"mastery_flushing_1",
		&"mastery_flushing_2", &"mastery_flushing_3", &"mastery_flushing_4", &"mastery_jackson_heights",
		&"mastery_jamaica", &"mastery_lic"]
const CHALLENGE_DIR: String = DIR + "challenge/"


## The battle frames [param data] wears: the approved render where there is
## one, otherwise its own.
static func frames_for(data: CharacterData) -> SpriteFrames:
	if CHALLENGE.has(data.id):
		return load(CHALLENGE_DIR + String(data.id) + ".tres") as SpriteFrames
	if VOLKOV.has(data.id) and data.battle_frames != null:
		return load(DIR + VOLKOV[data.id] + ".tres") as SpriteFrames
	return data.battle_frames


## The height of the cell [param data] stands in: its feet are at the bottom.
static func height_for(data: CharacterData) -> int:
	if CHALLENGE.has(data.id):
		return int(frames_for(data).get_frame_texture(&"idle_e", 0).get_size().y)
	return data.battle_sprite_height if data.battle_frames != null else 48


## The turn-order face: the character's own portrait, else for a challenge
## opponent a crop of the battle pose (their portrait art is for speaking).
static func face_for(data: CharacterData) -> Texture2D:
	if data.portrait == null and CHALLENGE.has(data.id):
		return load(CHALLENGE_DIR + String(data.id) + "_face.png") as Texture2D
	return data.portrait


## A challenge opponent's portrait of [param id] for the development gallery, or null.
static func preview_portrait(id: StringName) -> Texture2D:
	return load(CHALLENGE_DIR + String(id) + "_portrait.png") as Texture2D if CHALLENGE.has(id) else null


static func chapter_frames(id: StringName) -> SpriteFrames:
	return load(DIR + "chapter/%s.tres" % id) as SpriteFrames


static func faces_left(frames: SpriteFrames) -> bool:
	return frames != null and frames.get_meta(FACES_LEFT, false)
