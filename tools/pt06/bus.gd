extends SceneTree
## Capture the actual mixer output in a scratch run, independent of the score director.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var bus: int = AudioServer.get_bus_index(&"Music")
	assert(bus >= 0)
	var tap := AudioEffectCapture.new()
	tap.buffer_length = 1.0
	AudioServer.add_bus_effect(bus,tap)
	var player := AudioStreamPlayer.new()
	player.bus = &"Music"
	root.add_child(player)
	var results: Dictionary = {}
	var manifest := MusicManifest.load_from("res://assets/music/pt06/cues.json")
	assert(manifest.is_valid())
	for key: String in ["ordinary_win","results_bed","kitchen_keys","kitchen_pulse"]:
		var stream: AudioStreamOggVorbis = load("res://assets/music/pt06/"+key+".ogg")
		player.stream = stream
		tap.clear_buffer()
		player.play()
		var elapsed := 0.0
		var peak := Vector2.ZERO
		var count := 0
		var duration: float = 60.1 if key == "results_bed" else stream.get_length()
		while count < ceili(duration * AudioServer.get_mix_rate()):
			await process_frame
			elapsed += root.get_process_delta_time()
			var n: int = tap.get_frames_available()
			if n > 0:
				var samples := tap.get_buffer(n)
				for sample: Vector2 in samples:
					peak = peak.max(sample.abs())
				count += samples.size()
		player.stop()
		results[key] = {"frames":count,"peak":[peak.x,peak.y],"rate":AudioServer.get_mix_rate(),"seconds":elapsed,"loop":stream.loop}
		print(key,results[key])
		if peak.x < 0.001 or peak.y < 0.001:
			quit(1)
			return
	var f := FileAccess.open("res://docs/pt06/listen/bus.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(results,"\t"))
	quit()
