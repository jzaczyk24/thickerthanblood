extends Node
## Writes what the music did while something else plays the game: one line for
## each cue asked for and one for each cue heard, with the scene, the beat and
## how long it took to come through. Then the left and right level of every
## scene, which shows an effect left behind on one side. Add it to the tree,
## set [member beat] as the run goes, and call [method save].
##
## Levels are only true to the game with a real mix: run with --write-movie
## (mixes in step with the frames) or at normal speed.

const QUIET: float = 0.02

var beat: String = ""

var _rows: PackedStringArray = ["seconds,scene,beat,what,cue,after_seconds"]
var _heard: String = ""
var _asked_at: float = 0.0
var _levels: Dictionary[String, Array] = {}
var _time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MusicManager.cue_started.connect(func(key: StringName) -> void: _asked("asked", key))
	MusicManager.cue_stopped.connect(func(key: StringName) -> void: _asked("stopped", key))


func _process(delta: float) -> void:
	_time += delta
	var loudest: AudioStreamPlayer = null
	for player: AudioStreamPlayer in MusicManager.get_players():
		if player.playing and not player.stream_paused and (loudest == null or player.volume_linear > loudest.volume_linear):
			loudest = player
	var name_now: String = ""
	if loudest != null and loudest.volume_linear > QUIET and loudest.stream != null:
		name_now = loudest.stream.resource_path.get_file().get_basename()
	if name_now != _heard:
		_heard = name_now
		_row("heard", name_now if name_now != "" else "(silence)", "%.2f" % (_time - _asked_at))
	var left: float = db_to_linear(AudioServer.get_bus_peak_volume_left_db(0, 0))
	var right: float = db_to_linear(AudioServer.get_bus_peak_volume_right_db(0, 0))
	if left + right > 0.001:
		var sum: Array = _levels.get_or_add(_scene(), [0.0, 0.0, 0])
		sum[0] += left * left
		sum[1] += right * right
		sum[2] += 1


func save(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(_rows) + "\n\nscene,left_db,right_db,difference_db\n")
	for scene: String in _levels:
		var sum: Array = _levels[scene]
		var left: float = linear_to_db(sqrt(float(sum[0]) / float(sum[2])))
		var right: float = linear_to_db(sqrt(float(sum[1]) / float(sum[2])))
		file.store_string("%s,%.1f,%.1f,%.1f\n" % [scene, left, right, left - right])
	file.close()


func _asked(what: String, key: StringName) -> void:
	_asked_at = _time
	_row(what, str(key), "")


func _row(what: String, cue: String, after: String) -> void:
	_rows.append("%.1f,%s,%s,%s,%s,%s" % [_time, _scene(), beat, what, cue, after])


func _scene() -> String:
	var scene: Node = get_tree().current_scene
	return scene.scene_file_path.get_file().get_basename() if scene != null else ""
