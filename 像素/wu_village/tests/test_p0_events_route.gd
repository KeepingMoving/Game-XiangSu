extends "res://wu_village/tests/test_local_life_route.gd"

var _test_profile_path := ""


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	if _test_profile_path.is_empty():
		_test_profile_path = "user://p0_route_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	game.profile_path = _test_profile_path
	root.add_child(game)
	if not _shots.is_empty():
		RenderingServer.frame_post_draw.connect(_sample_frame)
	await _frames(20)
	await _pick(&"start")
	_check(game.mode == Game.Mode.PLAYING, "M3 start at normal entry")
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	await _frames(5)
	await _pick(&"guide_tasks")
	await _pick(&"guide_records")
	await _pick(&"back")
	_check(game.mode == Game.Mode.PLAYING and game._profile.rules.size() == 7, "seven rules and guide navigation")
	await _incidents()
	await _capture_priority()
	await _ancestor()
	await _resident()
	if not _shots.is_empty():
		RenderingServer.frame_post_draw.disconnect(_sample_frame)
		_print_samples()
	await _reload(scene)
	print("WU_VILLAGE P0 ROUTES: %d assertions, %d failures" % [checks, failures])
	game.queue_free()
	await _frames(8)
	quit(1 if failures else 0)


func _incidents() -> void:
	await _walk(Vector3(2.1, 0, 5.2))
	await _walk(Vector3(2.1, 0, -5.6))
	await _walk(Vector3(13.35, 0, -5.6))
	await _walk(Vector3(13.35, 0, -8.95))
	await _walk(game.world.targets[&"red_rope"] + Vector3(-1.68, 0, -1.02))
	await _face_target(&"red_rope")
	_check(game.target == &"red_rope", "plaza rope is visible from paths")
	await _interact()
	_check(game._inline_rope and game.mode == Game.Mode.PLAYING, "rope opens inline while remaining in play")
	var prior := game.state.elapsed
	var prior_position := game.player.position
	await _shot("01-plaza-rope")
	_key(KEY_A, true)
	await _frames(10)
	_key(KEY_A, false)
	_check(game.state.elapsed > prior and game.player.position.distance_to(prior_position) > 0.1, "inline rope keeps clock and movement")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(3)
	_check(not game._inline_rope and not game.state.records.has(&"e04"), "cancel rope without consequence")
	await _face_target(&"red_rope")
	await _interact()
	await _interact()
	_check(game.state.records.has(&"e04") and game.player.position.distance_to(
		game.world.event_anchors[&"rope_arrival"]) < 0.45, "rope confirms once with safe placement")
	await _walk(game.world.targets[&"chicken"] + Vector3(-1.86, 0, -0.94))
	await _target(&"chicken")
	await _pick(&"chicken")
	_check(game._events.has_warning() and game.mode == Game.Mode.PLAYING, "chicken charges visibly without stealing control")
	await _shot("02-chicken-warning")
	_key(KEY_SHIFT, true)
	_key(KEY_S, true)
	await _frames(65)
	_key(KEY_S, false)
	_key(KEY_SHIFT, false)
	_check(game.state.records.has(&"e06") and not game._events.has_warning(), "chicken resolves after a dodge")
	_check(game.farmer.rules.phase != Chase.Phase.IDLE, "two ordinary incidents start the actual pursuit")
	await _fixture(&"ancestor_scroll", Vector3(0.0, 0.08, 1.65))
	await _target(&"ancestor_scroll")
	var clock := game.state.elapsed
	await _pick(&"ancestor_scroll")
	_check(game.state.records.has(&"e05") and game._events.anomaly_seconds > 2.0, "plaque triggers abnormal lighting")
	_check(game.state.elapsed - clock < 0.2, "plaque leaves effective clock unchanged")
	await _shot("03-temple-anomaly")
	await _frames(290)
	_check(is_zero_approx(game._events.anomaly_seconds), "light returns after three effective seconds")
	await _restart_from_pause()
	game.state.elapsed = Rules.STATION_CLOSE + 72.0
	game.player.relocate(Vector3(0.0, 0.08, 14.7), PI)
	_key(KEY_W, true)
	await _frames(30)
	_key(KEY_W, false)
	_check(game.state.records.has(&"e09") and game.player.position.z < 14.4, "walk into night boundary and fold safely")
	await _shot("04-night-road")
	await _restart_from_pause()


func _capture_priority() -> void:
	game.state.elapsed = Rules.STATION_CLOSE
	game.state.apply(&"take_cane")
	game.player.relocate(Vector3(0.0, 0.08, 15.68), PI)
	game.farmer.global_position = Vector3(0.0, 0.08, 15.10)
	game.farmer.start_chase(game.player.global_position)
	game.farmer.rules._contact = game.tuning.catch_seconds - 0.005
	await _frames(3)
	_check(game.mode == Game.Mode.CAPTURE and not game.state.records.has(&"e09"),
		"same-frame capture takes priority over night boundary")
	await _frames(95)
	await _restart_from_pause()


func _restart_from_pause() -> void:
	if game.mode == Game.Mode.CAPTURE:
		await _frames(90)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(4)
	await _pick(&"ask_retry")
	await _pick(&"retry")


func _ancestor() -> void:
	await _fixture(&"dog", Vector3(1.85, 0.08, -1.2))
	await _face_target(&"dog")
	await _frames(100)
	_check(not game.state.records.has(&"e03"), "dahuang gaze has not resolved at warning threshold")
	game.player.turn(Vector2(-1.1, 0.0))
	await _frames(70)
	_check(not game.state.records.has(&"e03"), "looking away cancels gaze")
	await _face_target(&"dog")
	await _frames(177)
	_check(game.state.records.has(&"e03") and game._events.has_warning(), "continuous gaze starts physical pulse")
	await _shot("05-dahuang-warning")
	await _frames(52)
	_check(not game._events.has_warning(), "dog pulse resolved")
	await _fixture(&"cane", Vector3(1.8, 0.08, 0.0))
	await _target(&"cane")
	await _pick(&"take_cane")
	_check(game.state.heat == 3 and game.state.debt == 200, "gaze plus theft yields three stars (got heat %s, debt %s)" % [game.state.heat, game.state.debt])
	await _fixture(&"red_rope", Vector3(-1.05, 0.08, 1.2))
	await _frames(64)
	_check(game.state.records.has(&"e08"), "third star dog appears once")
	await _target(&"red_rope")
	await _interact()
	await _frames(195)
	_check(game.mode == Game.Mode.ANCESTOR and not game._events.has_warning(), "fourth star replaces dog and opens ancestor choices")
	await _shot("06-ancestor-meeting")
	var held_clock := game.state.elapsed
	await _frames(110)
	_check(game.state.elapsed == held_clock, "reading ancestor options pauses effective time")
	await _pick(&"ancestor_apologize")
	_check(game.mode == Game.Mode.PLAYING and game.state.heat == 0 and game.state.debt == 200, "ancestor apology leaves debt")
	game.state.add_attention(4)
	await _frames(195)
	await _pick(&"ancestor_refuse")
	_check(game.state.reason == &"ancestor_refused" and game.mode == Game.Mode.ENDING, "refusal reaches END-02")
	await _pick(&"retry")
	_check(game.state.records.is_empty() and game.state.debt == 0, "retry clears per-run events")


func _resident() -> void:
	await _director()
	await _pick(&"accept_papers")
	await _to_shop()
	await _pick(&"deliver")
	await _target(&"shop")
	await _pick(&"accept_cargo")
	await _walk(Vector3(5.85, 0, -6.24))
	await _target(&"cargo_a")
	await _walk(Vector3(9.7, 0, -6.10))
	await _walk(Vector3(11.1, 0, -5.92))
	await _target(&"cargo_b")
	await _walk(Vector3(7.2, 0, -7.15))
	await _target(&"shop")
	await _pick(&"deliver_cargo")
	await _target(&"shop")
	await _pick(&"menu_shop")
	await _pick(&"view_sausage")
	await _pick(&"buy_sausage")
	await _walk(Vector3(2.4, 0, -6.0))
	var dog_approach := game.world.dog_at + Vector3(0.25, 0, -1.18)
	var crossroad := Vector3(2.1, 0, dog_approach.z)
	await _walk(crossroad)
	await _walk(dog_approach)
	await _target(&"dog")
	await _pick(&"feed_dog")
	await _walk(crossroad)
	await _walk(Vector3(2.8, 0, 5.5))
	await _director()
	await _pick(&"resident_application")
	await _pick(&"apply_resident")
	_check(game.state.reason == &"resident" and game.state.good_deeds.size() == 3, "full three-deed route submits END-03")
	await _shot("07-new-resident")


func _reload(scene: PackedScene) -> void:
	await _pick(&"retry")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(4)
	await _pick(&"settings")
	await _pick(&"volume")
	await _pick(&"sensitivity")
	await _pick(&"motion")
	var expected_volume := game._profile.volume
	var expected_sensitivity := game._profile.sensitivity
	var expected_motion := game._profile.reduced_motion

	game.queue_free()
	await _frames(12)
	game = scene.instantiate()
	if _test_profile_path.is_empty():
		_test_profile_path = "user://p0_route_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	game.profile_path = _test_profile_path
	root.add_child(game)
	await _frames(20)
	_check(game.mode == Game.Mode.TITLE and game.state.records.is_empty(), "fresh instance at normal title, no resumed run")
	_check(game._profile.volume == expected_volume and game._profile.sensitivity == expected_sensitivity
		and game._profile.reduced_motion == expected_motion, "fresh scene loads changed preferences")
	_check(game._profile.endings.has(&"end02") and game._profile.endings.has(&"end03")
		and game._profile.incidents.has(&"e10"), "fresh scene loads endings and incidents")
	await _pick(&"archive")
	await _shot("08-archive")
	await _pick(&"title_back")
	if game._resolved_profile_path() == _test_profile_path:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(_test_profile_path + suffix):
				DirAccess.remove_absolute(_test_profile_path + suffix)


func _fixture(id: StringName, offset: Vector3) -> void:
	game.player.relocate(game.world.targets[id] + offset, 0.0)
	await _face_target(id)
