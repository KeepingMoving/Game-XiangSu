extends "res://wu_village/tests/test_local_life_route.gd"


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(20)
	await _pick(&"start")
	var map := game.hud.overlay.find_child("VillageMinimap", true, false) as Control
	_check(map != null, "ordinary entry contains the village map")
	if map == null:
		quit(1)
		return

	_check(map.visible and map.mouse_filter == Control.MOUSE_FILTER_IGNORE, "map is visual only")
	_check(game.hud.overlay.find_children("VillageMinimap", "", true, false).size() == 1,
		"ordinary entry has a single navigational map")
	_check(map.get("points").size() == 6, "six actual village points")
	_check(game.world.overview_roads.size() >= 6 and game.world.overview_roofs.size() >= 7 and
		map.get("roads") == game.world.overview_roads and map.get("roofs") == game.world.overview_roofs,
		"map shows every authored road and roof from the current village")
	await _geometry(map)
	await _guidance(map)
	await _fold_and_restart(map)
	print("WU_VILLAGE NAVIGATION: %d assertions, %d failures" % [checks, failures])
	game.queue_free()
	await _frames(8)
	quit(1 if failures else 0)


func _geometry(map: Control) -> void:
	var points: Dictionary = map.get("points")
	var center: Vector2 = map.size * 0.5
	var bounds := game.world.MAX_BOUNDS
	var scale := (center.x - 18.0) / (bounds.size * 0.5).length()
	for id: StringName in [&"cane", &"shop", &"red_rope", &"dog", &"director", &"ancestor_scroll"]:
		var anchor: Vector3 = game.world.targets[id]
		var expected := center + (Vector2(anchor.x, anchor.z) - bounds.get_center()) * scale
		var marker: Vector2 = map.call("project_world", points[id])
		_check(marker.distance_to(expected) < 1.0, "surveyed POI %s has calibrated center" % id)
	var south: Vector2 = map.call("project_world", Vector3(0, 0, 15))
	var north: Vector2 = map.call("project_world", Vector3(0, 0, -25))
	_check(south.y > north.y and is_equal_approx(south.x, north.x), "north is up")
	var clamped: Vector2 = map.call("project_world", Vector3(900, 0, -600))
	_check(clamped.distance_to(center) <= center.x - 5.0, "out of bounds player stays within circle")
	game.player.turn(Vector2(-PI * 0.5, 0.0))
	await _frames(3)
	var expected_heading := game.player.facing()
	var drawn: Vector2 = map.get("player_heading")
	_check(drawn.dot(Vector2(expected_heading.x, expected_heading.z)) > 0.99, "arrow follows world heading")
	_check(not map.get_global_rect().intersects(game.hud._money_card.get_global_rect()), "finance and map are separate")
	_check(not map.get_global_rect().has_point(game.hud.overlay.size * 0.5), "player view remains open")
	await _shot("01-village-map")


func _guidance(map: Control) -> void:
	_check(map.get("goal_id") == &"director", "spawn points to Wu")
	await _walk(Vector3(4.25, 0, 5.15))
	await _face_target(&"director")
	game.player.turn(Vector2(PI, 0.0))
	await _frames(4)
	_check(game.target != &"director" and not game.hud._destination.text.begins_with("·"),
		"facing away in range still has a directional arrow")
	await _face_target(&"director")
	_check(game.target == &"director" and game.hud._destination.text.begins_with("·"),
		"looking at the real target gives way to the E prompt")
	await _interact()
	_check(not map.visible, "blocking dialogue hides map")
	await _pick(&"accept_papers")
	_check(map.visible and map.get("goal_id") == &"shop", "accepting papers points to the shop")
	await _to_shop()
	await _pick(&"deliver")
	_check(map.get("goal_id") == &"director", "delivering points to ticket desk")
	await _target(&"shop")
	await _pick(&"accept_cargo")
	_check(map.get("goal_id") == &"cargo_a", "active cargo points to first box")
	await _walk(Vector3(5.85, 0, -6.24))
	await _target(&"cargo_a")
	_check(map.get("goal_id") == &"cargo_b", "registered box no longer highlighted")
	_check(game.hud._objective.text == "帮小卖部搬货", "current objective matches active work")
	await _shot("02-next-crate")
	await _walk(Vector3(9.7, 0, -6.10))
	await _walk(Vector3(11.1, 0, -5.92))
	await _target(&"cargo_b")
	_check(map.get("goal_id") == &"shop", "completed registration directs to turn-in")
	await _walk(Vector3(7.2, 0, -7.15))
	await _target(&"shop")
	await _pick(&"deliver_cargo")
	await _walk(Vector3(3.1, 0, -6.5))
	await _walk(Vector3(2.1, 0, 5.4))
	await _director()
	await _pick(&"buy_ticket")
	_check(map.get("goal_id") == &"station", "ticket points to station")
	await _shot("03-station-goal")
	await _board()
	_check(game.state.reason == &"left" and not map.visible, "normal ending hides live navigation")
	await _pick(&"retry")


func _fold_and_restart(map: Control) -> void:
	game.state.elapsed = Rules.STATION_CLOSE + 72.0
	game.player.relocate(Vector3(0.0, 0.08, 14.7), PI)
	_key(KEY_W, true)
	await _frames(30)
	_key(KEY_W, false)
	_check(game.state.records.has(&"e09"), "night road folds back from normal input")
	var expected: Vector2 = map.call("project_world", game.player.global_position)
	_check(expected.distance_to(map.get("player_pixel")) < 1.0, "safe displacement immediately updates map")
	_check(map.get("goal_id") != &"station", "closed station never pointed to")
	await _shot("04-night-navigation")
