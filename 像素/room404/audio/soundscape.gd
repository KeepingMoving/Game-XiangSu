extends Node
## Crossfades full loops independently of local Foley. Voices stay owned by this scene.
const FOLDER := "res://room404/audio/"
var _effects := {}
var _beds := {}
var _voices: Array[AudioStreamPlayer] = []
var _sources: Array[AudioStreamPlayer3D] = []
var _track := ""
var _cursor := 0
var _positional := 0
var _gain := 1.0
var _ambience := 1.0
var _tv := AudioStreamPlayer3D.new()
var _rain := AudioStreamPlayer.new()

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for key in "step1 step2 step3 jump land paper click door knock glass tap switch cabinet cough crt crack thud kick stamp fragments pulse coin flutter hum clock breath alarm sparkle".split(" "):
		var path := FOLDER+"fx/"+key+".wav"
		if ResourceLoader.exists(path):
			_effects[key] = load(path)
	for name_: String in ["night","audit","dawn"]:
		var path := FOLDER+name_+".ogg"
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			var file: AudioStreamOggVorbis = load(path)
			file.loop = true
			player.stream = file
			player.volume_db = -70
			add_child(player)
			_beds[name_] = player
	for i in 10:
		var voice := AudioStreamPlayer.new()
		_voices.append(voice)
		add_child(voice)
		var emitter := AudioStreamPlayer3D.new()
		_sources.append(emitter)
		add_child(emitter)
		emitter.unit_size = 2.3
		emitter.max_distance = 16.0
		emitter.max_db = -2.0
	add_child(_rain)
	add_child(_tv)
	_tv.position = Vector3(0.2,1.2,-3.0)
	for key in ["hum","crt"]:
		if not _effects.has(key):
			continue
		var loop: AudioStreamWAV = _effects[key]
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
		var player: Variant = _rain if key=="hum" else _tv
		player.stream = loop
		player.volume_db = -24
		player.play()

func _exit_tree() -> void:
	for child in get_children():
		child.stop()
	if not _rain.get_parent():
		_rain.free()
		_tv.free()

func update_mix(game: Variant, settings: Dictionary) -> void:
	if _voices.is_empty():
		return
	_gain = settings.sound
	_track = "dawn" if game.panel == "win" else ("audit" if game.boss or game.panel=="betrayal" else "night")
	_ambience = settings.music * (0.095 if game.panel in ["peek","hiding","fail"] or not game.power and not game.boss else 0.48)
	_rain.volume_linear = 0.48 * _gain
	_tv.volume_linear = (0.53 if 3 in game.events else 0.22) * _gain if game.power else 0.0
	if _gain <= 0:
		for voice in _voices:
			voice.stop()
		for emitter in _sources:
			emitter.stop()
	if _beds.has(_track) and not _beds[_track].playing:
		_beds[_track].play()

func _process(delta: float) -> void:
	for key in _beds:
		var player: AudioStreamPlayer = _beds[key]
		if player.playing:
			player.volume_linear = move_toward(player.volume_linear,_ambience if key == _track else 0.0, delta*0.49)
			if key != _track and player.volume_linear < 0.0001:
				player.stop()

func cue(key: String, db := -2.0, where := Vector3.INF) -> void:
	if not _effects.has(key) or _gain == 0:
		return
	var voice: Variant
	if where.is_finite():
		_positional = (_positional+1) % _sources.size()
		voice = _sources[_positional]
		voice.global_position = where
	else:
		_cursor = (_cursor+1) % _voices.size()
		voice = _voices[_cursor]
	voice.stream = _effects[key]
	voice.volume_linear = db_to_linear(db) * _gain
	voice.pitch_scale = randf_range(.94,1.06)
	voice.play()
