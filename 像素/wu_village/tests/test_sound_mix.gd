extends "res://wu_village/tests/test_local_life_route.gd"

var _capture := AudioEffectCapture.new()
var _preview_dir := ""


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run audio mixing verification with the Windows audio device and a game window.")
		quit(2)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--audio-shots="):
			_preview_dir = argument.trim_prefix("--audio-shots=")
	Engine.max_fps = 120
	_capture.buffer_length = 4.0
	var effect_index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, _capture)
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _wait_audio(0.35)
	await _pick(&"start")
	await _wait_audio(0.3)
	await _broadcast_mix()
	await _chicken_mix()
	await _pursuit_footsteps()
	game.queue_free()
	AudioServer.remove_bus_effect(0, effect_index)
	await _wait_audio(0.25)
	print("WU_VILLAGE MIX: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _broadcast_mix() -> void:
	var ambience: AudioStreamPlayer = game._sound.get_node("Environment")
	var pa: AudioStreamPlayer = game._sound.get_node("Broadcast")
	_check(ambience.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and ambience.playing,
		"daytime plays looping wind")
	_capture.clear_buffer()
	await _wait_audio(0.8)
	var ambient_peak := _clip("01-day-wind")
	_check(ambient_peak > 0.0005 and ambient_peak < 0.2, "actual audible low-level ambience")
	_capture.clear_buffer()
	game.state.elapsed = Rules.LAST_CALL - 0.025
	await _wait_audio(0.45)
	_check(ambience.volume_db < -25.5 and pa.stream == game._sound.CLIPS[&"broadcast"],
		"clock broadcasts on its own channel and ducks the actual wind")
	await _wait_audio(0.55)
	_check(_clip("02-last-call-bell") > ambient_peak * 1.5, "broadcast bell rises above the recorded ambience")
	await _wait_audio(1.55)
	_check(ambience.volume_db > -21.0, "wind smoothly recovers")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(5)
	await _pick(&"settings")
	for step in 4:
		await _pick(&"effect_volume")
	await _pick(&"pause_menu")
	await _pick(&"back")
	_check(game._profile.effect_volume == 0.0 and not AudioServer.is_bus_mute(0),
		"effect slider has independent zero while master remains audible")
	game.state.elapsed = Rules.STATION_CLOSE - 0.025
	await _wait_audio(0.65)
	_check(not pa.playing and game.hud.broadcast.visible and game.hud.broadcast.notice == &"station_stopped",
		"zero effects suppresses the PA but leaves the station subtitle")
	_check(ambience.playing and absf(ambience.volume_db + 27.0) < 0.8,
		"night wind remains playing at reduced level")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(5)
	await _pick(&"settings")
	await _pick(&"effect_volume")
	await _pick(&"pause_menu")
	await _pick(&"back")


func _chicken_mix() -> void:
	var anchor: Vector3 = game.world.targets[&"chicken"]
	game.player.relocate(anchor + Vector3(0.0, 0.08, 1.55), 0.0)
	await _target(&"chicken")
	_capture.clear_buffer()
	await _pick(&"chicken")
	await _wait_audio(0.13)
	var reaction: AudioStreamPlayer3D = game._sound.get_node("AnimalAndIncident")
	_check(reaction.global_position.is_equal_approx(game._events.warning_center)
		and reaction.stream == game._sound.CLIPS[&"hen_call"], "chicken warning comes from the warning ring")
	await _wait_audio(0.70)
	_check(reaction.stream == game._sound.CLIPS[&"impact"], "actual hit plays distinct impulse")
	await _wait_audio(0.60)
	_check(reaction.stream == game._sound.CLIPS[&"hen_call"], "aftermath has a short cluck")
	_check(_clip("03-chicken-warning-and-impact") > 0.006, "mixer recorded the chicken warning and impact")


func _pursuit_footsteps() -> void:
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(5)
	await _pick(&"ask_retry")
	await _pick(&"retry")
	_check(game.mode == Game.Mode.PLAYING and game.player.global_position.distance_to(game.world.start) < 0.5,
		"new run starts with a fresh world and audio")
	game.player.relocate(Vector3(-6.4, 0.08, -10.4), 0.0)
	await _frames(8)
	await _target(&"cane")
	await _pick(&"take_cane")
	_capture.clear_buffer()
	await _wait_audio(0.82)
	var foot: AudioStreamPlayer3D = game._sound.get_node("FarmerFootsteps")
	_check(game.farmer.rules.phase == Chase.Phase.CHASE and foot.stream == game._sound.CLIPS[&"foot"],
		"actual active chase starts the farmer sound")
	_check(foot.global_position.distance_to(game.farmer.global_position) < 1.7,
		"farmer footsteps follow the moving character")
	_check(_clip("04-cane-pursuit") > 0.0005, "mixer recorded the pursuit footsteps")
	var reaction: AudioStreamPlayer3D = game._sound.get_node("AnimalAndIncident")
	game._sound.spatial_cue(&"dog_bark", game.farmer.global_position)
	game._sound.reply_hen(game.farmer.global_position)
	game.farmer.global_position = game.player.global_position + Vector3(0.4, 0.0, 0.0)
	game.farmer.rules._contact = game.tuning.catch_seconds - 0.005
	await _frames(5)
	_check(game.mode == Game.Mode.CAPTURE, "same-world capture fixture")
	_check(not reaction.playing and not foot.playing and is_zero_approx(game._sound.get("_hen_left")),
		"capture disposes the old chase and incident audio")
	await _wait_audio(1.40)
	_check(game.mode == Game.Mode.PLAYING and not reaction.playing and not foot.playing,
		"return to office cannot resume stale positions or a queued cluck")


func _wait_audio(seconds: float) -> void:
	var deadline := Time.get_ticks_usec() + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < deadline:
		await process_frame


func _clip(name: String) -> float:
	var frame_count := _capture.get_frames_available()
	if frame_count == 0:
		_check(false, "mixer produced audio samples for " + name)
		return 0.0
	var frames := _capture.get_buffer(frame_count)
	var pcm := PackedByteArray()
	pcm.resize(frames.size() * 4)
	var peak := 0.0
	for index in frames.size():
		var sample := frames[index]
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		pcm.encode_s16(index * 4, roundi(clampf(sample.x, -1.0, 1.0) * 32767.0))
		pcm.encode_s16(index * 4 + 2, roundi(clampf(sample.y, -1.0, 1.0) * 32767.0))
	print("MIX %s frames=%d peak=%.4f" % [name, frames.size(), peak])
	if not _preview_dir.is_empty():
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = roundi(AudioServer.get_mix_rate())
		wav.stereo = true
		wav.data = pcm
		_check(wav.save_to_wav(_preview_dir.path_join(name + ".wav")) == OK, "saved live mix " + name)
	return peak
