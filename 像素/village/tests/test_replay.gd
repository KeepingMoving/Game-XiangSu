extends "res://village/tests/play_case.gd"

func exercise() -> void:
	for i: int in [1, 2, 0]:
		await talk([KEY_1, KEY_2, KEY_3][i])
		await deliver()
		check(game.run.snapshot().affinity == [32,35,31][i], "correct dialogue")
		if i == 0:
			await tap(KEY_2)
			await tap(KEY_2)
			check(game.hud.page == "summary", "a second 2 cannot quit from the summary")
			await click_option(2, true)
			check(game.hud.page == "summary", "double click cannot quit from the summary")
		else:
			await tap(KEY_1)
			if i == 1:
				await tap(KEY_1)
				check(game.hud.page == "offer" and not game.patrol.active, "a second 1 cannot gift")
				await frames(14)
				await tap(KEY_1)
				await test_hold_interruptions()
			game.patrol.elapsed = 10.8
			await stand(24, 28)
			game.patrol.elapsed = 10.8 + (4.6 if i == 2 else 0.0)
			await frames()
			key(KEY_E, true)
			await frames(45)
			key(KEY_E, false)
			await frames()
			check(game.run.snapshot().bin == "untouched", "interrupted")
			# At tick 71 the elder is looking the opposite way from the final verdict.
			game.patrol.elapsed = 10.8 + (4.6 if i == 1 else 0.0)
			key(KEY_SHIFT, true)
			key(KEY_E, true)
			await frames(71)
			check(is_equal_approx(game.hold.progress(), 71.0 / 72.0), "one tick before completing")
			check(game.errand.witness(game.player,game.data.tuning) == (i == 2), "witness before last tick")
			game.patrol.elapsed = 10.8 + (4.6 if i == 2 else 0.0)
			await frames(9)
			key(KEY_E, false)
			check(game.run.snapshot().bin == ("caught" if i == 1 else "safe"), "live witness")
			if i == 1:
				check(game.hud.page == "caught", "caught reaction")
				check(game.hud.footer.contains("收好后按 Tab"), "caught explains the order of closing and opening Tab")
				check(game.player.held.is_empty(), "caught popup releases held keys")
				await tap(KEY_SPACE)
			key(KEY_SHIFT, false)
			await tap(KEY_TAB)
			await tap(KEY_2)
		check(game.hud.page == "summary", "summary")
		await frames(14)
		var old: WeakRef = weakref(game)
		await tap(KEY_1)
		await frames(6)
		game = current_scene
		var state: Dictionary = game.run.snapshot()
		check(old.get_ref() == null and state.affinity == 10 and state.reputation == 0 and state.items.is_empty(), "clean restart")
		check(game.player.position.z > 209 and state.bin == "untouched" and state.step == "reply", "initial gate")


func test_hold_interruptions() -> void:
	await stand(24, 29.6)
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	await frames(15)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	key(KEY_E, true)
	await frames(1)
	check(game.focus == "bin" and game.player.velocity.z < -6.0, "sprinting through interaction range")
	check(not game.holding and game.hud.progress == 0.0, "no rummaging while coasting")
	key(KEY_E, false)
	for cause: String in ["release", "journal", "focus", "turn", "move", "out_of_range"]:
		await stand(24, 28)
		var before: Dictionary = game.run.snapshot()
		key(KEY_E, true)
		await frames(71)
		check(is_equal_approx(game.hold.progress(), 71.0 / 72.0), "armed before " + cause)
		match cause:
			"release":
				key(KEY_E, false)
			"journal":
				await tap(KEY_TAB)
				check(game.hud.page == "journal", "opened journal during hold")
				await tap(KEY_TAB)
			"focus":
				game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				await frames()
				game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
				if game.hud.page == "pause":
					await tap(KEY_ESCAPE)
			"turn":
				var motion := InputEventMouseMotion.new()
				motion.screen_relative = Vector2(PI / game.player.sensitivity, 0.0)
				Input.parse_input_event(motion)
				Input.flush_buffered_events()
			"move":
				key(KEY_D, true)
			"out_of_range":
				game.player.position.z = 30.0
		await frames()
		check(not game.holding and game.hold.progress() == 0.0 and game.hud.progress == 0.0, "cancel " + cause)
		check(game.run.snapshot() == before, "no cost or payout for " + cause)
		key(KEY_E, false)
		key(KEY_D, false)
