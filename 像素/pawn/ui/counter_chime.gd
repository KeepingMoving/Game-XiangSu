extends AudioStreamPlayer

const SAMPLE_RATE := 22050
var _sounds: Dictionary = {}

func _ready() -> void:
	volume_db = -10
	for pair: Array in [["take",[523,784]],["seal",[392,523,659,784]],["hurt",[165,130]],["bell",[1047,1568]],["lamp",[330,494]],["rock",[147,131]],["return",[523,659,784,1047]]]:
		_sounds[pair[0]] = _make_tone(pair[1])

func ring(cue: String) -> void:
	stop()
	stream = _sounds.get(cue)
	if stream != null:
		play()

func _exit_tree() -> void:
	stop()
	stream = null
	_sounds.clear()

func _make_tone(notes: Array) -> AudioStreamWAV:
	var step := 0.085
	var tail := 0.25
	var duration := step * (notes.size() - 1) + tail
	var frames := int(duration * SAMPLE_RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in frames:
		var t := float(i)/SAMPLE_RATE
		var value := 0.0
		for j in notes.size():
			var age := t - step * j
			if age >= 0 and age < tail:
				var hz := float(notes[j])
				var envelope := minf(age * 170, 1.0) * exp(-16.0 * age) * minf((tail-age)*100, 1.0)
				value += (sin(TAU * hz * age) + 0.22 * sin(TAU * hz * 2.01 * age)) * envelope
		bytes.encode_s16(i * 2, int(clampf(value * 0.27, -0.95, 0.95) * 32767))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = SAMPLE_RATE
	sound.data = bytes
	return sound
