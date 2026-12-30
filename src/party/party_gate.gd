class_name PartyGate
extends RefCounted
## Holds back scripted beats a development custom cast can't honestly play: a
## scene where Sergio or Alex speaks, or a fight whose fighters aren't walking
## here. Nothing is set, advanced or added. In normal play it never blocks.

const REQUIRED: Dictionary[String, StringName] = {"sergio": &"player", "alex": &"alex"}


static func missing_for_script(dialogue: DialogueScript) -> Array[StringName]:
	var out: Array[StringName] = []
	if not GameState.travel.custom:
		return out
	for steps: Array in dialogue.sections.values():
		for step: Dictionary in steps:
			if step["kind"] != DialogueScript.Kind.LINE:
				continue
			var id: StringName = REQUIRED.get(DialogueBox.split_speaker(step["speaker"])[0].to_lower(), &"")
			if id != &"" and not GameState.travel.is_present(id) and not out.has(id):
				out.append(id)
	return out


static func missing(ids: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	if not GameState.travel.custom:
		return out
	for id: StringName in ids:
		if not GameState.travel.is_present(id):
			out.append(id)
	return out


static func missing_for_fight(fight: EncounterData) -> Array[StringName]:
	if fight == null:
		return []
	var needed: Array = [TravelingParty.SERGIO]
	if not fight.solo:
		needed.append_array(fight.allies if DevBuild.party_override.is_empty() else DevBuild.party_override)
	return missing(needed)


## The development explanation, as dialogue text.
static func explanation(ids: Array[StringName]) -> String:
	var names := PackedStringArray()
	for id: StringName in ids:
		names.append("Sergio" if id == &"player" else String(id).capitalize())
	return "DEV · Held back: this needs %s walking with you. Nothing has changed." % " and ".join(names)


## Says why in the current level's dialogue box, if it has one.
static func explain(tree: SceneTree, ids: Array[StringName]) -> void:
	var level: Level = tree.current_scene as Level
	if level != null and level.dialogue_box != null and not level.dialogue_box.is_open():
		level.dialogue_box.play(DialogueScript.parse("== start\n%s\n" % explanation(ids)))
