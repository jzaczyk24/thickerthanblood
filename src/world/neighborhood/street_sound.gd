class_name StreetSound
extends RefCounted
## A one-off sound from somewhere on the street (the Playtest 06 set:
## shop_bell, leaves, brake, vehicle), heard from where it happens. On the Master
## bus, apart from the music.

const FOLDER: String = "res://assets/music/pt06/%s.ogg"
## Silent from about one screen away.
const DISTANCE: float = 420.0


static func play(at: Node2D, sound: StringName, volume_db: float = 0.0) -> AudioStreamPlayer2D:
	var path: String = FOLDER % sound
	if not at.is_inside_tree() or not ResourceLoader.exists(path):
		return null
	var player := AudioStreamPlayer2D.new()
	player.stream = load(path)
	player.volume_db = volume_db
	player.max_distance = DISTANCE
	player.name = "Sound_" + String(sound)
	at.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player
