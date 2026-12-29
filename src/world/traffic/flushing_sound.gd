class_name FlushingSound
extends RefCounted
## Flushing's one-off street sounds (FL02), heard from where they happen.
## Silent, and logged once in development, until the file exists.

const FOLDER: String = "res://assets/audio/flushing/events/%s.ogg"
const DISTANCE: float = 520.0
const MAX_PLAYING: int = 3

static var _logged: Dictionary[StringName, bool] = {}
static var _playing: Array[AudioStreamPlayer2D] = []


static func play(at: Node2D, id: StringName, volume_db: float = 0.0) -> AudioStreamPlayer2D:
	var path: String = FOLDER % id
	if not at.is_inside_tree():
		return null
	if not ResourceLoader.exists(path):
		if not _logged.has(id) and DevBuild.enabled():
			_logged[id] = true
			print("flushing sound not in this build: %s" % id)
		return null
	_playing = _playing.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	if _playing.size() >= MAX_PLAYING or at.has_node(NodePath("Sound_" + String(id))):
		return null
	var player := AudioStreamPlayer2D.new()
	player.name = "Sound_" + String(id)
	player.stream = load(path)
	player.volume_db = volume_db
	player.max_distance = DISTANCE
	at.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	_playing.append(player)
	return player
