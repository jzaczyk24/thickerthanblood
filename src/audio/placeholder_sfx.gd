class_name PlaceholderSfx
extends RefCounted
## Synthesised stand-in sounds for the prologue (a car horn, a cassette
## click, keys on a hook...) until real recordings exist. Played on the
## Master bus, never through the MusicManager.

const RATE: int = 22050

## Every sound this class can make.
const KINDS: Array[StringName] = [&"horn", &"click", &"bump", &"dial_tone", &"keys", &"rattle", &"zip", &"ring",
		&"tap", &"engine", &"puck"]


## Plays [param kind] under [param parent]. Looping sounds (the dial tone)
## keep going until the returned player is stopped or freed.
static func play(parent: Node, kind: StringName, volume_db: float = -6.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = make(kind)
	player.volume_db = volume_db
	player.name = "Sfx_" + String(kind)
	parent.add_child(player)
	player.play()
	if (player.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED:
		player.finished.connect(player.queue_free)
	return player


static func make(kind: StringName) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var loop: bool = false
	match kind:
		&"horn":
			# Two short taps.
			_tone(samples, [392.0, 494.0], 0.14, 0.5, true)
			_silence(samples, 0.12)
			_tone(samples, [392.0, 494.0], 0.14, 0.5, true)
		&"click":
			_noise(samples, 0.012, 0.6, 400.0)
		&"bump":
			_tone(samples, [70.0], 0.09, 0.8, false, 30.0)
		&"rattle":
			for i: int in 7:
				_noise(samples, 0.03, 0.35, 80.0)
				_silence(samples, 0.05 + 0.02 * (i % 3))
		&"dial_tone":
			_tone(samples, [350.0, 440.0], 1.0, 0.25, false, 0.0)
			loop = true
		&"keys":
			for f: float in [2400.0, 3100.0, 2750.0, 3500.0]:
				_tone(samples, [f, f * 1.51], 0.07, 0.25, false, 40.0)
			_tone(samples, [1800.0, 2700.0], 0.25, 0.3, false, 14.0)
		&"zip":
			_noise(samples, 0.45, 0.25, 0.0)
		&"ring":
			for i: int in 2:
				_tone(samples, [440.0, 480.0], 0.4, 0.25, true)
				_silence(samples, 0.2)
		&"tap":
			# A palm caught: a short slap.
			_noise(samples, 0.025, 0.7, 120.0)
		&"engine":
			# A car crawling past.
			_tone(samples, [55.0, 82.0], 2.4, 0.3, true, 0.4)
		&"puck":
			_tone(samples, [900.0], 0.04, 0.4, false, 60.0)
		_:
			push_error("no placeholder sound %s" % kind)
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


static func _tone(out: PackedFloat32Array, freqs: Array, seconds: float, gain: float, square: bool, decay: float = 0.0) -> void:
	var count: int = int(seconds * RATE)
	for i: int in count:
		var t: float = float(i) / RATE
		var v: float = 0.0
		for f: float in freqs:
			var s: float = sin(TAU * f * t)
			v += signf(s) * 0.6 if square else s
		v /= freqs.size()
		var envelope: float = exp(-decay * t) if decay > 0.0 else 1.0
		# Short ramps so nothing pops.
		envelope *= minf(1.0, minf(i, count - i) / (0.004 * RATE))
		out.append(v * gain * envelope)


static func _noise(out: PackedFloat32Array, seconds: float, gain: float, decay: float) -> void:
	var count: int = int(seconds * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = count
	for i: int in count:
		var t: float = float(i) / RATE
		var envelope: float = exp(-decay * t) if decay > 0.0 else 1.0
		out.append(rng.randf_range(-1.0, 1.0) * gain * envelope)


static func _silence(out: PackedFloat32Array, seconds: float) -> void:
	for i: int in int(seconds * RATE):
		out.append(0.0)
