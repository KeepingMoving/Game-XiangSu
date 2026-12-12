extends SceneTree

const SCRIPT := "res://wu_village/audio/soundscape.gd"
const NAMES := [
	"spring", "cat", "drop", "paper", "knock", "ratchet", "water", "wedge",
	"claim", "accept", "receipt", "click", "step", "bird", "breeze"
]
var failures := 0


func _initialize() -> void:
	_test.call_deferred()


func _check(valid: bool, label: String) -> void:
	if not valid:
		failures += 1
		push_error(label)


func _test() -> void:
	if not ResourceLoader.exists(SCRIPT):
		print("FAIL no village soundscape")
		quit(1)
		return
	print("audio backend ", AudioServer.get_driver_name())
	var started := Time.get_ticks_msec()
	var scene = load(SCRIPT).new()
	root.add_child(scene)
	print("Soundscape setup ms: ", Time.get_ticks_msec() - started)
	var unique := {}
	for id in NAMES:
		var wav: AudioStreamWAV = scene.get_cue(id)
		if wav == null:
			_check(false, "missing " + id)
			continue
		var pcm := wav.data
		var checksum := hash(pcm)
		_check(not unique.has(checksum), "duplicated waveform " + id)
		unique[checksum] = true
		_check(wav.format == AudioStreamWAV.FORMAT_16_BITS and wav.mix_rate >= 16000, id + " format")
		_check(pcm.size() > 400 and pcm.size() % 2 == 0, id + " length")
		var peak := 0.0
		var energy := 0.0
		var dc := 0.0
		var limited := 0
		for i in range(0, pcm.size(), 2):
			var s := float(pcm.decode_s16(i)) / 32768.0
			peak = maxf(peak, absf(s))
			if absf(s) >= 0.8799:
				limited += 1
			dc += s
			energy += s * s
		var rms := sqrt(2.0 * energy / pcm.size())
		_check(limited <= 1, "%s hit limiter %d times" % [id, limited])
		_check(peak < 0.95 and rms > 0.001 and rms < 0.24, id + " silence or clipping")
		_check(absf(dc * 2.0 / pcm.size()) < 0.003, id + " DC bias")
		_check(abs(pcm.decode_s16(0)) < 8 and abs(pcm.decode_s16(pcm.size() - 2)) < 8, id + " boundary click")
		_check((wav.loop_mode == AudioStreamWAV.LOOP_FORWARD) == (id == "breeze"), id + " wrong loop")
		print("%s %.3fs peak %.4f rms %.4f" % [id, wav.get_length(), peak, rms])
	var bowl: AudioStreamWAV = scene.get_cue("knock")
	var samples := bowl.data
	var hits := 0
	var loud := false
	for i in range(0, samples.size() - 440, 440):
		var level := 0.0
		for j in range(i, i + 440, 2):
			level = maxf(level, absf(float(samples.decode_s16(j)) / 32768.0))
		if level > 0.16 and not loud:
			hits += 1
			loud = true
		elif level < 0.07:
			loud = false
	_check(hits == 2, "bowl must ring twice, heard %d" % hits)
	scene.play_cue("cat")
	_check(scene.get_cue("unknown") == null, "unknown cue fell through")
	var silent := AudioServer.get_driver_name() == "Dummy" and Engine.get_write_movie_path().is_empty()
	var active := 0
	var routed := 0
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			if child.playing:
				active += 1
			if child.stream == scene.get_cue("cat") or child.stream == scene.get_cue("breeze"):
				routed += 1
	_check(routed == 2, "cat cue and wind must use separate players")
	_check(active == (0 if silent else 2), "unexpected playback count %d" % active)
	scene.free()
	if not silent:
		# 有声后端在下一次混音更新后才释放 WAV 播放实例。
		await create_timer(1.0).timeout
	if failures == 0:
		print("PASS soundscape waveforms and levels")
	quit(0 if failures == 0 else 1)
