class_name Sfx
extends RefCounted
## One-shot sound cues from assets/placeholder/sfx/<name>.wav (placeholders
## until real effects exist). Dialogue plays them with [code]~ do
## sfx_<name>[/code]. A cue with no file is silently skipped.

const DIR: String = "res://assets/placeholder/sfx/"
const VOLUME_DB: float = -6.0

## Names played since the game started, newest last, for tests.
static var played: Array[StringName] = []


static func path_for(cue: StringName) -> String:
	return DIR + String(cue) + ".wav"


static func exists(cue: StringName) -> bool:
	return ResourceLoader.exists(path_for(cue))


## Plays [param cue] once and cleans up after itself.
static func play(tree: SceneTree, cue: StringName) -> void:
	if tree == null or not exists(cue):
		played.append(cue)
		return
	play_stream(tree, load(path_for(cue)) as AudioStream, cue)


## Plays a sound that isn't a placeholder cue, recorded as [param cue]. The
## player sits on the root, so it rings on through a scene change.
static func play_stream(tree: SceneTree, stream: AudioStream, cue: StringName) -> void:
	played.append(cue)
	if tree == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = VOLUME_DB
	player.finished.connect(player.queue_free)
	tree.root.add_child(player)
	player.play()
