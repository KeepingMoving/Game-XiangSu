extends SceneTree

const SOUND := "res://village/morning/feedback.gd"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(ResourceLoader.exists(SOUND), "Missing event audio source")
	if not _failures:
		var source: Script = load(SOUND)
		_check(source.can_instantiate(), "Cannot instantiate event audio")
		if source.can_instantiate():
			var sound: Node = source.new()
			root.add_child(sound)
			_check(_playing(sound).is_empty(), "Entering a scene must not hard-start a looping sound")
			await create_timer(0.86, true, false, true).timeout
			var beds: Array[AudioStreamWAV] = _playing(sound)
			_check(beds.size() == 1 and beds[0].loop_mode == AudioStreamWAV.LOOP_FORWARD, "Ambient loop")
			sound.call("play_events", ["item_acquired", "affinity_changed"])
			_check(_playing(sound).size() == beds.size(), "Secondary updates cannot play duplicate rewards")
			var effects: Dictionary = {}
			for event: String in ["reply", "draw", "pack", "place", "turn_in", "eat", "gift", "rummage"]:
				_stop_effects(sound)
				sound.call("play_events", [event, "item_acquired", "affinity_changed"])
				var active: Array[AudioStreamWAV] = _playing(sound)
				_check(active.size() == 2, "One effect for " + event)
				for stream: AudioStreamWAV in active:
					if not beds.has(stream):
						effects[event] = stream
						_check(_audible(stream), "Non-silent PCM16 effect with headroom for " + event)
			_check(effects.get("pack") != effects.get("place"), "Packing cloth must differ from metal landing")
			_stop_effects(sound)
			sound.call("step", false)
			_check(_playing(sound).size() == 2, "Footfall")
			sound.call("play_events", ["pack"])
			_check(_playing(sound).has(effects.get("pack")), "Steps must not replace or regenerate pack sound")
			var references: Array[WeakRef] = []
			for node: Node in sound.get_children():
				if node is AudioStreamPlayer and node.playing:
					references.append(weakref(node.get_stream_playback()))
			sound.free()
			# Dummy and hardware backends release pending playbacks on their next mixes.
			var deadline: int = Time.get_ticks_msec() + 500
			while _still_playing(references) and Time.get_ticks_msec() < deadline:
				await process_frame
			_check(not _still_playing(references), "Mix thread did not release playback after scene exit")
	if not _failures:
		print("PASS morning_feedback")
	quit(1 if _failures else 0)


func _still_playing(references: Array[WeakRef]) -> bool:
	for playback: WeakRef in references:
		if playback.get_ref() != null:
			return true
	return false


func _playing(sound: Node) -> Array[AudioStreamWAV]:
	var result: Array[AudioStreamWAV] = []
	for node: Node in sound.get_children():
		if node is AudioStreamPlayer and node.playing:
			result.append(node.stream)
	return result


func _stop_effects(sound: Node) -> void:
	for node: Node in sound.get_children():
		if node is AudioStreamPlayer and node.stream and node.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			node.stop()


func _audible(sample: AudioStreamWAV) -> bool:
	var pcm: PackedByteArray = sample.data
	var peak: int = 0
	for i: int in range(0, pcm.size(), 2):
		peak = maxi(peak, absi(pcm.decode_s16(i)))
	return peak > 300 and peak < 32700 and sample.get_length() > 0.05


func _check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL morning_feedback ", reason)
		_failures += 1
