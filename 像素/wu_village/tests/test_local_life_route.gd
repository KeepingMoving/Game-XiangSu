extends "res://wu_village/tests/test_boot_route.gd"


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	var scene: PackedScene = load(entry)
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(20)
	await _click(game._actions.find(&"start"))
	if not game.world.targets.has(&"dog"):
		_check(false, "M2 dog, shelf and jobs exist in the default world")
		quit(1)
		return
	await _to_shop()
	await _pick(&"menu_shop")
	await _shot("01-shop")
	await _pick(&"view_water")
	await _pick(&"menu_shop")
	_check(game.state.cash == 30, "M2 cancel inspection keeps balance")
	await _pick(&"view_drink")
	await _pick(&"buy_drink")
	_check(game.state.cash == 15 and game.state.drink_seconds > 14.0, "M2 drink purchase is immediate")
	_face(Vector3(7.2, 0, 4.0))
	_key(KEY_W, true)
	await _frames(43)
	var speed := Vector2(game.player.velocity.x, game.player.velocity.z).length()
	_check(speed > 9.5 and speed <= 10.1, "M2 drink drives the shared player controller at 10 m/s")
	_key(KEY_W, false)
	await _frames(900)
	_check(game.state.drink_seconds == 0.0, "M2 effective time removes the drink HUD and buff")
	await _walk(Vector3(7.2, 0, -7.15))
	await _target(&"shop")
	await _pick(&"menu_shop")
	await _pick(&"view_sausage")
	await _pick(&"buy_sausage")
	_check(game.state.cash == 10 and game.state.has_sausage, "M2 sausage in hand")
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
	_check(game.state.cash == 50 and game.state.good_deeds.has(&"t02"), "M2 cargo paid exactly 40")
	var dog_approach := game.world.dog_at + Vector3(0.25, 0, -1.18)
	var crossroad := Vector3(2.1, 0, dog_approach.z)
	await _walk(Vector3(2.4, 0, -6.0))
	await _walk(crossroad)
	await _walk(dog_approach)
	await _target(&"dog")
	await _pick(&"feed_dog")
	_check(game.state.good_deeds.has(&"t03") and not game.state.has_sausage and game.state.cash == 50,
		"M2 dog accepts a single treat")
	game.player.turn(Vector2(-0.35, 0.05))
	await _frames(12)
	await _shot("02-dahuang-fed")
	await _walk(crossroad)
	await _walk(Vector3(2.8, 0, 5.5))
	await _director()
	await _pick(&"menu_work")
	await _pick(&"accept_work")
	await _work_loop()
	_check(game.state.cash == 70 and game.state.good_deeds.size() == 2, "M2 paid work is 20 and adds no good deed")
	await _to_shop()
	await _pick(&"back")
	await _walk(Vector3(9.35, 0, -6.15))
	await _target(&"water_shelf")
	await _pick(&"ask_unpaid")
	await _pick(&"submenu_back")
	_check(game.state.debt == 0, "M2 cancelling water theft avoids penalty")
	await _pick(&"ask_unpaid")
	await _pick(&"take_water")
	_check(game.state.debt == 1 and game.state.heat == 2, "M2 confirmed water theft starts E02")
	await _shot("03-water-debt")
	await _frames(850)
	_check(game.state.heat == 0 and game.state.debt == 1, "M2 capture preserves the water bill")
	await _director()
	await _pick(&"menu_work")
	await _pick(&"accept_duty")
	await _work_loop()
	_check(game.state.debt == 0 and game.state.cash == 70 and game.state.records.has(&"e02"),
		"M2 completed restitution preserves history and pays no cash")
	await _director()
	await _pick(&"buy_ticket")
	await _board()
	_check(game.state.reason == &"left" and game.state.cash == 20, "M2 life route can still board")
	await _shot("04-local-life-ending")
	print("WU_VILLAGE LOCAL LIFE: %d assertions, %d failures" % [checks, failures])
	game.queue_free()
	await _frames(8)
	quit(1 if failures else 0)


func _to_shop() -> void:
	await _walk(Vector3(2.15, 0, 5.3))
	await _walk(Vector3(2.15, 0, -6.4))
	await _walk(Vector3(7.2, 0, -7.15))
	await _target(&"shop")


func _target(id: StringName) -> void:
	await _face_target(id)
	_check(game.target == id, "M2 target " + id + " selected instead of " + game.target)
	await _interact()


func _work_loop() -> void:
	await _walk(Vector3(2.0, 0, 5.4))
	await _walk(Vector3(0.1, 0, -11.1))
	await _walk(Vector3(-4.7, 0, -15.6))
	await _target(&"work_a")
	await _walk(Vector3(-0.8, 0, -17.2))
	await _follow_lane(game.world.tree_work_at + Vector3(-0.2, 0.0, 1.15))
	await _target(&"work_c")
	await _follow_lane(Vector3(0.8, 0, -6.25))
	await _walk(Vector3(3.4, 0, -3.8))
	await _walk(game.world.shop_work_at + Vector3(-0.15, 0, 1.10))
	await _target(&"work_b")
	await _walk(Vector3(12.5, 0, -3.85))
	await _walk(Vector3(3.4, 0, -3.8))
	await _walk(Vector3(2.3, 0, 5.5))
	await _director()
	await _pick(&"menu_work")
	await _pick(&"finish_work")


func _follow_lane(goal: Vector3) -> void:
	var route := NavigationServer3D.map_get_path(game.world.navigation.get_navigation_map(),
			game.player.global_position, goal, true)
	_check(route.size() >= 2, "surveyed path to " + str(goal))
	for index in range(1, route.size()):
		await _walk(route[index])


func _pick(action: StringName) -> void:
	var index := game._actions.find(action)
	if index < 0:
		_check(false, "M2 UI action missing: %s" % action)
		return
	await _click(index)
