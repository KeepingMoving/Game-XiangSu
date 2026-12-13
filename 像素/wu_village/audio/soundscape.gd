extends Node
## 村口的手作声场。构建每条短 PCM 一次，播放阶段只复用音源和缓冲区。
const RATE := 22050
const VOICES := 6
const SEED := 7423
var _bank: Dictionary[String, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
var _cursor := 0
var _wind: AudioStreamPlayer
var _can_mix: bool
var _birds: Timer
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	# 无声检查可能在音频线程首次回收前退出。录制影片也使用 Dummy，需要正常混音。
	_can_mix = AudioServer.get_driver_name() != "Dummy" or not Engine.get_write_movie_path().is_empty()
	_random.seed = SEED
	_build()
	for i in VOICES:
		_voices.append(_player())
	_wind = _player()
	_wind.stream = _bank.breeze
	_wind.volume_db = -4.0
	if _can_mix:
		_wind.play()
	_birds = Timer.new()
	_birds.one_shot = true
	add_child(_birds)
	_birds.timeout.connect(_birdsong)
	_birds.start(3.2)


func _exit_tree() -> void:
	_birds.stop()
	_wind.stop()
	for player in _voices:
		player.stop()


func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player


func _birdsong() -> void:
	play_cue("bird")
	_birds.start(_random.randf_range(8.0, 17.0))


func get_cue(id: String) -> AudioStreamWAV:
	return _bank.get(id)


func play_cue(id: String) -> void:
	var cue := get_cue(id)
	if cue == null:
		push_warning("村口音效不存在 " + id)
		return
	var player := _voices[_cursor]
	_cursor = (_cursor + 1) % VOICES
	player.stream = cue
	player.volume_db = -5.0
	player.pitch_scale = 1.0
	if id in ["step", "ratchet", "water", "bird"]:
		player.pitch_scale = _random.randf_range(0.93, 1.07)
	if _can_mix:
		player.play()


func _build() -> void:
	var b := Buffer.new(0.62)
	b.noise(0.0, 0.08, 0.25, 0.60)
	b.tone(0.0, 0.10, 0.32, 388, 295)
	for i in 4:
		b.tone(0.045 + i * 0.051, 0.09, 0.16, 908 + 86 * i, 1240 + 116 * i)
	b.tone(0.20, 0.38, 0.21, 886, 288)
	b.tone(0.29, 0.30, 0.13, 216, 142)
	_bank.spring = b.wav()

	b = Buffer.new(0.53)
	b.meow()
	b.noise(0.012, 0.37, 0.042, 0.50, 0.048)
	_bank.cat = b.wav()

	b = Buffer.new(1.12)
	b.noise(0.0, 0.27, 0.46, 0.23)
	b.noise(0.0, 0.052, 0.28, 0.97)
	b.tone(0, 0.43, 0.43, 108, 44)
	b.tone(0, 0.89, 0.29, 146, 139)
	b.tone(0, 1.10, 0.13, 317)
	b.tone(0, 0.77, 0.14, 576)
	b.tone(0, 0.39, 0.10, 1360)
	b.tone(0.187, 0.27, 0.19, 221, 173)
	b.noise(0.187, 0.23, 0.24, 0.21)
	_bank.drop = b.wav()

	b = Buffer.new(0.63)
	for i in 4:
		b.noise(i * 0.11, 0.19 - 0.02 * i, 0.18 + (i % 2) * 0.08, 0.92, 0.016)
	b.noise(0.44, 0.15, 0.14, 0.96)
	_bank.paper = b.wav()

	b = Buffer.new(0.86)
	for time in [0.0, 0.285]:
		b.noise(time, 0.04, 0.24, 0.97)
		b.tone(time, 0.10, 0.17, 447, 392)
		b.tone(time, 0.52, 0.39, 994)
		b.tone(time, 0.27, 0.17, 1567)
		b.tone(time, 0.31, 0.12, 2841)
		b.tone(time, 0.14, 0.08, 4184)
	_bank.knock = b.wav()

	b = Buffer.new(0.76)
	b.tone(0, 0.62, 0.21, 142, 287, 0.097)
	b.noise(0.02, 0.69, 0.18, 0.59, 0.12)
	for time in [0.02, 0.18, 0.28, 0.36, 0.44, 0.55]:
		b.noise(time, 0.061, 0.37, 0.84)
		b.tone(time, 0.073, 0.18, 860, 410)
		b.tone(time, 0.125, 0.22, 322, 289)
	b.tone(0.56, 0.19, 0.34, 106)
	_bank.ratchet = b.wav()

	b = Buffer.new(1.12)
	b.tone(0, 0.18, 0.37, 217, 100)
	b.noise(0.031, 0.87, 0.29, 0.82, 0.092)
	for i in 21:
		var hz := _random.randf_range(514.0, 1724.0)
		b.tone(0.079 + i * 0.035, 0.06, 0.088, hz, hz * 1.73)
	for time in [0.64, 0.77, 0.95]:
		b.tone(time, 0.12, 0.19, 659, 334, 0.011)
		b.tone(time, 0.09, 0.14, 1318, 668, 0.012)
		b.noise(time, 0.11, 0.16, 0.53)
	_bank.water = b.wav()

	b = Buffer.new(0.37)
	b.noise(0, 0.12, 0.43, 0.91)
	b.tone(0, 0.29, 0.36, 455, 272)
	b.tone(0, 0.17, 0.27, 974, 904)
	b.tone(0.078, 0.225, 0.42, 157, 119)
	b.noise(0.078, 0.22, 0.32, 0.24)
	_bank.wedge = b.wav()

	b = Buffer.new(1.04)
	b.noise(0, 0.38, 0.14, 0.79, 0.055)
	b.chime(0.048, 659.25, 0.28)
	b.chime(0.195, 987.77, 0.22)
	_bank.claim = b.wav()

	b = Buffer.new(0.42)
	b.noise(0, 0.30, 0.27, 0.82, 0.04)
	b.tone(0.105, 0.24, 0.26, 246, 163)
	b.tone(0.105, 0.14, 0.17, 791)
	_bank.accept = b.wav()

	b = Buffer.new(1.19)
	b.chime(0.0, 493.88, 0.20)
	b.chime(0.12, 587.33, 0.19)
	b.chime(0.31, 739.99, 0.22)
	_bank.receipt = b.wav()

	b = Buffer.new(0.098)
	b.tone(0, 0.084, 0.15, 655, 563)
	b.noise(0, 0.051, 0.13, 0.74)
	_bank.click = b.wav()

	b = Buffer.new(0.24)
	b.noise(0.0, 0.18, 0.24, 0.24)
	b.tone(0.0, 0.16, 0.13, 127, 72)
	b.noise(0.055, 0.15, 0.086, 0.81, 0.026)
	_bank.step = b.wav()

	b = Buffer.new(0.87)
	b.tone(0.0, 0.16, 0.041, 2430, 3260, 0.037)
	b.tone(0.125, 0.22, 0.046, 3105, 1951, 0.025)
	b.tone(0.39, 0.21, 0.037, 2735, 3768, 0.066)
	b.tone(0.51, 0.25, 0.034, 3350, 2318, 0.039)
	_bank.bird = b.wav()
	# 同一只铜铃的槌击、铃壁高频和衰减尾音。
	b = Buffer.new(1.18)
	b.noise(0.0,0.064,0.38,0.83)
	b.tone(0.004,1.16,0.20,1269,1265)
	b.tone(0.002,0.43,0.11,2984,2970)
	b.tone(0.001,0.8,0.085,1721,1708)
	_bank.schoolbell=b.wav()
	# 开场前压低声音清嗓，两次呼气的间隔里留白。
	b = Buffer.new(0.72)
	for off in [0.0,0.245]:
		b.noise(off,0.29,0.28,0.23,0.035)
		b.tone(off+0.012,0.23,0.19,138,92,0.038)
		b.tone(off+0.027,0.14,0.12,269,217,0.041)
	_bank.clearing=b.wav()

	b = Buffer.new(6.0)
	b.breeze()
	_bank.breeze = b.wav(true)


class Buffer:
	var _samples := PackedFloat32Array()
	var _noise := RandomNumberGenerator.new()

	func _init(seconds: float) -> void:
		_samples.resize(roundi(seconds * RATE))
		_noise.seed = SEED + _samples.size()

	# 衰减振子。起音和收尾都过零，扫频时连续累积相位。
	func tone(at: float, length: float, gain: float, hz: float, end_hz := 0.0, attack := 0.002) -> void:
		var start := roundi(at * RATE)
		var frames := mini(roundi(length * RATE), _samples.size() - start)
		var phase := 0.0
		var slope := ((end_hz if end_hz > 0 else hz) - hz) / frames
		for i in frames:
			var env := minf(1.0, i / (attack * RATE)) * pow(1.0 - float(i) / frames, 3)
			_samples[start + i] += gain * env * sin(phase)
			phase += TAU * (hz + slope * i) / RATE

	func noise(at: float, length: float, gain: float, cutoff: float, attack := 0.002) -> void:
		var start := roundi(at * RATE)
		var frames := mini(roundi(length * RATE), _samples.size() - start)
		var low := 0.0
		var dc := 0.0
		for i in frames:
			low += cutoff * (_noise.randf_range(-1.0, 1.0) - low)
			dc += 0.065 * (low - dc)
			var env := minf(1.0, i / (attack * RATE)) * pow(1.0 - float(i) / frames, 2)
			_samples[start + i] += gain * env * (low - dc)

	func chime(at: float, hz: float, gain: float) -> void:
		tone(at, 0.83, gain, hz, hz * 0.999, 0.013)
		tone(at, 0.51, gain * 0.23, hz * 2.003)
		tone(at, 0.32, gain * 0.12, hz * 3.984)

	func meow() -> void:
		var phase := 0.0
		for i in _samples.size():
			var t := float(i) / RATE
			var rise := smoothstep(0.0, 0.127, t)
			var fall := smoothstep(0.19, 0.52, t)
			var hz := 495.0 + 255.0 * rise - 389.0 * fall + 13.0 * sin(40.0 * t)
			phase += TAU * hz / RATE
			var env := smoothstep(0.0, 0.061, t) * (1.0 - smoothstep(0.224, 0.514, t))
			var voice := sin(phase) + (0.61 - 0.29 * fall) * sin(phase * 2)
			voice += (0.43 - 0.4 * fall) * sin(phase * 3) + 0.15 * sin(phase * 4)
			_samples[i] = 0.214 * voice * env

	func breeze() -> void:
		var low := 0.0
		var dc := 0.0
		for i in _samples.size():
			var t := TAU * i / _samples.size()
			var white := _noise.randf_range(-1.0, 1.0)
			low += 0.046 * (white - low)
			dc += 0.016 * (low - dc)
			var leaves := 0.006 * (1.0 + 0.5 * sin(t * 3)) * white
			_samples[i] = (0.106 + 0.034 * cos(t * 2)) * (low - dc) + leaves

	func wav(loop := false) -> AudioStreamWAV:
		var pcm := PackedByteArray()
		pcm.resize(_samples.size() * 2)
		var maximum := 0.0
		for sample in _samples:
			maximum = maxf(maximum, absf(sample))
		var gain := 0.84 / maxf(0.84, maximum)
		for i in _samples.size():
			var fade := minf(1.0, mini(i, _samples.size() - i - 1) / 54.0)
			var sample := _samples[i] * fade * gain
			pcm.encode_s16(i * 2, roundi(32767.0 * sample))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = RATE
		stream.data = pcm
		if loop:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = _samples.size()
		return stream
