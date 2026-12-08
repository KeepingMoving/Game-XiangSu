extends Node3D

const CLIPS := {
	&"wind": preload("res://wu_village/audio/village_wind.wav"),
	&"bird": preload("res://wu_village/audio/distant_bird.wav"),
	&"dog_bark": preload("res://wu_village/audio/dog_bark.wav"),
	&"hen_call": preload("res://wu_village/audio/hen_call.wav"),
	&"impact": preload("res://wu_village/audio/impact.wav"),
	&"rope_warp": preload("res://wu_village/audio/rope_warp.wav"),
	&"sky_waver": preload("res://wu_village/audio/sky_waver.wav"),
	&"broadcast": preload("res://wu_village/audio/pa_chime.wav"),
	&"tally": preload("res://wu_village/audio/tally.wav"),
	&"foot": preload("res://wu_village/audio/gravel_step.wav"),
}
const Tuning = preload("res://wu_village/session/village_tuning.gd")

var _tuning: Tuning
var _ui: AudioStreamPlayer
var _accents: AudioStreamPlayer
var _pa: AudioStreamPlayer
var _foot: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _farmer_foot: AudioStreamPlayer3D
var _reaction: AudioStreamPlayer3D
var _nature: AudioStreamPlayer3D
var _effect_gains: Dictionary[Node, float] = {}
var _ui_cues: Dictionary[StringName, AudioStreamWAV] = {}
var _world_channels: Array[Node] = []

var _step_distance := 0.0
var _farmer_distance := 0.0
var _bird_at := Vector3.ZERO
var _dog_at := Vector3.ZERO
var _nature_left := 7.0
var _next_bird := true
var _duck_left := 0.0
var _hen_left := 0.0
var _hen_at := Vector3.ZERO
var _volume := 1.0
var _running := false
var _night := false


func build(values: Tuning, bird_at: Vector3, dog_at: Vector3) -> void:
	_tuning = values
	_bird_at = bird_at
	_dog_at = dog_at
	if DisplayServer.get_name() == "headless":
		return
	_ui = _new_channel("Ui", -12.0)
	_accents = _new_channel("Accents", -12.0)
	_pa = _new_channel("Broadcast", -11.0)
	_foot = _new_channel("TouristFootsteps", -18.0)
	_farmer_foot = _new_spatial("FarmerFootsteps", -13.0, 20.0)
	_reaction = _new_spatial("AnimalAndIncident", -9.0, 24.0)
	_ambience = _new_channel("Environment", _tuning.world_ambience_db, false)
	_nature = _new_spatial("DistantAnimals", -23.0, 20.0, false)
	_world_channels.assign([_accents, _pa, _foot, _farmer_foot, _reaction, _ambience, _nature])
	_ambience.stream = CLIPS[&"wind"]
	_ui_cues[&"tap"] = _tone(0.11, 510.0, 1.42, 0.05, 11)
	_ui_cues[&"good"] = _tone(0.33, 388.0, 1.72, 0.04, 12)
	_ui_cues[&"alarm"] = _tone(0.41, 906.0, 0.64, 0.12, 13)
	_ui_cues[&"stamp"] = _tone(0.23, 113.0, 0.68, 0.45, 14)


func _new_channel(label: String, level: float, effect := true) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	player.volume_db = level
	add_child(player)
	if effect:
		_effect_gains[player] = level
	return player


func _new_spatial(label: String, level: float, distance: float, effect := true) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = label
	player.volume_db = level
	player.unit_size = 3.0
	player.max_distance = distance
	add_child(player)
	if effect:
		_effect_gains[player] = level
	return player


func set_effect_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)
	var level := linear_to_db(maxf(_volume, 0.001))
	for source: Node in _effect_gains:
		source.set("volume_db", _effect_gains[source] + level)
		if is_zero_approx(_volume):
			source.call("stop")
	if is_zero_approx(_volume):
		_hen_left = 0.0


func set_world_running(value: bool) -> void:
	if _running == value:
		return
	_running = value
	if not _ambience:
		return
	if _running and not _ambience.playing:
		_ambience.play()
	for channel: Node in _world_channels:
		channel.set("stream_paused", not _running)


func set_night(value: bool) -> void:
	_night = value


func reset_world() -> void:
	_running = false
	_night = false
	_step_distance = 0.0
	_farmer_distance = 0.0
	_nature_left = 7.0
	_next_bird = true
	_duck_left = 0.0
	_hen_left = 0.0
	for channel: Node in get_children():
		channel.call("stop")
		channel.set("stream_paused", false)
	if _ambience:
		_ambience.volume_db = _tuning.world_ambience_db


func stop_ui() -> void:
	if _ui:
		_ui.stop()


func cue(id: StringName) -> void:
	if not _ui or is_zero_approx(_volume):
		return
	match id:
		&"broadcast":
			_play(_pa, CLIPS[id])
			_pa.stream_paused = not _running
			_duck(1.8)
		&"sky_waver", &"rope_warp", &"tally":
			_play(_accents, CLIPS[id])
			_accents.stream_paused = not _running
			_duck(0.95)
		_:
			_play(_ui, _ui_cues[id])


func spatial_cue(id: StringName, at: Vector3) -> void:
	if not _reaction or not _running or is_zero_approx(_volume):
		return
	_play_at(_reaction, CLIPS[id], at)
	_duck(0.9)


func cancel_incident_sounds() -> void:
	_hen_left = 0.0
	_farmer_distance = 0.0
	if _reaction:
		_reaction.stop()
		_farmer_foot.stop()


func reply_hen(at: Vector3) -> void:
	if not _reaction or not _running or is_zero_approx(_volume):
		return
	_hen_left = 0.22
	_hen_at = at


func step(delta: float, speed: float, grounded: bool) -> void:
	if not grounded or speed < 0.5:
		_step_distance = 0.13
		return
	if not _foot or not _running or is_zero_approx(_volume):
		return
	_step_distance += delta * speed
	if _step_distance >= 1.65:
		_step_distance -= 1.65
		_play(_foot, CLIPS[&"foot"])


func farmer_step(delta: float, at: Vector3, speed: float, chasing: bool) -> void:
	if not chasing or speed < 0.6:
		_farmer_distance = 0.0
		if not chasing and _farmer_foot and _farmer_foot.playing:
			_farmer_foot.stop()
		return
	if not _farmer_foot or not _running or is_zero_approx(_volume):
		return
	_farmer_distance += delta * speed
	if _farmer_distance >= 1.38:
		_farmer_distance -= 1.38
		_farmer_foot.pitch_scale = 0.79
		_play_at(_farmer_foot, CLIPS[&"foot"], at)


func _duck(seconds: float) -> void:
	_duck_left = maxf(_duck_left, seconds)


func _process(delta: float) -> void:
	if not _running or not _ambience:
		return
	_duck_left = maxf(_duck_left - delta, 0.0)
	var quiet := _duck_left > 0.0
	var target_db := _tuning.world_ambience_db - (_tuning.night_ambience_drop_db if _night else 0.0) \
		- (_tuning.incident_ambience_drop_db if quiet else 0.0)
	_ambience.volume_db = move_toward(_ambience.volume_db, target_db, delta * (58.0 if quiet else 16.0))
	if _hen_left > 0.0:
		_hen_left = maxf(0.0, _hen_left - delta)
		if is_zero_approx(_hen_left):
			_play_at(_reaction, CLIPS[&"hen_call"], _hen_at)
	_nature_left -= delta
	if _nature_left <= 0.0 and not quiet:
		_nature_left = 21.0 if _night else 13.0
		if _next_bird and not _night:
			_play_at(_nature, CLIPS[&"bird"], _bird_at)
		else:
			_play_at(_nature, CLIPS[&"dog_bark"], _dog_at)
		_next_bird = not _next_bird


func _play(player: AudioStreamPlayer, clip: AudioStream) -> void:
	player.stream = clip
	player.play()


func _play_at(player: AudioStreamPlayer3D, clip: AudioStream, at: Vector3) -> void:
	player.global_position = at
	player.stream = clip
	player.play()


func _exit_tree() -> void:
	for channel: Node in get_children():
		channel.call("stop")
		channel.set("stream", null)


func _tone(seconds: float, frequency: float, slide: float, noise: float, seed: int) -> AudioStreamWAV:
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
