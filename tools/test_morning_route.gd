extends Node
## QA-only autoload for an isolated copy. Sends input, never writes gameplay state.
## override.cfg [autoload] PlayRoute="absolute/path/to/test_morning_route.gd"
## Environment MORNING_QA_DIR must point at a writable external directory.

var game: Node
var output := OS.get_environment("MORNING_QA_DIR")
var mode := OS.get_environment("MORNING_QA_MODE")
var video := DisplayServer.get_name() != "headless"
var bench := mode == "bench"
var safe := mode == "safe"
var skip_bin := mode == "skip"
var start_us := 0
var last_us := 0
var sample := -1
var rows: Array[PackedFloat64Array] = []
var failed := false
var forward_held := false
var log_file: FileAccess
var viewport_rid: RID

func _ready() -> void:
	if output.is_empty() or Engine.is_editor_hint():
		set_process(false)
		return
	log_file = FileAccess.open(output.path_join("route.log"), FileAccess.WRITE)
	await frames(12)
	game = get_tree().current_scene
	viewport_rid = get_viewport().get_viewport_rid()
	trace("start_ms=%d resolution=%s gpu=%s vsync=%s" % [Time.get_ticks_msec(),
		get_window().size, RenderingServer.get_video_adapter_name(), DisplayServer.window_get_vsync_mode()])
	if not require(game != null and game.scene_file_path == "res://village/morning.tscn", "main scene"):
		return
	for name in ["quests", "items", "abilities", "morning", "trash_bins", "npcs"]:
		var path: String = "res://data/" + name + ".json"
		if not require(JSON.parse_string(FileAccess.get_file_as_string(path)) != null, path):
			return
		trace(name + " " + FileAccess.get_sha256(path))
	if bench:
		get_window().unfocusable = true
		RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
		await get_tree().create_timer(30.0).timeout
		start_us = Time.get_ticks_usec()
		last_us = start_us
		sample = 0
	await route()

func trace(message: String) -> void:
	print(message)
	log_file.store_line(message)
	log_file.flush()

func require(ok: bool, label: String) -> bool:
	if not ok and not failed:
		failed = true
		trace("FAIL " + label)
		if game:
			trace(str([game.player.position,game.player.pivot.rotation,game.inactive,game.focus,game.hud.page,game.state]))
		get_tree().quit(1)
	return ok

func _process(_delta: float) -> void:
	if is_instance_valid(game) and game.inactive:
		# Keep a background benchmark independent of the operator's desktop focus.
		trace("QA focus returned at %d ms" % Time.get_ticks_msec())
		game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		if game.hud.page == "pause":
			key(KEY_ESCAPE,true)
			key(KEY_ESCAPE,false)
		if forward_held:
			key(KEY_W,true)
	if sample < 0:
		return
	var now := Time.get_ticks_usec()
	var window := int((now - start_us) / 60000000.0)
	if window < 3:
		rows.append(PackedFloat64Array([window, (now-last_us)/1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid),
			RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid),
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.MEMORY_STATIC_MAX)]))
	last_us = now
	sample = window

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func key(code: Key, down: bool) -> void:
	if code == KEY_W:
		forward_held = down
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(5)

func click_answer() -> void:
	var pos: Vector2 = get_viewport().get_final_transform() * game.hud.buttons[1].get_global_rect().get_center()
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await frames(5)

func planar() -> Vector2:
	return Vector2(game.player.position.x, game.player.position.z)

func face(x: float, z: float, pitch: float = -0.21) -> void:
	for i in 3:
		steer(x,z,pitch)
		await frames(2)

func steer(x: float, z: float, pitch: float) -> void:
	var to := Vector2(x,z) - planar()
	var yaw := atan2(-to.x,-to.y)
	var ev := InputEventMouseMotion.new()
	ev.screen_relative = Vector2(wrapf(game.player.pivot.rotation.y-yaw,-PI,PI),
		game.player.arm.rotation.x-pitch) / game.player.sensitivity
	ev.relative = ev.screen_relative
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func walk(x: float, z: float) -> void:
	var point := Vector2(x,z)
	await face(x,z)
	key(KEY_W, true)
	var count := 0
	var timeout := int(120 + planar().distance_to(point) * 13)
	while planar().distance_to(point) > 0.51:
		await frames(1)
		count += 1
		if count % 5 == 0:
			steer(x,z,-0.21)
		if count % 240 == 0:
			trace(str([planar(),game.player.pivot.rotation.y,game.inactive,game.hud.page]))
		if count > timeout:
			require(false,"walk to "+str(point))
			return
	key(KEY_W, false)
	await frames(14)
	trace("reached "+str(planar())+" "+str(game.focus))

func shot(label: String) -> void:
	trace(label+" step="+game.state.step+" target="+game.focus+" page="+game.hud.page)
	if not video or bench:
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	require(image.save_png(output.path_join(label+".png")) == OK, "capture")

func wait_until(seconds: float) -> void:
	if bench:
		while Time.get_ticks_usec() < start_us + int(seconds * 1000000):
			await get_tree().process_frame

func route() -> void:
	if not require(game.state.affinity == 10 and game.state.reputation == 0 and planar().y > 209, "fresh start"):
		return
	if game.hud.page == "pause":
		await tap(KEY_ESCAPE)
	if bench:
		# Mouse motion during the thirty-second warm-up may have turned the camera.
		await face(0, 32, -0.16)
	await shot("01-gate")
	key(KEY_W,true)
	await frames(24)
	if not require(planar().y < 209.0, "first W"):
		return
	key(KEY_SHIFT,true)
	await tap(KEY_SPACE)
	await frames(250)
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await frames(120)
	if not require(game.player.stamina >= 0.99 and game.player.velocity.length() < 0.1, "stop and recover"):
		return
	await walk(0,32)
	await shot("02-square")
	await wait_until(57)
	await walk(10,-3.6)
	await face(10,-6)
	await tap(KEY_E)
	if not require(game.hud.page == "talk","dialogue"):
		return
	await shot("03-talk")
	await wait_until(69)
	if skip_bin:
		await tap(KEY_3)
	else:
		await click_answer()
	await frames(16)
	await tap(KEY_SPACE)
	if not require(game.state.affinity == (11 if skip_bin else 15),"reply"):
		return
	await walk(2.2,4.5)
	await face(0,5)
	await shot("04-draw")
	await tap(KEY_E)
	if not require(game.state.step == "pack","draw"):
		return
	await wait_until(78)
	await walk(10,-1.5)
	await walk(14,-7)
	await face(14,-10)
	await shot("05-coil")
	await tap(KEY_Q)
	if not require(game.state.step == "place","pack"):
		return
	await walk(11,-3.5)
	await face(8,-6)
	await shot("06-bag")
	await wait_until(92)
	await walk(8,-5.5)
	await face(10,-6)
	await tap(KEY_Q)
	await shot("07-return")
	await wait_until(103)
	await tap(KEY_E)
	if not require(game.hud.page == "award" and game.state.affinity == (31 if skip_bin else 35),"hand in"):
		return
	await shot("08-award")
	if skip_bin:
		await tap(KEY_2)
		await finish()
		return
	await wait_until(115)
	await tap(KEY_1)
	await frames(20)
	await tap(KEY_1)
	if not require(game.state.affinity == 47,"gift"):
		return
	await walk(18,18)
	await walk(21,28)
	await walk(24,28)
	await face(24,26,-0.275)
	if not require(game.focus == "bin","bin aim"):
		return
	await wait_until(140)
	key(KEY_E,true)
	await frames(41)
	key(KEY_E,false)
	await frames(6)
	if not require(game.state.bin == "untouched" and game.hud.progress == 0.0, "cancel"):
		return
	var config: Dictionary = game.data.tuning
	var half: float = config.patrol_pause+config.patrol_turn
	var phase: float = half if safe else 0.0
	var timeout := 1200
	while game.patrol.elapsed < game.patrol.WALK_TIME or fposmod(game.patrol.elapsed-game.patrol.WALK_TIME-phase,half*2.0) > 0.32:
		await frames(1)
		timeout -= 1
		if not require(timeout>0,"patrol"):
			return
	key(KEY_E,true)
	await frames(32)
	await shot("09-watch")
	await frames(48)
	key(KEY_E,false)
	await frames(4)
	await shot("10-bin")
	if not require(game.state.bin == ("safe" if safe else "caught") and game.state.affinity == (47 if safe else 32),"witness"):
		return
	await wait_until(157)
	if not safe:
		await tap(KEY_SPACE)
	await walk(21,26)
	await walk(22,20)
	await face(24,18)
	await tap(KEY_E)
	await tap(KEY_1)
	if not require(game.state.affinity == (62 if safe else 47) and game.state.reputation == (30 if safe else 25), "steel gift"):
		return
	await tap(KEY_TAB)
	await tap(KEY_2)
	await finish()

func finish() -> void:
	await frames(16)
	if not require(game.hud.page == "summary" and (not skip_bin or game.state.bin == "untouched"), "summary"):
		return
	await shot("11-summary")
	await wait_until(174)
	var before := Time.get_ticks_msec()
	await tap(KEY_1)
	await frames(6)
	game = get_tree().current_scene
	if not require(game.state.step == "reply" and game.state.affinity == 10 and game.state.items.is_empty() and planar().y > 209, "replay"):
		return
	trace("restart check ms (13 physics ticks included) "+str(Time.get_ticks_msec()-before))
	await shot("12-replay")
	await wait_until(181)
	if bench:
		var file := FileAccess.open(output.path_join("frames.csv"),FileAccess.WRITE)
		file.store_line("window,frame_ms,cpu_ms,gpu_ms,physics_ms,calls,static_bytes")
		for row in rows:
			file.store_line(",".join(Array(row).map(func(x): return str(x))))
		file.close()
	trace("PASS "+mode)
	await tap(KEY_ESCAPE)
	await tap(KEY_3)
