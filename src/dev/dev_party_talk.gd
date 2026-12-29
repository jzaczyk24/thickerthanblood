extends RefCounted
## Development only (Party 01): swaps in the test lines that react to who
## leads and who is here. Test text, so it never reaches a release.

const SWAPS: Dictionary[String, String] = {
	"res://data/dialogue/pizzeria_counter.txt": "res://data/dev/party/jimmys_counter.txt",
}


static func apply(level: Node) -> void:
	for node: Node in level.find_children("*", "StaticBody2D", true, false):
		var npc: Npc = node as Npc
		if npc != null and SWAPS.has(npc.dialogue_path):
			npc.dialogue_path = SWAPS[npc.dialogue_path]
