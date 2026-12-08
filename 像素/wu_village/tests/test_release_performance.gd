extends "res://wu_village/tests/test_local_life_route.gd"

const VillageMap = preload("res://wu_village/world/village_map.gd")
const RESOLUTION := Vector2i(1920, 1080)
const MINIMUM_SAMPLE_USEC := 30_000_000
const CASE_TIMEOUT_USEC := 180_000_000
const VALIDATION_FRAMES := 480
const WARMUP_TICKS := 60
const MOVING_SPEED := 0.5
const CASES: Array[StringName] = [&"exploration", &"pursuit", &"warning_pulse", &"night"]
const WALK_POINTS: Array[Vector3] = [Vector3(0.1, 0.0, -10.2), Vector3(0.1, 0.0, 5.2)]
const CANE_OFFSET := Vector3(0.4, 0.08, 1.8)
const CHICKEN_OFFSET := Vector3(-1.86, 0.08, -0.94)
const CONDITIONS := {
	&"exploration": "Daylight, no incident or pursuit, WASD movement on the central road.",
	&"pursuit": "Repeated E01 sugarcane confirmations from the field approach, normal farmer spawn and tuning. Counts Chase phase with a moving farmer in the camera frustum.",
	&"warning_pulse": "Repeated E06 chicken challenges from the plaza approach. Counts the visible native wind-up ring and release pulse, using normal durations.",
	&"night": "Full night set by the session clock, no incident or pursuit, WASD movement on the central road.",
}

var _case_id: StringName = &""
var _case_start_usec := 0
var _prior_usec := 0
var _prior_condition: StringName = &""
var _sample_usec := 0
var _frame_ms := PackedFloat64Array()
var _draw_calls := PackedFloat64Array()
var _coverage_frames: Dictionary[StringName, int] = {}
var _coverage_usec: Dictionary[StringName, int] = {}
var _episodes_or_waypoints := 0
var _reports: Array[Dictionary] = []
var _scenario_validation := false
var _output_path := ""
var _warmup_seconds := 0.0
var _render_size := Vector2i.ZERO


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			_output_path = argument.trim_prefix("--output=")
			_check(_output_path.is_absolute_path() and DirAccess.dir_exists_absolute(_output_path.get_base_dir()),
				"Use an absolute performance output path whose parent directory exists.")
		elif argument == "--validate-scenarios":
			_scenario_validation = true
		elif argument.begins_with("--profile-path=") or argument == "--touch-preview":
			_check(false, "Run the performance harness with isolated default desktop preferences.")
	if _scenario_validation:
		_check(DisplayServer.get_name() == "headless" and _output_path.is_empty(),
			"Scenario validation requires headless execution and produces no performance report.")
	else:
		_check(DisplayServer.get_name() != "headless", "A display is required for performance measurement.")
		_check(not OS.has_feature("movie") and is_equal_approx(Engine.time_scale, 1.0),
			"Use real-time execution without movie mode or a modified time scale.")
	if failures:
		quit(1)
		return

	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene := load(entry) as PackedScene
	_check(scene != null, "Load the configured main scene.")
	if failures:
		quit(1)
		return
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(20)
	_check(game.mode == Game.Mode.TITLE, "Configured scene starts on the title screen.")
	await _pick(&"start")
	_check(game.mode == Game.Mode.PLAYING, "Start a normal game from the title.")
	var warmup_start := Time.get_ticks_usec()
	await _frames(WARMUP_TICKS)
	_warmup_seconds = (Time.get_ticks_usec() - warmup_start) / 1_000_000.0
	if not _scenario_validation:
		_check(_warmup_seconds >= 0.80 * WARMUP_TICKS / Engine.physics_ticks_per_second,
			"Warm-up ran faster than real time. Start Godot without --fixed-fps.")
		_check(_has_target_resolution(), "Window and render surface both measure 1920 by 1080 pixels.")
		_check(RenderingServer.get_current_rendering_method() == "gl_compatibility", "Use Compatibility.")
		_check(DisplayServer.window_is_focused(), "Focus the performance window.")
		if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
			print("WU_VILLAGE PERF: VSync is enabled and will be recorded.")
	var cases_run := 0
	if not failures:
		root.size_changed.connect(_on_release_resize)
		var frame_tick := process_frame if _scenario_validation else RenderingServer.frame_post_draw
		frame_tick.connect(_sample_release_frame)
		for case_id: StringName in CASES:
			await _measure_case(case_id)
			cases_run += 1
			if failures:
				break
		frame_tick.disconnect(_sample_release_frame)
		root.size_changed.disconnect(_on_release_resize)

	if not _scenario_validation:
		_write_report(entry)
	print("WU_VILLAGE %s: %d cases, %d failures" % [
		"SCENARIO VALIDATION" if _scenario_validation else "PERFORMANCE", cases_run, failures])
	game.queue_free()
	await _frames(8)
	quit(1 if failures else 0)


func _has_target_resolution() -> bool:
	var render_tex := root.get_texture()
	var pixels := render_tex.get_image()
	_render_size = pixels.get_size() if pixels else Vector2i.ZERO
	var window_size := DisplayServer.window_get_size()
	print("WU_VILLAGE PERF: window=", window_size, " render pixels=", _render_size)
	return window_size == RESOLUTION and _render_size == RESOLUTION


func _on_release_resize() -> void:
	if not _scenario_validation and not _has_target_resolution():
		_check(false, "Render surface changed during the performance run.")


func _measure_case(case_id: StringName) -> void:
	_case_id = case_id
	_prior_usec = 0
	_prior_condition = &""
	_sample_usec = 0
	_frame_ms.clear()
	_draw_calls.clear()
	_coverage_frames.clear()
	_coverage_usec.clear()
	_episodes_or_waypoints = 0
	_case_start_usec = Time.get_ticks_usec()

	match _case_id:
		&"exploration", &"night":
			await _walk_central_road(_case_id == &"night")
		&"pursuit":
			while _case_running():
				await _pursuit_episode()
		&"warning_pulse":
			while _case_running():
				await _warning_episode()

	var wall_seconds := (Time.get_ticks_usec() - _case_start_usec) / 1_000_000.0
	_check(_sample_complete(), "%s reached the required eligible sampling time." % _case_id)
	if _case_id == &"warning_pulse":
		_check(_coverage_frames.has(&"windup") and _coverage_frames.has(&"release") and _episodes_or_waypoints > 0,
			"Completed chicken episodes covered visible wind-up and pulse states.")
	if _scenario_validation:
		print("SCENARIO %s: %s (%d events or waypoints)" % [_case_id, _coverage_frames, _episodes_or_waypoints])
	else:
		_reports.append(_case_report(wall_seconds))
		print("WU_VILLAGE PERF %s: %.2fs / %.2fs wall time, %d sampled frames" % [
			_case_id, _sample_usec / 1_000_000.0, wall_seconds, _frame_ms.size()])
	_case_id = &""


func _walk_central_road(night: bool) -> void:
	game._start()
	if night:
		game.state.elapsed = Rules.STATION_CLOSE + (VillageMap.FULL_NIGHT - VillageMap.NIGHT_START) * 6.0
	await _frames(12)
	var waypoint := 0
	var ticks := 0
	_face(WALK_POINTS[waypoint])
	_key(KEY_W, true)
	while _case_running():
		var at := game.player.global_position
		var next := WALK_POINTS[waypoint]
		if Vector2(at.x - next.x, at.z - next.z).length() < 0.60:
			waypoint = (waypoint + 1) % WALK_POINTS.size()
			_episodes_or_waypoints += 1
			_face(WALK_POINTS[waypoint])
		elif ticks % 6 == 0:
			_face(next)
		ticks += 1
		await physics_frame
	_key(KEY_W, false)
	_check(_episodes_or_waypoints > 0, "Player reached a central road waypoint.")


func _pursuit_episode() -> void:
	await _prepare_encounter(game.world.targets[&"cane"] + CANE_OFFSET, &"cane")
	if failures:
		return
	await _pick(&"take_cane")
	_check(game.mode == Game.Mode.PLAYING and game.state.carrying_cane and game.state.records.has(&"e01")
		and game.farmer.rules.phase == Chase.Phase.CHASE, "Sugarcane confirmation starts the real E01 chase.")
	if failures:
		return
	_face(game.farmer.global_position)
	_key(KEY_D, true)
	for tick in 240:
		if not _case_running() or game.mode != Game.Mode.PLAYING or game.farmer.rules.phase != Chase.Phase.CHASE:
			break
		if tick == 35:
			_key(KEY_D, false)
		if tick >= 35 and tick % 6 == 0:
			_face(game.farmer.global_position)
		await physics_frame
	_key(KEY_D, false)
	_episodes_or_waypoints += 1


func _warning_episode() -> void:
	await _prepare_encounter(game.world.targets[&"chicken"] + CHICKEN_OFFSET, &"chicken")
	if failures:
		return
	await _pick(&"chicken")
	_check(game.mode == Game.Mode.PLAYING and game._events.has_warning(), "Chicken challenge starts the real warning.")
	if failures:
		return
	for tick in 240:
		if failures or Time.get_ticks_usec() - _case_start_usec >= CASE_TIMEOUT_USEC:
			break
		if not game.world._event_props._warning.is_visible_in_tree():
			break
		await physics_frame
	_check(game.state.incident_results.get(&"e06") in [&"pulse_hit", &"pulse_dodged"],
		"Chicken challenge resolved through the real pulse.")
	_episodes_or_waypoints += 1


func _prepare_encounter(at: Vector3, target_id: StringName) -> void:
	game._start()
	game.player.relocate(at, 0.0)
	await _face_target(target_id)
	_check(game.target == target_id, "Approach fixture exposes target %s." % target_id)
	if not failures:
		await _interact()


func _case_running() -> bool:
	return not failures and not _sample_complete() and Time.get_ticks_usec() - _case_start_usec < CASE_TIMEOUT_USEC


func _sample_complete() -> bool:
	if _scenario_validation:
		return _frame_ms.size() >= VALIDATION_FRAMES
	return _sample_usec >= MINIMUM_SAMPLE_USEC


func _sample_release_frame() -> void:
	if _case_id == &"" or failures:
		return
	var now := Time.get_ticks_usec()
	var condition := _sample_condition()
	if condition != &"" and condition == _prior_condition:
		var span := now - _prior_usec
		_frame_ms.append(span / 1000.0)
		_sample_usec += span
		_coverage_frames[condition] = _coverage_frames.get(condition, 0) + 1
		_coverage_usec[condition] = _coverage_usec.get(condition, 0) + span
		if not _scenario_validation:
			_draw_calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_prior_usec = now
	_prior_condition = condition


func _sample_condition() -> StringName:
	if not _scenario_validation and not DisplayServer.window_is_focused():
		_check(false, "The performance window lost focus during %s." % _case_id)
		return &""
	if game.mode != Game.Mode.PLAYING:
		return &""
	match _case_id:
		&"exploration", &"night":
			var night := game.world._light_blend.y == 1.0
			var valid_light := night if _case_id == &"night" else game.state.elapsed < Rules.LAST_CALL
			if valid_light and game.state.records.is_empty() and _horizontal_speed(game.player) > MOVING_SPEED:
				return &"moving"
		&"pursuit":
			var farmer := game.farmer
			if game.state.carrying_cane and farmer.rules.phase == Chase.Phase.CHASE \
					and _horizontal_speed(farmer) > MOVING_SPEED \
					and game.player.camera.is_position_in_frustum(farmer.global_position + Vector3.UP):
				return &"moving_farmer"
		&"warning_pulse":
			var props := game.world._event_props
			if props._warning.is_visible_in_tree():
				if game._events.has_warning() and props._chicken_charging:
					return &"windup"
				if props._chicken_releasing:
					return &"release"
	return &""


func _horizontal_speed(body: CharacterBody3D) -> float:
	var velocity := body.get_real_velocity()
	return Vector2(velocity.x, velocity.z).length()


func _case_report(wall_seconds: float) -> Dictionary:
	var sample_seconds := _sample_usec / 1_000_000.0
	var coverage := {}
	for condition: StringName in _coverage_frames:
		coverage[condition] = {
			"frames": _coverage_frames[condition],
			"sampled_seconds": _coverage_usec[condition] / 1_000_000.0,
		}
	_frame_ms.sort()
	_draw_calls.sort()
	return {
		"scene": _case_id,
		"conditions": CONDITIONS[_case_id],
		"sampled_seconds": sample_seconds,
		"wall_seconds_including_gaps": wall_seconds,
		"excluded_seconds": wall_seconds - sample_seconds,
		"sampled_frames": _frame_ms.size(),
		"episodes_or_waypoints": _episodes_or_waypoints,
		"coverage": coverage,
		"frame_interval_ms": {
			"p50": _percentile(_frame_ms, 0.50),
			"p95": _percentile(_frame_ms, 0.95),
			"p99": _percentile(_frame_ms, 0.99),
		},
		"average_fps": _frame_ms.size() / sample_seconds if sample_seconds > 0 else null,
		"render_draw_calls": {
			"p50": _percentile(_draw_calls, 0.50),
			"p95": _percentile(_draw_calls, 0.95),
			"max": _percentile(_draw_calls, 1.0),
		},
	}


func _percentile(sorted: PackedFloat64Array, quantile: float) -> Variant:
	if sorted.is_empty():
		return null
	return sorted[ceili(sorted.size() * quantile) - 1]


func _write_report(entry: String) -> void:
	_check(_has_target_resolution(), "Render surface remained at the requested resolution.")
	var report := {
		"schema_version": 1,
		"passed": failures == 0 and _reports.size() == CASES.size(),
		"timestamp_utc": Time.get_datetime_string_from_system(true),
		"main_scene": entry,
		"game_version": ProjectSettings.get_setting("application/config/version"),
		"engine": Engine.get_version_info()["string"],
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(),
		"physical_memory_bytes": OS.get_memory_info().get("physical", -1),
		"gpu": RenderingServer.get_video_adapter_name(),
		"graphics_api_version": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"display_server": DisplayServer.get_name(),
		"resolution_px": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"render_resolution_px": [_render_size.x, _render_size.y],
		"render_scale": root.scaling_3d_scale,
		"max_fps": Engine.max_fps,
		"vsync_mode": DisplayServer.window_get_vsync_mode(),
		"physics_ticks_per_second": Engine.physics_ticks_per_second,
		"warmup_physics_ticks": WARMUP_TICKS,
		"warmup_wall_seconds": _warmup_seconds,
		"timing_method": "Monotonic wall intervals between RenderingServer.frame_post_draw callbacks with the same eligible state at both ends. Includes frame pacing; does not separate CPU, GPU and display presentation time.",
		"fixtures": {
			"normal_road_waypoints": WALK_POINTS.map(_point_coordinates),
			"cane_approach": _point_coordinates(game.world.targets[&"cane"] + CANE_OFFSET),
			"chicken_approach": _point_coordinates(game.world.targets[&"chicken"] + CHICKEN_OFFSET),
			"night_clock_effective_seconds": Rules.STATION_CLOSE + (VillageMap.FULL_NIGHT - VillageMap.NIGHT_START) * 6.0,
		},
		"cases": _reports,
	}
	var json := JSON.stringify(report, "\t")
	if _output_path.is_empty():
		print(json)
		return
	var file := FileAccess.open(_output_path, FileAccess.WRITE)
	_check(file != null, "Write the performance report to %s." % _output_path)
	if file != null:
		file.store_line(json)
		file.close()


func _point_coordinates(point: Vector3) -> Array[float]:
	return [point.x, point.y, point.z]
