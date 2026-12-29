class_name FieldLooks
extends RefCounted
## Each traveler's walking sprites: eight-direction idle and walk sheets
## (Sergio and Alex from James; Tina and Darius from PR 98).

const SHEETS: Dictionary[StringName, String] = {
	&"player": "res://assets/characters/sergio/sergio_frames.tres",
	&"alex": "res://assets/characters/alex/alex_frames.tres",
	&"tina": "res://assets/characters/tina/tina_frames.tres",
	&"darius": "res://assets/characters/darius/darius_frames.tres",
}


static func frames(id: StringName) -> SpriteFrames:
	return load(SHEETS.get(id, SHEETS[&"player"])) as SpriteFrames
