extends "res://village/tests/play_case.gd"

func exercise() -> void:
	var axis: Node = game.get_node("Axis")
	var gate := Vector3(0,0,-210)
	check(axis.to_world(gate) == Vector3(0,0,210), "south gate")
	check(axis.to_map(axis.to_world(gate)) == gate, "map round trip")
	check(game.player.position.distance_to(Vector3(0,0,210)) < 0.1, "spawn")
	var hud: Control = game.hud
	var sky := Rect2(601,210,67,58)
	check(hud.has_method("distance_rect") and not hud.distance_rect(Vector2(662,262),1280).intersects(sky),
		"gate distance must leave the northern roof visible")
	check(hud.STEPS.complete[1].contains("绕"), "give the player an observation point at the bin")
	key(KEY_W, true)
	await frames(32)
	check(game.player.velocity.z < -5.49 and game.player.position.z < 209, "north")
	key(KEY_SHIFT, true)
	await frames(15)
	check(is_equal_approx(-game.player.velocity.z, 8.5) and game.player.stamina < 1, "sprint")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await frames(95)
	check(is_zero_approx(game.player.velocity.z) and game.player.stamina == 1.0, "focus and rest")
	await tap(KEY_ESCAPE)
	if game.hud.page != "":
		await tap(KEY_ESCAPE)
	key(KEY_D, true)
	await frames(30)
	key(KEY_D, false)
	check(game.player.position.x > 1, "right points east")
	await frames(15)
	check(is_zero_approx(game.player.velocity.x), "release")
	await stand(10, -3.5)
	check(game.focus == "elder", "reachable")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5, 5, 0.2)
	collider.shape = box
	wall.add_child(collider)
	game.add_child(wall)
	wall.position = Vector3(10,1,-4.8)
	await frames(4)
	check(game.focus == "", "wall blocks ray")
	wall.queue_free()
	await stand(24,28)
	var eye: Camera3D = game.player.camera
	var head: Vector2 = eye.unproject_position(game.player.global_position + Vector3.UP * 1.55)
	var lid: Vector2 = eye.unproject_position(game.errand.bin.global_position + Vector3.UP * 0.95)
	check(absf(lid.x - head.x) > 52.0 or lid.y < head.y - 35.0, "green lid must clear the player's head")
	check(game.focus == "bin", "bin reachable with shoulder framing")

	await _test_reticle()
	await _test_coil_clearance()

func _test_reticle() -> void:
	# Default pitch must work from ordinary approach distances, including a low lid.
	for distance: float in [2.0, 3.0]:
		for spot: Array in [[24,26,"bin"], [10,-6,"elder"], [0,5,"machine"], [14,-10,"quest_prop_steel_coil"]]:
			await stand(spot[0], spot[1] + distance)
			game.player.arm.rotation.x = -0.16
			await frames()
			check(game.focus == spot[2], "%s faces player at %.1fm" % [spot[2],distance])
	await stand(24, 28, -0.8)
	check(game.focus == "", "turning off the bin must release focus")
	await stand(14, -7, -0.8)
	check(game.focus == "", "empty space beside the coil cannot target it")
	await stand(14, -7)
	game.player.arm.rotation.x = 0.19
	await frames()
	check(game.focus == "", "empty sky above the coil cannot target it")
	game.player.look(Vector2(0, 500))
	await frames()
	check(absf(game.player.camera.global_basis.x.y) < 0.001, "looking down must keep the horizon level")

func _test_coil_clearance() -> void:
	# A visible prop between the camera and the elder must block the conversation.
	await stand(9.3, -8.8, -2.63)
	check(game.focus == "elder", "elder in clear view")
	game.errand.coil.position = Vector3(8, 0, -7.85)
	await frames(3)
	check(game.focus != "elder", "cannot talk through a steel coil")
	game.errand.sync("place", game.player)
	await frames(3)
	check(game.focus == "elder", "carried coil cannot obstruct conversation")
	await stand(8, -7.4)
	check(game.errand.on_mat(game.player, game.data.tuning.mat_radius), "north edge of mat is playable")
	var before: Vector3 = game.player.position
	game.errand.sync("turn_in", game.player)
	await frames(4)
	check(before.distance_to(game.player.position) < 0.02, "placing the coil cannot shove the player off the mat")
