class_name AudioBank
extends Node

## Kenney CC0 one-shots (see assets/audio/CREDITS.txt). The music bed is original.

var sfx_on := true
var music_on := true

var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _streams := {}


func _ready() -> void:
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_music = AudioStreamPlayer.new()
	_music.bus = "Master"
	add_child(_music)
	_streams = {
		"click": _sample("res://assets/audio/kenney/click.ogg", _tone(520.0, 0.045, 0.35, 28.0)),
		"step": _sample("res://assets/audio/kenney/step.ogg", _tone(210.0, 0.04, 0.28, 40.0)),
		"roll": _sample("res://assets/audio/kenney/roll.ogg", _ticks()),
		"capture": _sample("res://assets/audio/kenney/slap.ogg", _sweep(420.0, 180.0, 0.18, 0.4)),
		"slap": _sample("res://assets/audio/kenney/punch.ogg", _sweep(420.0, 180.0, 0.18, 0.4)),
		"home": _sample("res://assets/audio/kenney/home.ogg", _chime([523.0, 659.0, 784.0], 0.11, 0.32)),
		"bonus": _sample("res://assets/audio/kenney/bonus.ogg", _tone(740.0, 0.12, 0.3, 8.0)),
		"safe": _sample("res://assets/audio/kenney/safe.ogg", _tone(880.0, 0.08, 0.25, 12.0)),
		"hop": _sample("res://assets/audio/kenney/hop.ogg", _tone(420.0, 0.06, 0.3, 18.0)),
		"win": _sample("res://assets/audio/kenney/win.ogg", _chime([392.0, 494.0, 587.0, 784.0], 0.14, 0.38)),
	}
	_music.stream = _loop()
	_music.volume_db = -18.0
	if music_on:
		_music.play()


func set_sfx(enabled: bool) -> void:
	sfx_on = enabled


func set_music(enabled: bool) -> void:
	music_on = enabled
	if _music == null:
		return
	if enabled and not _music.playing:
		_music.play()
	elif not enabled and _music.playing:
		_music.stop()


func _sample(path: String, fallback: AudioStream) -> AudioStream:
	if ResourceLoader.exists(path):
		var stream: AudioStream = load(path)
		if stream != null:
			return stream
	return fallback


func play(name: String) -> void:
	if not sfx_on or not _streams.has(name):
		return
	for player in _players:
		if not player.playing:
			player.stream = _streams[name]
			player.play()
			return
	_players[0].stream = _streams[name]
	_players[0].play()


func _tone(freq: float, dur: float, vol: float, decay: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var env := exp(-t * decay)
		samples[i] = sin(TAU * freq * t) * env * vol
	return _wav(samples, false)


func _sweep(a: float, b: float, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var freq := lerpf(a, b, t)
		phase += TAU * freq / float(rate)
		var env := (1.0 - t) * (1.0 - t)
		samples[i] = sin(phase) * env * vol
	return _wav(samples, false)


func _chime(freqs: Array, note: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var samples := PackedFloat32Array()
	for f in freqs:
		var n := int(rate * note)
		for i in n:
			var t := float(i) / float(rate)
			var env := exp(-t * 7.0)
			samples.append(sin(TAU * float(f) * t) * env * vol)
	return _wav(samples, false)


func _ticks() -> AudioStreamWAV:
	var rate := 22050
	var samples := PackedFloat32Array()
	samples.resize(int(rate * 0.28))
	for k in 5:
		var start := int(rate * (0.02 + float(k) * 0.045))
		for i in int(rate * 0.02):
			var idx := start + i
			if idx >= samples.size():
				break
			var env := 1.0 - float(i) / float(rate * 0.02)
			samples[idx] += sin(TAU * 180.0 * float(i) / float(rate)) * env * 0.3
	return _wav(samples, false)


func _loop() -> AudioStreamWAV:
	var rate := 22050
	var beats := 8
	var beat := 0.55
	var n := int(rate * beat * float(beats))
	var samples := PackedFloat32Array()
	samples.resize(n)
	var scale: Array[float] = [261.63, 293.66, 329.63, 392.0, 440.0]
	var pattern: Array[int] = [0, 2, 4, 2, 3, 4, 1, 0]
	for b in beats:
		var freq := scale[pattern[b]]
		var start := int(rate * beat * float(b))
		var len := int(rate * beat * 0.92)
		for i in len:
			var t := float(i) / float(rate)
			var env := exp(-t * 3.2)
			var idx := start + i
			if idx >= n:
				break
			samples[idx] += sin(TAU * freq * t) * env * 0.16
			samples[idx] += sin(TAU * freq * 2.0 * t) * env * 0.04
	# Quiet pad so the loop point is near silence at both ends.
	for i in n:
		var t := float(i) / float(n)
		var edge := minf(t * 20.0, minf((1.0 - t) * 20.0, 1.0))
		samples[i] = samples[i] * edge + sin(TAU * 130.8 * float(i) / float(rate)) * 0.03 * edge
	var stream := _wav(samples, true)
	return stream


func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 255
		data[i * 2 + 1] = (v >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	stream.data = data
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream
