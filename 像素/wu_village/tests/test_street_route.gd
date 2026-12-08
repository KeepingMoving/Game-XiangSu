extends "res://wu_village/tests/test_boot_route.gd"

const REFERENCE_VILLAGE := "res://wu_village/world/classic_village.tscn"
const POSES := {
	"01-street": Vector4(8.85, 0.04, -4.60, -0.25),
	"02-counter": Vector4(7.60, 0.04, -6.86, 0.03),
	"03-return": Vector4(10.95, 0.04, -5.50, 2.55),
	"05-lane": Vector4(9.85, 0.04, -5.38, -0.41),
	"06-dog": Vector4(10.35, 0.04, -4.05, -0.50),
}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	var reference := args.has("--reference")
	var entry: String = REFERENCE_VILLAGE if reference else ProjectSettings.get_setting_with_override("application/run/main_scene")
	if not ResourceLoader.exists(entry):
		_check(false, "configured game entry loads: " + entry)
		quit(1)
		return
	game = (load(entry) as PackedScene).instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(16)
	if not reference:
		_check(game.world.has_node("ShopExterior"), "Project Manager Run / F5 must open the art street; actual entry: " + entry)
		if failures:
			quit(1)
			return
	_check(game.mode == Game.Mode.TITLE, "opens the game title")
	await _shot("00-title")
	await _click(0)
	await _shot("00-service")
	await _movement_check()
	await _director()
	await _click(0)
	_check(game.state.paper == Rules.Paper.IN_HAND, "accept the real delivery")
	await _walk(Vector3(3.1, 0, 5.2))
	await _walk(Vector3(2.1, 0, -6.5))
	var clocks := {}
	if not _shots.is_empty():
		for shot_name: String in POSES:
			var pose: Vector4 = POSES[shot_name]
			game.player.relocate(Vector3(pose.x, pose.y, pose.z), pose.w)
			await _frames(12)
			await _shot(shot_name)
			clocks[shot_name] = {
				"player": str(game.player.global_position), "yaw": game.player.yaw,
				"camera": str(game.player.camera.global_transform), "fov": game.player.camera.fov,
				"elapsed": game.state.elapsed, "cash": game.state.cash,
				"logical_viewport": str(root.get_visible_rect().size),
				"capture_pixels": str(root.get_texture().get_image().get_size()), "entry": entry,
			}
		var manifest := FileAccess.open(_shots.path_join("cameras.json"), FileAccess.WRITE)
		manifest.store_string(JSON.stringify(clocks, "\t"))
		manifest.close()
		game.player.relocate(Vector3(2.1, 0.04, -6.5), -0.25)
		await _frames(8)
	if not reference:
		_check(game.player.find_child("CaneSocket", true, false) != null, "player visual carries the existing cane on the hand")
		var pose: Vector4 = POSES["05-lane"]
		game.player.relocate(Vector3(pose.x, pose.y, pose.z), pose.w)
		await _frames(12)
		var dog_face := game.player.camera.unproject_position(game.world.dog_at + Vector3.UP * 0.75)
		var sign_face := game.player.camera.unproject_position(game.world.targets[&"work_b"] + Vector3(0, 0.97, -0.30))
		_check(absf(dog_face.x - sign_face.x) > root.get_visible_rect().size.x * 0.047, "work sign clears the dog's silhouette in the review camera")
		game.player.relocate(Vector3(2.1, 0.04, -6.5), -0.25)
		await _frames(8)
	await _walk(Vector3(7.2, 0, -7.15))
	await _face_target(&"shop")
	await _interact()
	await _click(0)
	_check(game.state.cash == 60 and game.state.paper == Rules.Paper.DELIVERED, "one newspaper credits exactly 30")
	await _shot("04-delivery")
	await _interact()
	_check(not game._actions.has(&"deliver") and game.state.cash == 60, "revisiting the counter cannot pay twice")
	if game.mode == Game.Mode.PANEL:
		await _click(game.hud._active_buttons.size() - 1)
	await _walk(Vector3(3.1, 0, -6.5))
	await _walk(Vector3(2.1, 0, 5.4))
	await _director()
	await _click(0)
	await _board()
	_check(game.mode == Game.Mode.ENDING and game.state.reason == &"left", "can buy ticket and leave")
	await _click(0)
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 30, "can play again")
	game.queue_free()
	await _frames(4)
	if DisplayServer.get_name() != "headless":
		# Fixed-FPS test ticks can outrun the audio thread retiring the last UI and footstep WAVs.
		var audio_deadline := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < audio_deadline:
			await process_frame
	print("STREET ROUTE: %s assertions, %s failures" % [checks, failures])
	quit(1 if failures else 0)
