extends Node
## Procedurally synthesised sound effects - no audio files needed.

const RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer3D] = []
var _ui: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _ambient_stream: AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root3d := Node3D.new()
	root3d.name = "SFX3D"
	add_child(root3d)
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 9.0
		p.max_distance = 70.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.bus = "Master"
		root3d.add_child(p)
		_players.append(p)

	_ui = AudioStreamPlayer.new()
	_ui.bus = "Master"
	add_child(_ui)

	_ambient = AudioStreamPlayer.new()
	_ambient.bus = "Master"
	_ambient.volume_db = -22.0
	add_child(_ambient)

	_streams["shot"] = _synth_shot(0.28, 24.0, 95.0, 0.62, 1.0)
	_streams["shotgun"] = _synth_shot(0.42, 14.0, 62.0, 0.78, 1.0)
	_streams["sniper"] = _synth_shot(0.48, 11.0, 74.0, 0.72, 1.0)
	_streams["smg"] = _synth_shot(0.16, 34.0, 145.0, 0.55, 0.88)
	_streams["enemy_shot"] = _synth_shot(0.24, 26.0, 130.0, 0.6, 0.8)
	_streams["hit"] = _synth_shot(0.09, 45.0, 620.0, 0.45, 0.55)
	_streams["headshot"] = _synth_chirp(0.14, 980.0, 1480.0, 0.65)
	_streams["explosion"] = _synth_shot(1.1, 4.5, 42.0, 0.85, 1.0)
	_streams["alert"] = _synth_shot(0.42, 7.0, 240.0, 0.5, 0.55)
	_streams["pickup"] = _synth_chirp(0.22, 520.0, 1040.0, 0.5)
	_streams["reload"] = _synth_clicks(0.38, 0.55)
	_streams["dryfire"] = _synth_clicks(0.08, 0.35)
	_streams["click"] = _synth_chirp(0.07, 900.0, 700.0, 0.35)
	_ambient_stream = _synth_ambient(6.0)

	Globals.apply_volume()


func _synth_shot(duration: float, decay: float, tone: float, lowpass: float, gain: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(tone * 977.0) + n
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var env: float = exp(-t * decay)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var body: float = sin(TAU * tone * t) * 0.45 + sin(TAU * tone * 0.5 * t) * 0.25
		var s := noise * 0.75 + body * 0.45
		prev = lerpf(prev, s, lowpass)
		var v := int(clampf(prev * env * gain, -1.0, 1.0) * 26000.0)
		data.encode_s16(i * 2, v)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	return st


func _synth_chirp(duration: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / duration
		var f: float = lerpf(f0, f1, k)
		phase += TAU * f / RATE
		var env: float = sin(PI * clampf(k, 0.0, 1.0))
		var v := int(clampf(sin(phase) * env * gain, -1.0, 1.0) * 22000.0)
		data.encode_s16(i * 2, v)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	return st


func _synth_clicks(duration: float, gain: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4411
	for i in n:
		var t := float(i) / RATE
		var env := 0.0
		if t < 0.06:
			env = exp(-t * 90.0)
		elif t > 0.2 and t < 0.3:
			env = exp(-(t - 0.2) * 70.0)
		var s := rng.randf_range(-1.0, 1.0) * env * gain
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	return st


func _synth_ambient(duration: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7712
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var wind := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, wind, 0.02)
		var drone: float = sin(TAU * 55.0 * t) * 0.16 + sin(TAU * 82.5 * t) * 0.08
		var swell: float = 0.55 + 0.45 * sin(TAU * 0.08 * t)
		var s := prev * 0.35 * swell + drone * 0.5
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 15000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = n
	return st


func start_ambient() -> void:
	if _ambient_stream == null:
		return
	_ambient.stream = _ambient_stream
	_ambient.volume_db = -23.0
	if not _ambient.playing:
		_ambient.play()


func stop_ambient() -> void:
	_ambient.stop()


func play_3d(_root: Node3D, key: String, pos: Vector3, volume_db: float = 0.0) -> void:
	if not _streams.has(key):
		return
	var chosen: AudioStreamPlayer3D = null
	for p in _players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _players[randi() % _players.size()]
	chosen.stream = _streams[key]
	chosen.global_position = pos
	chosen.volume_db = volume_db
	chosen.pitch_scale = randf_range(0.94, 1.06)
	chosen.play()


func play_ui(key: String, volume_db: float = -4.0) -> void:
	if not _streams.has(key):
		return
	_ui.stream = _streams[key]
	_ui.volume_db = volume_db
	_ui.play()
