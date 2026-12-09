extends "res://wu_village/tests/test_morning_route.gd"


func _run() -> void:
	mobile = OS.get_cmdline_user_args().has("--touch-preview")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	game = (load(ProjectSettings.get_setting_with_override("application/run/main_scene")) as PackedScene).instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(8)
	await _shot("00-version")
	# Exercise the default button itself, including the editor/F5 entry.
	if mobile:
		var point: Vector2 = game.hud._active_buttons[0].get_global_rect().get_center()
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.global_position = point
			click.pressed = down
			root.push_input(click, true)
	else:
		_key(KEY_E, true)
		await _frames(2)
		_key(KEY_E, false)
	await _frames(10)
	_check(game.morning != null and game.state.minute() == 480, "primary button loads the new village")
	if not game.morning:
		quit(1)
		return
	var visitors = game.morning.visitors
	var districts = game.morning.districts
	var booth: Vector3 = districts.get_node("TicketCounter").global_position
	var sign_at: Vector3 = visitors.signpost.global_position
	await _walk(visitors.cat.global_position)
	await _act()
	_face(visitors.cat.global_position)
	await _frames(10)
	await _shot("01-cat")
	await _walk(Vector3(0,0,17.8))
	await _walk(Vector3(0,0,30.0))
	await _walk(booth)
	await _act()
	_check(not game._profile.market_pass and game._profile.vouchers == 0, "counter declines a visitor with no vouchers")
	await _walk(Vector3(0,0,45.5))
	await _step_south()
	_check(game.player.global_position.distance_to(game.world.start) < 1.8, "crossing without a pass folds the road to spawn")
	await _walk(Vector3(0,0,17.8))
	await _walk(visitors.bean.global_position)
	await _act()
	_check(visitors.job == visitors.Job.TURNING, "talking at the free market accepts Bean's job")
	await _walk(sign_at + Vector3(0,0,-0.7))
	await _act()
	await _act()
	_check(visitors.job == visitors.Job.DONE and game._profile.vouchers == 1, "turning the actual sign pays the visitor")
	await _act()
	_check(game._profile.vouchers == 1, "rereading the sign does not pay again")
	await _walk(booth)
	await _act()
	await _act()
	_check(game._profile.market_pass and game._profile.vouchers == 0, "buy once, retain pass and zero balance")
	await _walk(Vector3(0,0,51.5))
	_check(districts.gate_at(game.player.global_position) == &"market", "same crossing now admits the player")
	game._guide()
	await _click(&"district_atlas")
	_check(game._actions.has(&"north_detail"), "the whole village map opens inside the market")
	await _shot("03-whole-map")
	await _click(&"north_detail")
	await _click(&"morning_notes")
	await _click(&"track_farm")
	_check(game.hud._destination.text.contains("回老村"), "explicit farm guidance leads out of the southern districts")
	game._guide()
	await _click(&"track_street")
	_face(Vector3(0,1,64))
	await _frames(10)
	await _shot("02-shop-street")
	var dye: Vector3 = districts.get_node("DyeCounter").global_position
	await _walk(dye)
	await _act()
	_check(game.morning.street.hint(dye) == "看青花票", "visiting the dye counter leaves a printed souvenir")
	await _walk(Vector3(0,0,68))
	await _walk(districts.get_node("TeaCounter").global_position)
	await _act()
	# Sample the other crossing independently; approach the closed strip with real movement.
	game.player.relocate(Vector3(80,0.08,185.65), PI)
	await _frames(4)
	await _step_south()
	_check(game.player.global_position.distance_to(game.world.start) < 1.8 and game._profile.market_pass,
			"the works return even a valid ticket holder without confiscating the pass")
	game._pause()
	await _click(&"ask_retry")
	await _click(&"retry")
	_check(game._profile.market_pass and game._profile.vouchers == 0, "starting another morning retains the purchased pass")
	game.queue_free()
	await _frames(8)
	print("MARKET ROUTE: %d checks, %d failures, touch=%s" % [checks, failed, mobile])
	quit(1 if failed else 0)


func _step_south() -> void:
	_face(game.player.global_position + Vector3(0, 0, 3))
	if mobile:
		var center: Vector2 = game.hud.touches.center()
		_touch(center, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 1
		drag.position = center + Vector2.UP * 46
		drag.relative = Vector2.UP * 46
		drag.screen_relative = drag.relative
		root.push_input(drag, true)
		await _frames(36)
		_touch(center, false)
	else:
		_key(KEY_W, true)
		await _frames(36)
		_key(KEY_W, false)
	await _frames(3)
