class_name AudioZone
extends Area2D
## A place with its own sound (docs/flushing/FL01_AUDIO_REQUEST.md). With no
## file at [method stream_path] it is silent. With one, it loops while the
## player is inside, over the music. Where places overlap, one bed leads, one
## more sits quietly under it, and a bed never plays twice.

const FOLDER: String = "res://assets/audio/ambience/%s.ogg"
const FADE_SECONDS: float = 0.8
const SILENT_DB: float = -60.0
const SECOND_DB: float = -12.0
const PLAYER_LAYER_BIT: int = 1 << 1
## First wins.
const PRIORITY: Array[StringName] = [&"pool_hall", &"basement_restaurant", &"shopping_arcade", &"lirr_crossing",
		&"subway_entrance", &"bus_stop", &"main_and_roosevelt", &"loading_court", &"restaurant_exhaust"]

static var _occupied: Array[AudioZone] = []
static var _logged: Dictionary[StringName, bool] = {}

@export var zone_id: StringName = &""

var _player: AudioStreamPlayer
var _tween: Tween
var _target_db: float = SILENT_DB


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	add_to_group(&"audio_zones")
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			enter())
	body_exited.connect(func(body: Node2D) -> void:
		if body is Player:
			leave())


func _exit_tree() -> void:
	_occupied.erase(self)


func stream_path() -> String:
	return FOLDER % zone_id


func enter() -> void:
	if not _occupied.has(self):
		_occupied.append(self)
	if not ResourceLoader.exists(stream_path()) and not _logged.has(zone_id) and DevBuild.enabled():
		_logged[zone_id] = true
		print("ambience not in this build: %s" % zone_id)
	_mix(self)


func leave() -> void:
	_occupied.erase(self)
	_fade(SILENT_DB)
	_mix(self)


## The level each occupied zone should play at: {zone: dB}.
static func levels() -> Dictionary:
	var order: Array[AudioZone] = _occupied.duplicate()
	order.sort_custom(func(a: AudioZone, b: AudioZone) -> bool:
		var at: int = PRIORITY.find(a.zone_id)
		var bt: int = PRIORITY.find(b.zone_id)
		return at < bt)
	var out: Dictionary = {}
	var used: Array[StringName] = []
	for zone: AudioZone in order:
		if used.has(zone.zone_id) or used.size() >= 2:
			out[zone] = SILENT_DB
		else:
			out[zone] = 0.0 if used.is_empty() else SECOND_DB
			used.append(zone.zone_id)
	return out


static func _mix(changed: AudioZone) -> void:
	if not changed.is_inside_tree():
		return
	var wanted: Dictionary = levels()
	for zone: AudioZone in wanted:
		zone._fade(wanted[zone])


func _fade(to_db: float) -> void:
	_target_db = to_db
	if not ResourceLoader.exists(stream_path()):
		return
	if _player == null:
		if to_db <= SILENT_DB:
			return
		_player = AudioStreamPlayer.new()
		var stream: AudioStream = load(stream_path())
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_player.stream = stream
		_player.volume_db = SILENT_DB
		add_child(_player)
	# A bed still fading out carries on from where it is.
	if not _player.playing and to_db > SILENT_DB:
		_player.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", to_db, FADE_SECONDS)
	if to_db <= SILENT_DB:
		_tween.tween_callback(_player.stop)
