extends SceneTree

const Game = preload("res://wu_village/session/village_game.gd")
const Rules = preload("res://wu_village/session/village_run.gd")
const Chase = preload("res://wu_village/incident/chase_rules.gd")

var game: Game
var failures := 0
var checks := 0
var _shots := ""
var _samples: Dictionary[StringName, PackedFloat64Array] = {&"village": [], &"chase": []}
var _previous_frame := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(entry)
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	if not _shots.is_empty():
		RenderingServer.frame_post_draw.connect(_sample_frame)
	await _frames(20)
	_check(game.mode == Game.Mode.TITLE, "normal entry opens title")
	await _check_cover()
	await _shot("01-title")
	await _click(game._actions.find(&"start"))
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 30, "R01 begin via menu")
	_check(game.world.navigation.navigation_mesh.get_polygon_count() > 10, "connected walkable navigation exists")
	await _shot("02-village-entrance")
	await _movement_check()
	await _earn_ticket()
	_check(game.state.cash == 10 and game.state.ticket, "R02/R08 30→60→10")
	await _board()
	_check(game.mode == Game.Mode.ENDING and game.state.reason == &"left", "R08 clean departure")
	await _shot("05-departure")
	await _click(0)
	await _frames(15)
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 30 and not game.state.ticket, "R11 restart")

	await _walk(Vector3(-1, 0, -9.6))
	await _walk(Vector3(-6.4, 0, -10.4))
	await _face_target(&"cane")
	_check(game.target == &"cane", "E01 candidate from the approach road")
	game.player.turn(Vector2(0.24, 0))
	await _frames(4)
	await _shot("03-cane-warning")
	await _interact()
	_check(game.mode == Game.Mode.PANEL and game.state.debt == 0, "R03 deliberate choice")
	_check(root.gui_get_focus_owner() == game.hud._active_buttons[1], "C04 risk modal defaults to the safe option")
	await _shot("03a-cane-confirmation")
	game.hud._active_buttons[0].pressed.emit()
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(4)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(4)
	_check(game.mode == Game.Mode.PANEL and game.state.debt == 0, "C06 pending confirmation discarded on focus loss")
	await _click(1)
	_check(game.mode == Game.Mode.PLAYING and game.state.debt == 0, "R03 cancellation")
	await _interact()
	await _click(0)
	_check(game.state.debt == 200 and game.state.heat == 2 and game.state.carrying_cane, "R03 actual theft")
	_face(game.farmer.global_position)
	_key(KEY_D, true)
	await _frames(35)
	_key(KEY_D, false)
	await _frames(40)
	_face(game.farmer.global_position)
	_check(game.farmer.rules.phase == Chase.Phase.CHASE, "R04 actual chase begins")
	await _shot("04-cane-chase")
	await _frames(190)
	_check(game.mode == Game.Mode.PLAYING and game.state.heat == 0 and game.state.debt == 200
		and game.player.global_position.distance_to(game.world.start) < 0.7, "R04 caught, moved back with debt")
	await _director()
	await _click(0)
	_check(game.state.debt == 0 and not game.state.carrying_cane and game.state.records.size() == 1,
		"R07 return preserves incident history")
	await _earn_ticket()
	await _board()
	_check(game.state.reason == &"left" and game.state.records.size() == 1, "R07 compensated departure")
	await _shot("06-departure-after-cane")
	await _escape()
	await _restarts()
	if not _shots.is_empty():
		_print_samples()
		RenderingServer.frame_post_draw.disconnect(_sample_frame)
	game.queue_free()
	await _frames(8)
	print("WU_VILLAGE ROUTES: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check_cover() -> void:
	var cover := game.hud._screen
	var art := cover.get_node_or_null("CoverArt") as TextureRect
	_check(art != null and art.texture != null, "formal title loads its illustrated cover")
	_check(root.gui_get_focus_owner() == game.hud._active_buttons[0], "first focus enters the village")
	for button: Button in game.hud._active_buttons:
		_check(button.size.y >= 48 and cover.get_global_rect().encloses(button.get_global_rect()),
			"visible and reachable title action: " + button.text)
	await _click(1)
	_check(game._actions.has(&"title_back"), "archive can return to the title")
	_check(game.hud._screen.find_child("CoverArt", true, false) != null,
		"archive stays on the cover before the player enters the village")
	_check(root.gui_get_focus_owner() == game.hud._active_buttons[0], "the archive owns keyboard focus")
	await _click(0)
	await _click(2)
	_check(root.gui_get_focus_owner() == game.hud._active_buttons.back(), "quit confirmation focuses return")
	await _interact()
	_check(game.mode == Game.Mode.TITLE and game._actions.has(&"start"), "cancel quit returns to the cover")


func _movement_check() -> void:
	var start := game.player.global_position
	_key(KEY_W, true)
	await _frames(25)
	_key(KEY_W, false)
	await _frames(30)
	_check(game.player.global_position.distance_to(start) > 1.0, "C01 vanilla entry moves")
	_check(game.player.velocity.length() < 0.25, "C01 release stops")
	_key(KEY_SPACE, true)
	await _frames(7)
	_key(KEY_SPACE, false)
	_check(game.player.global_position.y > 0.18, "C01 jump rises")
	await _frames(45)
	_key(KEY_TAB, true, KEY_BACKSPACE)
	_key(KEY_TAB, false, KEY_BACKSPACE)
	await _frames(3)
	_check(game.mode == Game.Mode.GUIDE, "C05 guide opens")
	if game.mode != Game.Mode.GUIDE:
		return
	_check(root.gui_get_focus_owner() == game.hud._active_buttons[0], "C05 guide receives keyboard focus")
	var elapsed := game.state.elapsed
	_key(KEY_W, true)
	await _frames(24)
	_key(KEY_W, false)
	_check(is_equal_approx(game.state.elapsed, elapsed), "R10 guide freezes clock")
	await _click(0)
	await _frames(12)
	_check(game.mode == Game.Mode.PLAYING and game.player.velocity.length() < 0.25, "C05 guide resumes cleanly")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(3)
	await _click(game._actions.find(&"settings"))
	var volume_index: int = game._actions.find(&"volume")
	var volume_before := game._profile.volume
	game.hud._active_buttons[volume_index].grab_focus()
	await _interact()
	_check(not is_equal_approx(game._profile.volume, volume_before), "settings applies the focused volume control")
	_check(root.gui_get_focus_owner() == game.hud._active_buttons[volume_index],
		"settings keeps focus on the edited control when its value changes")
	await _shot("02a-settings")
	await _click(game._actions.find(&"pause_menu"))
	await _click(game._actions.find(&"back"))
	var safe := game.player.global_position
	game.player.position.y = -4.0
	await _frames(6)
	_check(game.player.global_position.distance_to(safe) < 0.25 and game.state.cash == 30
		and game.state.heat == 0, "C08 out-of-bounds restores nearest safe spot")


func _earn_ticket() -> void:
	await _director()
	await _click(0)
	_check(game.state.paper == Rules.Paper.IN_HAND, "R02 accept papers")
	await _walk(Vector3(3.1, 0, 5.2))
	await _walk(Vector3(2.1, 0, -6.5))
	if game.state.records.is_empty():
		_face(game.world.shop_at)
		await _frames(5)
		await _shot("02b-blue-awning")
	await _walk(Vector3(7.2, 0, -7.15))
	await _face_target(&"shop")
	_check(game.target == &"shop", "shop candidate visible")
	await _interact()
	await _click(0)
	_check(game.state.cash == 60 and game.state.paper == Rules.Paper.DELIVERED, "R02 counter pays exactly once")
	await _walk(Vector3(3.1, 0, -6.5))
	await _walk(Vector3(2.1, 0, 5.4))
	await _director()
	await _click(0)


func _director() -> void:
	await _walk(Vector3(4.25, 0, 5.15))
	await _face_target(&"director")
	_check(game.target == &"director", "director candidate visible")
	await _interact()


func _board() -> void:
	await _walk(Vector3(6.25, 0, 8.1))
	await _face_target(&"station")
	_check(game.target == &"station", "station candidate visible")
	await _interact()
	await _click(0)


func _escape() -> void:
	await _click(0)
	await _walk(Vector3(-1, 0, -9.6))
	await _walk(Vector3(-6.4, 0, -10.4))
	await _face_target(&"cane")
	await _interact()
	await _click(0)
	_key(KEY_SHIFT, true)
	_key(KEY_W, true)
	var jumped := false
	for at: Vector3 in [
		Vector3(-3.8, 0, -9.2), Vector3(-3.8, 0, 1.4), Vector3(-21.1, 0, 1.4),
	]:
		for step in 480:
			var flat := Vector2(game.player.position.x - at.x, game.player.position.z - at.z)
			if flat.length() < 0.85 or game.mode != Game.Mode.PLAYING or game.state.heat < 2:
				break
			if step % 5 == 0:
				_face(at)
			if not jumped and at.z > 0.0 and game.player.position.z >= -8.75:
				jumped = true
				_key(KEY_SPACE, true)
				await physics_frame
				_key(KEY_SPACE, false)
			await physics_frame
		if OS.get_cmdline_user_args().has("--trace-chase"):
			print("CHASE ", at, " => player=", game.player.position, " farmer=", game.farmer.position,
				" heat=", game.state.heat, " phase=", game.farmer.rules.phase, " mode=", game.mode)
		if game.state.heat < 2 or game.mode != Game.Mode.PLAYING:
			break
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	for step in 960:
		if game.mode != Game.Mode.PLAYING or game.state.heat != 2:
			break
		if step % 90 == 0 and OS.get_cmdline_user_args().has("--trace-chase"):
			print("CHASE waiting player=", game.player.position, " farmer=", game.farmer.position,
				" phase=", game.farmer.rules.phase)
		await physics_frame
	_check(game.mode == Game.Mode.PLAYING and game.state.heat == 1 and game.state.debt == 200
		and game.state.carrying_cane, "R05 sprint and use the village layout to escape")
	if game.state.heat == 1:
		await _shot("07-escaped-debt-retained")
		await _walk(Vector3(-13.0, 0, 1.4))
		await _walk(Vector3(-3.2, 0, 1.4))
		await _walk(Vector3(2.0, 0, 5.3))
		await _director()
		await _click(0)
		_check(game.state.debt == 0 and game.state.records.size() == 1, "R07 escaped player can still make amends")
		await _earn_ticket()
		await _board()
		_check(game.state.reason == &"left", "R07 escape and apology can still end at the bus")


func _restarts() -> void:
	for attempt in 5:
		await _click(0)
		_check(game.mode == Game.Mode.PLAYING and game.state.cash == 30 and not game.state.ticket
			and game.state.heat == 0 and game.state.debt == 0 and game.state.records.is_empty(),
			"R11 clean restart %d" % (attempt + 1))
		game.state.elapsed = Rules.DEADLINE - 1.0 / 120.0
		await _frames(3)
		_check(game.mode == Game.Mode.ENDING and game.state.reason == &"late", "R10 hard deadline enters real ending panel")


func _face_target(id: StringName) -> void:
	_face(game.world.targets[id])
	await _frames(4)


func _face(at: Vector3) -> void:
	var offset := at - game.player.global_position
	var heading := atan2(-offset.x, -offset.z)
	game.player.turn(Vector2(wrapf(game.player.yaw - heading, -PI, PI), 0))


func _walk(at: Vector3) -> void:
	_face(at)
	_key(KEY_W, true)
	var remaining := 0.0
	for tick in 420:
		remaining = Vector2(game.player.position.x - at.x, game.player.position.z - at.z).length()
		if remaining < 0.33:
			break
		if tick % 6 == 0:
			_face(at)
		await physics_frame
	_key(KEY_W, false)
	await _frames(16)
	_check(remaining < 0.40, "walk via geometry to %s (remaining %.2f)" % [at, remaining])


func _interact() -> void:
	_key(KEY_E, true)
	await _frames(2)
	_key(KEY_E, false)
	await _frames(2)


func _click(index: int) -> void:
	if game.hud._active_buttons.size() <= index:
		_check(false, "expected UI button %d in mode %d" % [index, game.mode])
		return
	game.hud._active_buttons[index].pressed.emit()
	await _frames(4)


func _key(code: Key, pressed: bool, physical: Key = KEY_NONE) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = physical if physical != KEY_NONE else code
	key.keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _shot(name: String) -> void:
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image != null and image.save_png(_shots.path_join(name + ".png")) == OK, "rendered capture " + name)


func _sample_frame() -> void:
	var now := Time.get_ticks_usec()
	if _previous_frame != 0 and game.mode == Game.Mode.PLAYING:
		var group: StringName = &"chase" if game.state.heat >= 2 else &"village"
		_samples[group].append((now - _previous_frame) / 1000.0)
	_previous_frame = now


func _print_samples() -> void:
	for group: StringName in _samples:
		var times: PackedFloat64Array = _samples[group]
		if times.size() < 2:
			continue
		times.sort()
		var p50 := times[floori(times.size() * 0.50)]
		var p95 := times[floori(times.size() * 0.95)]
		print("GRAPHICS %s, %d frames, p50=%.2f ms, p95=%.2f ms" % [group, times.size(), p50, p95])


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", label)
