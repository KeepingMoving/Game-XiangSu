extends "res://wu_village/tests/test_local_life_route.gd"


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(18)
	await _pick(&"start")
	var caption := game.hud.overlay.find_child("BroadcastCaption", true, false) as Control
	_check(caption != null, "actual HUD has an independent broadcast")
	if caption != null:
		_check(caption.mouse_filter == Control.MOUSE_FILTER_IGNORE, "broadcast never grabs pointer input")
		var wind: AudioStreamWAV = game._sound.CLIPS[&"wind"]
		_check(wind.loop_mode == AudioStreamWAV.LOOP_FORWARD and wind.loop_end + 1 == roundi(7.2 * wind.mix_rate),
			"imported loop covers all 7.2 seconds")
		await _last_bus(caption)
		await _silent_incident(caption)
		await _deferred_broadcasts(caption)
	print("WU_VILLAGE AUDIO ROUTE: %d assertions, %d failures" % [checks, failures])
	game.queue_free()
	await _frames(12)
	if DisplayServer.get_name() != "headless":
		var audio_deadline := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < audio_deadline:
			await process_frame
	quit(1 if failures else 0)


func _last_bus(caption: Control) -> void:
	await _walk(Vector3(4.25, 0.0, 5.15))
	await _face_target(&"director")
	game.state.elapsed = Rules.LAST_CALL - 0.035
	await _frames(6)
	_check(caption.get("notice") == &"last_call" and caption.visible, "17:40 caption from actual clock")
	_check(game._sound.get("_running"), "walking owns active village audio")
	await _shot("01-last-call")
	await _interact()
	await _pick(&"accept_papers")
	_check(caption.get("notice") == &"last_call" and caption.visible, "ordinary task receipt does not cover current broadcast")
	game.state.elapsed = Rules.STATION_CLOSE - 0.035
	await _frames(6)
	_check(caption.get("notice") == &"station_stopped" and caption.visible, "18:00 notice replaces earlier last call")
	_check(caption.get("remaining") > 3.0, "caption survives long enough to read")
	await _shot("02-stop")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(8)
	var held_time: float = caption.get("remaining")
	await _frames(60)
	_check(not caption.visible and caption.get("remaining") == held_time, "pause hides and freezes broadcast")
	_check(not game._sound.get("_running"), "pause freezes village audio")
	await _pick(&"back")
	_check(caption.visible and game._sound.get("_running"), "valid resume restores mix and caption")
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(4)
	_check(not game._sound.get("_running"), "focus loss immediately suspends world audio")
	game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(4)
	await _pick(&"back")
	_check(game._sound.get("_running"), "explicit continue restores audio after focus")


func _silent_incident(caption: Control) -> void:
	await _frames(290)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(6)
	await _pick(&"settings")
	await _pick(&"mute")
	_check(AudioServer.is_bus_mute(0), "master mute")
	await _pick(&"pause_menu")
	await _pick(&"back")
	var anchor: Vector3 = game.world.targets[&"ancestor_scroll"]
	game.player.relocate(anchor + Vector3(0.0, 0.08, 1.65), 0.0)
	await _target(&"ancestor_scroll")
	await _pick(&"ancestor_scroll")
	_check(game.state.records.has(&"e05") and game._events.anomaly_seconds > 2.0, "actual anomaly still works muted")
	_check(caption.get("notice") == &"sky_changed" and caption.visible, "muted anomaly has separate broadcast")
	await _shot("03-muted-anomaly")
	game.state.elapsed = Rules.DEADLINE - 0.001
	await _frames(4)
	_check(game.mode == Game.Mode.ENDING and not caption.visible and caption.get("notice") == &"",
		"hard deadline clears caption and owns ending")
	_check(not game._sound.get("_running"), "ending stops world mix")
	await _pick(&"retry")
	_check(game._sound.get("_running") and not caption.visible and game.state.records.is_empty(),
		"restart only starts the new world mix and state")


func _deferred_broadcasts(caption: Control) -> void:
	game.state.add_attention(2)
	await _director()
	_check(game._pursuit_panel, "director panel still advances during pursuit")
	game.state.elapsed = Rules.LAST_CALL - 0.035
	await _frames(6)
	_check(caption.get("notice") == &"last_call" and caption.visible,
		"effective-clock broadcast stays readable over the exceptional pursuit panel")
	await _pick(&"surrender")
	game.state.add_attention(4)
	game.state.elapsed = Rules.STATION_CLOSE - 0.85
	await _frames(205)
	_check(game.mode == Game.Mode.ANCESTOR and not caption.visible, "meeting owns the reading pause")
	await _pick(&"ancestor_apologize")
	_check(caption.get("notice") == &"station_stopped" and caption.visible,
		"closure that crossed during ancestor priority is delivered upon resume")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(5)
	await _pick(&"ask_retry")
	await _pick(&"retry")
	game.state.add_attention(4)
	game.state.elapsed = Rules.STATION_CLOSE - 0.001
	await _frames(7)
	_check(caption.get("notice") == &"ancestor_pending" and caption.get("_deferred_clock") == &"station_stopped",
		"same-step closure waits before sounding and rendering")
	await _frames(188)
	await _pick(&"ancestor_apologize")
	_check(caption.get("notice") == &"station_stopped" and caption.visible,
		"same-step closure is still read after resolving ancestor")
