extends RefCounted
## Development only (Party 01): swaps in the test lines that react to who
## leads and who is here. Test text, so it never reaches a release.

const SWAPS: Dictionary[String, String] = {
	"res://data/dialogue/pizzeria_counter.txt": "res://data/dev/party/jimmys_counter.txt",
}
const OVERTIME: String = "res://src/levels/queens/shops/modells.tscn"
const OVERTIME_DIALOGUE: String = "res://data/dev/party/overtime_clerk.txt"
## On the open floor beside the register, clear of the racks.
const OVERTIME_AT := Vector2(440, 196)


static func apply(level: Node) -> void:
	if level.scene_file_path == OVERTIME:
		_add_overtime_talker(level)
	for node: Node in level.find_children("*", "StaticBody2D", true, false):
		var npc: Npc = node as Npc
		if npc != null and SWAPS.has(npc.dialogue_path):
			npc.dialogue_path = SWAPS[npc.dialogue_path]


static func _add_overtime_talker(level: Node) -> void:
	var talker: Npc = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate() as Npc
	talker.name = "PartyTalk"
	talker.position = OVERTIME_AT
	talker.dialogue_path = OVERTIME_DIALOGUE
	talker.frames = load("res://assets/characters/townsfolk/clothing_clerk_frames.tres") as SpriteFrames
	talker.dialogue_box = (level as Level).dialogue_box
	level.get_node(^"World").add_child(talker)
