extends RefCounted

## Short mono PCM cues. Generated once per cue and reusable in native and Web builds.
static var clips: Dictionary = {}


static func play(host: Node, cue: String, gain_db: float = -12.0) -> void:
	if not host.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if not clips.has(cue):
		clips[cue] = _generate(cue)
	var player := AudioStreamPlayer.new()
	player.stream = clips[cue]
	player.volume_db = gain_db
	host.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func _generate(cue: String) -> AudioStreamWAV:
	var length := 0.16
	var freq := 370.0
	var sweep := -190.0
	var grit := 0.1
	match cue:
		"shot":
			length = 0.24
			freq = 185.0
			sweep = -144.0
			grit = 0.62
		"slash":
			freq = 290.0
			grit = 0.77
		"impact":
			freq = 530.0
			sweep = -330.0
		"reload":
			length = 0.1
			freq = 690.0
			grit = 0.2
		"relic":
			length = 0.55
			freq = 240.0
			sweep = 410.0
			grit = 0.28
		"hurt":
			length = 0.26
			freq = 92.0
			sweep = -41.0
		"dash":
			freq = 140.0
			grit = 0.86
		"scrape":
			length = 0.37
			freq = 480.0
			sweep = 165.0
			grit = 0.45
		"step":
			length = 0.075
			freq = 92.0
			grit = 0.46
		"warning":
			length = 0.5
			freq = 186.0
			sweep = 66.0
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 16000
	var count := int(stream.mix_rate * length)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in count:
		var t := float(i) / count
		phase += TAU * (freq + t * sweep) / stream.mix_rate
		var envelope := minf(1.0, t * 38.0) * pow(1.0 - t, 2.4)
		var value := sin(phase) * (1.0 - grit) + rng.randf_range(-1.0, 1.0) * grit
		samples.encode_s16(i * 2, roundi(25000.0 * envelope * value))
	stream.data = samples
	return stream
