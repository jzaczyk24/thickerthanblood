class_name AudioZone
extends Area2D
## A place with its own sound (docs/flushing/FL01_AUDIO_REQUEST.md). Reserved
## until James supplies recordings: with no file at [method stream_path] it is
## silent. With one, it loops while the player is inside, over the music.

const FOLDER: String = "res://assets/audio/ambience/%s.ogg"
const FADE_SECONDS: float = 0.8
const PLAYER_LAYER_BIT: int = 1 << 1

@export var zone_id: StringName = &""

var _player: AudioStreamPlayer
var _tween: Tween


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	add_to_group(&"audio_zones")
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			_fade(0.0))
	body_exited.connect(func(body: Node2D) -> void:
		if body is Player:
			_fade(-60.0))


func stream_path() -> String:
	return FOLDER % zone_id


func _fade(to_db: float) -> void:
	if not ResourceLoader.exists(stream_path()):
		return
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.stream = load(stream_path())
		_player.volume_db = -60.0
		add_child(_player)
	if not _player.playing and to_db > -60.0:
		_player.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", to_db, FADE_SECONDS)
	if to_db <= -60.0:
		_tween.tween_callback(_player.stop)
