extends Node

var _ui: AudioStreamPlayer
var _foot: AudioStreamPlayer
var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _step_elapsed := 0.0
var _volume := 1.0


func build() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_ui = AudioStreamPlayer.new()
	_ui.volume_db = -12.0
	add_child(_ui)
	_foot = AudioStreamPlayer.new()
	_foot.volume_db = -18.0
	add_child(_foot)
	_streams[&"tap"] = _sound(0.12, 510.0, 1.42, 0.05, 11)
	_streams[&"good"] = _sound(0.33, 388.0, 1.72, 0.04, 12)
	_streams[&"alarm"] = _sound(0.41, 906.0, 0.64, 0.12, 13)
	_streams[&"stamp"] = _sound(0.23, 113.0, 0.68, 0.45, 14)
	_streams[&"foot"] = _sound(0.112, 80.0, 0.74, 0.51, 15)


func set_effect_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)
	if not _ui:
		return
	var db := linear_to_db(maxf(_volume, 0.001))
	_ui.volume_db = -12.0 + db
	_foot.volume_db = -18.0 + db
	if is_zero_approx(_volume):
		_ui.stop()
		_foot.stop()


func cue(id: StringName) -> void:
	if not _ui or is_zero_approx(_volume):
		return
	_ui.stream = _streams[id]
	_ui.play()


func step(delta: float, speed: float, grounded: bool) -> void:
	if not _foot or is_zero_approx(_volume):
		return
	if not grounded or speed < 0.5:
		_step_elapsed = 0.13
		return
	_step_elapsed += delta * speed
	if _step_elapsed > 1.65:
		_step_elapsed = 0.0
		_foot.stream = _streams[&"foot"]
		_foot.play()


func _exit_tree() -> void:
	for channel: AudioStreamPlayer in [_ui, _foot]:
		if is_instance_valid(channel):
			channel.stop()
			channel.stream = null


func _sound(seconds: float, frequency: float, slide: float, noise: float, seed: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var length := floori(seconds * wav.mix_rate)
	data.resize(length * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var phase := 0.0
	for sample in length:
		var ratio := float(sample) / float(length)
		phase += TAU * lerpf(frequency, frequency * slide, ratio) / wav.mix_rate
		var envelope := minf(ratio * 90.0, 1.0) * pow(1.0 - ratio, 2.8)
		var layer := sin(phase) * 0.67 + sin(phase * 2.04) * 0.14 + rng.randf_range(-noise, noise)
		data.encode_s16(sample * 2, roundi(clampf(layer * envelope, -1.0, 1.0) * 23000.0))
	wav.data = data
	return wav
