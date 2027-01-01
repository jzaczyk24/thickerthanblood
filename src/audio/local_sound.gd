class_name LocalSound
extends Node2D
## One neighborhood sound heard from where it happens (QNS02): a train on the
## elevated, the river, a fan. It can follow the listener along a line (a
## track, a shoreline), loop, repeat at random intervals, or play once when
## the party has just come in by bus. Being part of the scene, it stops when
## the scene is left and pauses with the game.

const FOLDER: String = "res://assets/audio/queens/%s.ogg"
const FADE: float = 1.5
const SILENT: float = -40.0

## Set by travel when the trip just made was by bus.
static var arrived_by_bus: bool = false

@export var id: StringName = &""
@export_enum("repeat", "loop", "bus_arrival") var mode: String = "repeat"
## The stretch the sound can come from; both ends equal for a fixed spot.
@export var from: Vector2 = Vector2.ZERO
@export var to: Vector2 = Vector2.ZERO
@export var every_min: float = 20.0
@export var every_max: float = 40.0
## Kept well under the music.
@export var volume_db: float = -10.0
@export var reach: float = 520.0

var player: AudioStreamPlayer2D
## Seconds until the next one-shot.
var wait: float = 0.0


func _ready() -> void:
	position = from
	player = AudioStreamPlayer2D.new()
	player.name = "Player"
	var stream := load(FOLDER % id) as AudioStreamOggVorbis
	stream.loop = mode == "loop"
	player.stream = stream
	player.max_distance = reach
	player.volume_db = SILENT if mode == "loop" else volume_db
	add_child(player)
	_follow()
	if mode == "loop":
		player.play()
		create_tween().tween_property(player, ^"volume_db", volume_db, FADE)
	elif mode == "bus_arrival":
		if arrived_by_bus:
			arrived_by_bus = false
			player.play()
	else:
		# The first one comes sooner, so a short visit still hears it.
		wait = randf_range(every_min, every_max) * 0.3


func _process(delta: float) -> void:
	_follow()
	if mode != "repeat" or player.playing:
		return
	wait -= delta
	if wait <= 0.0:
		wait = randf_range(every_min, every_max)
		player.play()


func _follow() -> void:
	if from == to or not is_inside_tree():
		return
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		position = Geometry2D.get_closest_point_to_segment(camera.get_screen_center_position(), from, to)
