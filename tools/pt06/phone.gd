extends SceneTree
## Rehearse the house and both tape choices with the actual V3 manager,
## Alex's bus effects and the prologue's own sounds. No story flags.
var tap := AudioEffectCapture.new()
var rate: int
var output := PackedByteArray()
var logbook: Array = []

func _initialize() -> void:
	run.call_deferred()

func take(seconds: float, event: String, fade: float = 0.0) -> void:
	var n := 0
	var rms := Vector2.ZERO
	var key: StringName = root.get_node("MusicManager").get_current_key()
	var start := output.size()/4
	while n < roundi(seconds*rate):
		await process_frame
		var available := tap.get_frames_available()
		if available == 0:
			continue
		var samples := tap.get_buffer(available)
		var offset := output.size()
		output.resize(offset+4*samples.size())
		for pair: Vector2 in samples:
			rms += pair * pair
			output.encode_s16(offset,roundi(clampf(pair.x,-1,1)*32760.0))
			output.encode_s16(offset+2,roundi(clampf(pair.y,-1,1)*32760.0))
			offset += 4
		n += samples.size()
	var row := {"start_s":snappedf(float(start)/rate,0.001),"event":event,"manager":key,"fade_s":fade,"rms":[sqrt(rms.x/n),sqrt(rms.y/n)]}
	print(row)
	logbook.append(row)

func run() -> void:
	rate = roundi(AudioServer.get_mix_rate())
	tap.buffer_length = 2
	AudioServer.add_bus_effect(0,tap)
	var mm := root.get_node("MusicManager")
	var room: Node = load("res://src/levels/prologue/alex_room.gd").new()
	mm.play(&"under_my_roof",0.4,-4.0)
	await take(1.5,"Malba / under_my_roof",0.4)
	PlaceholderSfx.play(root,&"keys",-14)
	await take(1.5,"keys")
	PlaceholderSfx.play(root,&"ring",-14)
	await take(1.5,"phone")
	mm.stop(0.5)
	await take(0.75,"leave kitchen",0.5)
	for key: StringName in [&"cash_only",&"sutphin"]:
		room._add_stereo_effects()
		mm.play(key,0.15)
		await take(2.0,"tape / "+key,0.15)
		create_tween().tween_property(room._amp,^"volume_db",0.0,1.2)
		await take(1.3,"volume up",1.2)
		room._panner.pan = 0.0
		PlaceholderSfx.play(root,&"click",-20.0)
		await take(2.5,"connection")
		create_tween().tween_property(room._amp,^"volume_db",-60.0,0.9)
		await take(1.0,"turn down",0.9)
		mm.stop(0.0)
		PlaceholderSfx.play(root,&"click",-12.0)
		await take(1.6,"click and pause")
		room._remove_stereo_effects()
		mm.play(&"under_my_roof",0.1,-4)
		await take(1.8,"post-room / under_my_roof",0.1)
		mm.stop(0.2)
		await take(0.4,"reset",0.2)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = true
	stream.data = output
	assert(tap.get_discarded_frames() == 0)
	var err := stream.save_to_wav(OS.get_cmdline_user_args()[0])
	assert(err == OK)
	FileAccess.open("res://docs/pt06/listen/phone.json",FileAccess.WRITE).store_string(JSON.stringify(logbook,"\t")+"\n")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	room.free()
	await create_timer(0.25).timeout
	quit()
