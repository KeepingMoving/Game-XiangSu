extends AudioStreamPlayer
## Monophonic cast channel. Filenames give the speaker and the unique line id.
signal spoken(key: String)
const DIR := "res://room404/audio/voices/"
const HZ := 50
var actor := ""
var levels := PackedFloat32Array()
var _bank := {}
var _gain := .85

func _ready() -> void:
	finished.connect(_clear)
	for file in ResourceLoader.list_directory(DIR):
		if not file.ends_with(".wav"):
			continue
		var names := file.get_basename().split("-",false,1)
		if names.size()!=2 or _bank.has(names[1]):
			push_error("Invalid voice id " + file)
			continue
		var wav: AudioStreamWAV = load(DIR+file)
		if not wav or wav.stereo or wav.format!=AudioStreamWAV.FORMAT_16_BITS or wav.loop_mode!=AudioStreamWAV.LOOP_DISABLED:
			push_error("Expected non-looping mono PCM16 " + file)
			continue
		_bank[names[1]] = {"actor":names[0],"sample":wav,"levels":_envelope(wav)}
	set_gain(_gain)

# Compute each mouth curve once, before the user starts playing. Downsample
# the energy only, never the sound. This keeps movie and mobile poses alike.
func _envelope(wav: AudioStreamWAV) -> PackedFloat32Array:
	var pcm := wav.data
	var step := 2*roundi(float(wav.mix_rate)/HZ)
	var curve := PackedFloat32Array()
	for start in range(0,pcm.size(),step):
		var sum := 0.
		var count := 0
		for k in range(start,mini(pcm.size(),start+step),16):
			var amplitude := pcm.decode_s16(k)/32768.
			sum += amplitude*amplitude
			count += 1
		var level := sqrt(sum/maxi(count,1))
		curve.append(smoothstep(.009,.158,level))
	curve.append(0.)
	return curve

func set_gain(value: float) -> void:
	_gain = clampf(value,0.,1.)
	volume_linear = _gain
	if _gain<=0.:
		cut()

func say(key: String) -> void:
	if _gain<=0. or stream_paused:
		return
	if not _bank.has(key):
		push_error("Unknown voice " + key)
		return
	cut()
	var entry: Dictionary = _bank[key]
	actor = entry.actor
	levels = entry.levels
	stream = entry.sample
	play()
	spoken.emit(key)

func openness() -> float:
	if actor.is_empty() or stream_paused:
		return 0.
	var position := maxf(0.,get_playback_position())*HZ
	var frame := floori(position)
	if frame+1>=levels.size():
		return 0.
	return lerpf(levels[frame],levels[frame+1],position-frame)

func _clear() -> void:
	actor = ""
	levels = PackedFloat32Array()

func cut() -> void:
	if not actor.is_empty() or playing:
		stop()
	_clear()
	stream=null

func _exit_tree()->void:
	cut()
	_bank.clear()
