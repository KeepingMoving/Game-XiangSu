extends Node
## Only completed rule events trigger cues. The PCM recipes below are the editable
## sources; samples are cached across rounds. All playback belongs to this scene.

const RATE := 22050
const WIND_RATE := 8000
const ACTIONS := [&"reply", &"draw", &"pack", &"place", &"turn_in", &"gift", &"eat", &"rummage"]

@export_range(-40.0, 0.0) var effects_db: float = -8.0
@export_range(-50.0, 0.0) var atmosphere_db: float = -20.0

static var _samples: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _step: AudioStreamPlayer
var _bird: AudioStreamPlayer
var _pause_between_calls: Timer
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	if _samples.is_empty():
		_bake_samples()
	for i: int in range(3):
		_voices.append(_player("Cue%d" % i, effects_db))
	_step = _player("Footfall", effects_db - 9.0)
	_step.stream = _samples.step
	_bird = _player("Swallow", atmosphere_db)
	_bird.stream = _samples.bird
	# Hold the breeze until the entrance is visible, then fade in below footsteps.
	# Binding the tween to this node cancels the delayed start on scene change.
	var breeze: AudioStreamPlayer = _player("Leaves", atmosphere_db - 36.0)
	breeze.stream = _samples.wind
	var fade := create_tween()
	fade.tween_interval(0.6)
	fade.tween_callback(breeze.play)
	fade.tween_property(breeze, "volume_db", atmosphere_db, 1.2)
	_pause_between_calls = Timer.new()
	_pause_between_calls.one_shot = true
	add_child(_pause_between_calls)
	_pause_between_calls.timeout.connect(_bird_call)
	_pause_between_calls.start(3.4)


func _player(key: String, level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = key
	player.volume_db = level
	add_child(player)
	return player


func play_events(events: Array) -> void:
	for event: Variant in events:
		if event not in ACTIONS:
			continue
		var voice: AudioStreamPlayer = _voices[_next]
		_next = (_next + 1) % _voices.size()
		voice.stream = _samples[event]
		voice.play()


func step(fast: bool) -> void:
	if _step.playing:
		return
	_step.pitch_scale = _random.randf_range(0.94, 1.06) * (1.17 if fast else 1.0)
	_step.play()


func _bird_call() -> void:
	_bird.pitch_scale = _random.randf_range(0.88, 1.14)
	_bird.play()
	_pause_between_calls.start(_random.randf_range(9.0, 18.0))


static func _bake_samples() -> void:
	# Tuned wood, cloth, yard sounds and an inharmonic steel impact.
	_samples.reply = _chime([392.0], 0.06, 0.21)
	_samples.draw = _chime([587.33, 783.99, 1174.66], 0.095, 0.42)
	_samples.turn_in = _chime([392.0, 523.25, 659.26, 783.99], 0.104, 0.62)
	_samples.gift = _chime([659.26, 987.77], 0.074, 0.4)
	_samples.step = _texture(&"step", 0.125)
	_samples.pack = _texture(&"pack", 0.46)
	_samples.eat = _texture(&"eat", 0.33)
	_samples.rummage = _texture(&"rummage", 0.50)
	_samples.place = _impact()
	_samples.bird = _chirp()
	_samples.wind = _wind()


static func _chime(notes: Array[float], offset: float, decay: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(ceili((decay + offset * (notes.size() - 1)) * RATE))
	for n: int in range(notes.size()):
		var start: int = floori(n * offset * RATE)
		for i: int in range(int(decay * RATE)):
			var t: float = float(i) / RATE
			var phase: float = TAU * notes[n] * t
			var attack: float = minf(1.0, t * 220.0)
			var body: float = sin(phase) + 0.31 * sin(phase * 2.011) + 0.11 * sin(phase * 3.06)
			samples[start + i] += body * exp(-6.0 * t / decay) * attack * 0.38
	return _encode(samples)


static func _texture(kind: StringName, length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(length * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 614
	var low: float = 0
	var middle: float = 0
	for i: int in range(samples.size()):
		var t: float = float(i) / RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		low += 0.065 * (noise - low)
		middle += 0.57 * (noise - middle)
		var dry: float = middle - low
		match kind:
			&"step":
				samples[i] = (0.48 * sin(TAU * (136.0 - t * 347.0) * t) + 0.44 * dry) * exp(-37.0 * t)
			&"pack":
				# A zipper-like sweep, followed by a taut fabric snap.
				var rub: float = sin(PI * minf(t / 0.35, 1.0))
				var snap: float = exp(-43.0 * maxf(0.0, t - 0.292)) if t >= 0.292 else 0.0
				samples[i] = (dry * 0.46 + low * 0.8) * rub * (0.7 + 0.3 * sin(187.0 * t))
				samples[i] += (sin(TAU * (186.0 + 394.0 * t) * t) * 0.26 + dry * 0.45) * snap
			&"eat":
				var bite: float = fmod(t, 0.165)
				samples[i] = (0.58 * dry + 0.25 * sin(1250.0 * bite)) * exp(-36.0 * bite)
			&"rummage":
				var clack: float = fmod(t, 0.25)
				var lid: float = sin(TAU * (248.0 if t < 0.25 else 175.0) * clack)
				samples[i] = 0.31 * dry * sin(PI * t / length) + (lid * 0.31 + dry * 0.35) * exp(-23.0 * clack)
	return _encode(samples)


static func _impact() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(RATE)
	for i: int in range(samples.size()):
		var t: float = float(i) / RATE
		var p: float = TAU * t
		var thud: float = 0.51 * sin(p * 78.0 + 5.0 * (1.0 - exp(-80.0 * t))) * exp(-12.0 * t)
		var ring: float = 0.29 * sin(p * 238.0) + 0.16 * sin(p * 421.0) + 0.08 * sin(p * 827.0)
		var click: float = 0.22 * sin(p * 1363.0) * exp(-76.0 * t)
		samples[i] = thud + click + ring * exp(-5.7 * t)
	return _encode(samples)


static func _chirp() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(0.64 * RATE))
	var phase: float = 0
	for i: int in range(samples.size()):
		var t: float = float(i) / RATE
		var local: float = fmod(t, 0.215) / 0.147
		if local < 1.0:
			var pitch: float = 1630.0 + 795.0 * sin(PI * local) + 110.0 * sin(t * 32.0)
			phase += TAU * pitch / RATE
			samples[i] = 0.35 * sin(phase) * sin(PI * local) * (1.0 - t)
	return _encode(samples)


static func _wind() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(7 * WIND_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 772
	var gust: float = 0
	var slow: float = 0
	for i: int in range(samples.size()):
		var t: float = float(i) / samples.size()
		gust += 0.16 * (rng.randf_range(-1.0, 1.0) - gust)
		slow += 0.05 * (gust - slow)
		var swell: float = 0.45 + 0.11 * sin(TAU * 2.0 * t) + 0.17 * sin(TAU * 3.0 * t)
		samples[i] = (gust - slow) * swell * smoothstep(0.0, 0.04, minf(t, 1.0 - t))
	return _encode(samples, WIND_RATE, true)


static func _encode(samples: PackedFloat32Array, rate: int = RATE, looped: bool = false) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var edge: float = minf(1.0, mini(i, samples.size() - i - 1) / 36.0)
		pcm.encode_s16(i * 2, roundi(clampf(samples[i] * edge, -0.94, 0.94) * 32767.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = rate
	sample.data = pcm
	if looped:
		sample.loop_begin = 0
		sample.loop_end = samples.size()
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return sample
