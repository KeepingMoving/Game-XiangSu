extends "res://wu_village/tests/test_boot_route.gd"

const DURATION := 30.0
const SAMPLE_SIZE := Vector2i(1920, 1080)
var result := {}
var intervals := PackedFloat64Array()
var draws := PackedInt32Array()
var max_memory := 0.0
var last_frame := 0
var capture_chase := false
var sampled_ms := 0.0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Street frame sampling requires a graphics window")
		quit(1)
		return
	if "--unobtrusive" in OS.get_cmdline_user_args():
		root.unfocusable = true
		root.borderless = true
		root.position = DisplayServer.screen_get_usable_rect().end - Vector2i(8, 8)
		process_frame.connect(_release_pointer)
	# Windows can resize a moved window when its monitor uses a different DPI.
	await _frames(12)
	root.size = SAMPLE_SIZE
	await _frames(12)
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	game = (load(entry) as PackedScene).instantiate()
	root.add_child(game)
	await _frames(20)
	await _click(0)
	game.player.relocate(Vector3(8.85, 0.04, -4.60), -0.25)
	await _frames(120)
	var pixels := root.get_texture().get_image().get_size()
	print("STREET_SAMPLE_SETUP window=", DisplayServer.window_get_size(), " framebuffer=", pixels,
		" tree_window=", root.size, " mode=", game.mode)
	if pixels != SAMPLE_SIZE:
		printerr("Expected 1920×1080 framebuffer, got ", pixels)
		quit(1)
		return
	RenderingServer.frame_post_draw.connect(_take_frame)
	var start := Time.get_ticks_msec()
	while sampled_ms < DURATION * 1000 and Time.get_ticks_msec() - start < 90000:
		await physics_frame
		var phase := float(Time.get_ticks_msec() - start) / 2900.0
		var yaw := -0.25 + 0.58 * sin(phase)
		game.player.turn(Vector2(game.player.yaw - yaw, 0))
	_finish_sample("street")
	if "--whole-village" in OS.get_cmdline_user_args():
		await _tour_landmarks()
	capture_chase = true
	# Build each chase through the existing confirmation; sample only active pursuit.
	var timeout := Time.get_ticks_msec() + 180000
	while sampled_ms < DURATION * 1000 and Time.get_ticks_msec() < timeout:
		game._start()
		game.player.relocate(Vector3(-6.4, 0.04, -10.4), 0)
		await _frames(6)
		await _face_target(&"cane")
		await _interact()
		await _click(0)
		_check(game.state.heat == 2, "entered chase through the cane interaction")
		if game.state.heat != 2:
			break
		_face(Vector3(1.5, 0, -5.0))
		_key(KEY_W, true)
		await _frames(85)
		_key(KEY_W, false)
		while game.state.heat == 2 and game.mode == Game.Mode.PLAYING and sampled_ms < DURATION * 1000 and Time.get_ticks_msec() < timeout:
			await physics_frame
	RenderingServer.frame_post_draw.disconnect(_take_frame)
	_finish_sample("chase")
	result["viewport"] = str(root.size)
	result["render_pixels"] = str(pixels)
	result["vsync_mode"] = DisplayServer.window_get_vsync_mode()
	result["renderer"] = RenderingServer.get_current_rendering_method()
	result["device"] = RenderingServer.get_video_adapter_name()
	result["engine"] = Engine.get_version_info().string
	print("STREET_PERFORMANCE ", JSON.stringify(result))
	game.free()
	quit(1 if failures else 0)


func _tour_landmarks() -> void:
	var views := [Vector4(4, 0.04, 11.5, -1.40), Vector4(-4.3, 0.04, -9.45, 0.84),
		Vector4(-14.1, 0.04, 3.47, 1.91), Vector4(10.48, 0.04, -19.8, 0.04),
		Vector4(13.46, 0.04, -4.9, -0.52), Vector4(0.4, 0.04, 8.5, -0.82)]
	game._start()
	var limit := Time.get_ticks_msec() + 90000
	for i in views.size():
		var pose: Vector4 = views[i]
		game.player.relocate(Vector3(pose.x, pose.y, pose.z), pose.w)
		var until_ms := DURATION * 1000.0 * (i + 1) / views.size()
		while sampled_ms < until_ms and Time.get_ticks_msec() < limit:
			await physics_frame
			var yaw := pose.w + sin(sampled_ms * 0.0009) * 0.43
			game.player.turn(Vector2(game.player.yaw - yaw, 0))
	_finish_sample("village")


func _release_pointer() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# A benchmark window can receive a desktop deactivation while another
	# app is in use. Resume simulation without bringing the window forward.
	if is_instance_valid(game) and not game._focused:
		game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		if game.mode == Game.Mode.PAUSE:
			game._back()


func _take_frame() -> void:
	var now := Time.get_ticks_usec()
	if game.mode != Game.Mode.PLAYING or (capture_chase and game.farmer.rules.phase != Chase.Phase.CHASE):
		last_frame = 0
		return
	if last_frame > 0:
		var dt := (now - last_frame) / 1000.0
		intervals.append(dt)
		sampled_ms += dt
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		max_memory = maxf(max_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
	last_frame = now


func _finish_sample(label: String) -> void:
	var elapsed := sampled_ms
	_check(elapsed >= DURATION * 1000 and intervals.size() > 0, label + " representative real-time sample")
	if not intervals.is_empty():
		intervals.sort()
		draws.sort()
		result[label] = {"frames": intervals.size(), "seconds": elapsed / 1000.0,
			"p50_ms": intervals[intervals.size() / 2], "p95_ms": intervals[int(intervals.size() * 0.95)],
			"p99_ms": intervals[int(intervals.size() * 0.99)],
			"mean_fps": 1000.0 * intervals.size() / elapsed, "draws_p50": draws[draws.size() / 2],
			"static_memory_peak_mib": max_memory / 1048576.0}
	intervals.clear()
	draws.clear()
	last_frame = 0
	max_memory = 0.0
	sampled_ms = 0.0
