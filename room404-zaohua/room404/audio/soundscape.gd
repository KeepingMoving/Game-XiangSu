extends Node
## All streams are owned by the scene. The intro and game share the same short
## sounds but only the voices started by the intro are cut on a skip.
const FOLDER := "res://room404/audio/"
const Voice := preload("res://room404/audio/reaction_voice.gd")
const VOICES := 10
const INTRO_MUSIC := 0.26
const INTRO_ROOM := 0.23
const SPEECH_ATTACK := 0.05
const SPEECH_RELEASE := 0.30
const SPEECH_FX := 0.40
const SPEECH_ALERT := 0.63
const ALERTS := ["alarm", "breath", "knock", "heavy"]
const ACCENTS := ["keys", "unlock", "sign", "stamp", "kick", "shatter", "tear", "whisper"]

var _legacy_layers:=true
var _effects := {}
var _beds := {}
var _voices: Array[AudioStreamPlayer] = []
var _sources: Array[AudioStreamPlayer3D] = []
var _active := {}
var _track := ""
var _cursor := 0
var _positional := 0
var _gain := 1.0
var _ambience := 0.0
var _screen_gain := 0.0
var _room_gain := 1.0
var _room_duck := 0.0
var _duck := 1.0
var _intro := false
var _paused := false
var _tv := AudioStreamPlayer3D.new()
var _rain := AudioStreamPlayer.new()
var speech := Voice.new()


func _ready() -> void:
	add_child(speech)
	speech.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	if DisplayServer.get_name() != "headless":
		_load_streams()


func _attach(player: Variant) -> void:
	# Web samples skip effects and submixes. Use the same bus graph everywhere.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(player)


func _load_streams() -> void:
	for file: String in ResourceLoader.list_directory(FOLDER + "fx"):
		if file.ends_with(".wav"):
			var source:=FOLDER+"fx/"+file
			_effects[file.get_basename()]=load(source) if _legacy_layers else null
	for key: String in ["night", "audit", "dawn", "betrayal"]:
		var path := FOLDER + key + ".ogg"
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			var music: AudioStreamOggVorbis = load(path)
			music.loop = true
			player.stream = music
			player.volume_db = -70
			_attach(player)
			_beds[key] = player
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		_voices.append(voice)
		_attach(voice)
		voice.finished.connect(_retire.bind(voice))
		var emitter := AudioStreamPlayer3D.new()
		_sources.append(emitter)
		_attach(emitter)
		emitter.finished.connect(_retire.bind(emitter))
		emitter.max_distance = 28.0
		emitter.attenuation_filter_cutoff_hz = 7800
		emitter.attenuation_filter_db = -8.0
		emitter.panning_strength = 0.88
	_attach(_rain)
	_attach(_tv)
	_tv.position = Vector3(0.2, 1.2, -3.0)
	_tv.unit_size = 2.25
	_tv.max_distance = 12.0
	_tv.panning_strength = 0.80
	if not _legacy_layers:return
	for key in ["hum", "crt"]:
		if not _effects.has(key):
			continue
		var loop: AudioStreamWAV = _effects[key]
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		var player: Variant = _rain if key == "hum" else _tv
		player.stream = loop
		player.volume_db = -70
		player.play()
		player.stream_paused = _paused


func _exit_tree() -> void:
	_active.clear()
	for child in get_children():
		child.stop()
	if not _rain.get_parent():
		_rain.free()
		_tv.free()


func _retire(voice: Node) -> void:
	if not voice.get("playing"):
		_active.erase(voice)
		voice.set("stream",null)


func _stop(voice: Variant) -> void:
	voice.stop()
	voice.stream_paused = false
	voice.stream = null
	_active.erase(voice)


func set_intro(active: bool) -> void:
	if _intro == active:
		return
	stop_speech()
	_intro = active
	_duck = 1.0
	if not active:
		for voice: Variant in _active.keys():
			if _active[voice].intro:
				_stop(voice)


func pause_effects(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	speech.halted=paused
	speech.stream_paused = paused
	_rain.stream_paused = paused
	_tv.stream_paused = paused
	for voice: Variant in _active:
		voice.stream_paused = paused


func _level(voice: Variant, linear: float) -> void:
	voice.volume_linear = linear
	# Keep the effects slider effective even with a source next to the listener.
	if voice is AudioStreamPlayer3D:
		voice.max_db = minf(-2.0, linear_to_db(maxf(linear, 0.00001)))


func _room_level() -> void:
	var level := _gain * _room_gain * lerpf(1.0, SPEECH_FX, _room_duck)
	_rain.volume_linear = 0.46 * level
	_level(_tv, _screen_gain * level)


func _effect_level(voice: Variant, entry: Dictionary) -> void:
	var floor_gain := SPEECH_ALERT if entry.key in ALERTS else SPEECH_FX
	_level(voice, entry.level * _gain * lerpf(1.0, floor_gain, entry.duck))


func _duck_effects(delta: float, speaking: bool) -> void:
	var target := 1.0 if speaking else 0.0
	var step := delta / (SPEECH_ATTACK if speaking else SPEECH_RELEASE)
	if _room_duck != target:
		_room_duck = move_toward(_room_duck, target, step)
		_room_level()
	for voice: Variant in _active:
		var entry: Dictionary = _active[voice]
		if entry.duck != target:
			entry.duck = move_toward(entry.duck, target, step)
			_effect_level(voice, entry)


func update_mix(game: Variant, settings: Dictionary) -> void:
	speech.set_gain(settings.voice)
	if _voices.is_empty():
		return
	_gain = clampf(settings.sound, 0.0, 1.0)
	_track = "dawn" if game.panel == "win" else ("audit" if game.boss or game.panel == "betrayal" else "night")
	var quiet: bool = game.panel in ["peek", "hiding", "fail"] or not game.power and not game.boss
	_ambience = clampf(settings.music, 0.0, 1.0) * (0.095 if quiet else 0.48)
	_screen_gain = (0.48 if 3 in game.events else 0.21) if game.power else 0.0
	_room_level()
	for voice: Variant in _active.keys():
		var entry: Dictionary = _active[voice]
		var left_cabinet: bool = entry.key == "breath" and game.panel != "hiding"
		var all_clear: bool = entry.key == "alarm" and (game.timer <= 0 or game.panel == "hiding")
		if _gain <= 0.0 or (not entry.intro and (left_cabinet or all_clear)):
			_stop(voice)
		else:
			_effect_level(voice, entry)
	if _beds.has(_track) and not _beds[_track].playing:
		_beds[_track].play()


func _process(delta: float) -> void:
	if _voices.is_empty():
		return
	var room_target := INTRO_ROOM if _intro else 1.0
	if not is_equal_approx(_room_gain, room_target):
		_room_gain = move_toward(_room_gain, room_target, delta * (6.0 if _intro else 2.4))
		_room_level()
	var speaking := not speech.actor.is_empty()
	if not _paused:
		_duck_effects(delta, speaking)
	var speech_gain := .46 if speaking and not _paused else 1.
	var music_target := _ambience * (INTRO_MUSIC if _intro else minf(_duck,speech_gain))
	_duck = move_toward(_duck, 1.0, delta * 1.25)
	for key in _beds:
		var player: AudioStreamPlayer = _beds[key]
		if player.playing:
			var to := music_target if key == _track else 0.0
			var speed := 3.8 if to < player.volume_linear and (_intro or _duck < 1.0 or speech_gain < 1.) else 0.58
			player.volume_linear = move_toward(player.volume_linear, to, delta * speed)
			if key != _track and player.volume_linear < 0.0001:
				player.stop()


func say(key: String) -> void:
	if not _paused:
		speech.cut()
		speech.say(key)


func stop_speech() -> void:
	speech.cut()


func _legacy_take(key:String)->AudioStreamWAV:
	if _effects[key]==null:_effects[key]=load(FOLDER+"fx/"+key+".wav")
	return _effects[key]

func cue(key: String, db := -2.0, where := Vector3.INF, pitch := 0.0) -> void:
	if _paused or _gain <= 0.0 or not _effects.has(key):
		return
	# The five-second hiding timer ticks more often than a full breath.
	if key == "breath":
		for entry: Dictionary in _active.values():
			if entry.key == key:
				return
	_start_take(key,_legacy_take(key),db,where,pitch)


func _available(pool:Array,cursor:int)->int:
	# Idle first. When saturated, replace the quietest expendable cue.
	var best:=posmod(cursor+1,pool.size())
	var min_gain:=100.
	for offset:int in pool.size():
		var i:=posmod(cursor+1+offset,pool.size())
		if not _active.has(pool[i]) or not pool[i].playing:return i
		var entry:Dictionary=_active[pool[i]]
		if entry.level<min_gain and entry.scope not in ["gesture","threat","pulse"]:
			min_gain=entry.level
			best=i
	return best


func _start_take(key:String, clip:AudioStreamWAV, db:float, where:Vector3, pitch:float,
		reserved:Variant=null, bus:String="Master", scope:String="") -> void:
	var voice:Variant = reserved
	if reserved:
		if where.is_finite():voice.global_position=where
	elif where.is_finite():
		_positional = _available(_sources,_positional)
		voice = _sources[_positional]
		voice.global_position = where
		voice.unit_size = 6.2 if _intro else 2.9
	else:
		_cursor = _available(_voices,_cursor)
		voice = _voices[_cursor]
	if _active.has(voice):
		_stop(voice)
	if key in ACCENTS:
		_duck = 0.52
	# A new transient can start under the very first syllable. Only sounds
	# already playing need a fade down from their previous level.
	var duck := _room_duck if speech.actor.is_empty() else 1.0
	var entry := {"intro":_intro, "key":key, "level":db_to_linear(db), "duck":duck,"scope":scope,"bus":bus}
	_active[voice] = entry
	voice.bus = bus
	voice.stream = clip
	_effect_level(voice, entry)
	voice.pitch_scale = pitch if pitch>0 else (1.0 if _intro else randf_range(0.95, 1.05))
	voice.play()
