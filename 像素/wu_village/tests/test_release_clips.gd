extends "res://wu_village/tests/test_local_life_route.gd"

const TICKS_PER_SECOND := 60.0
const EXIT_AFTER_FRAMES := 780
const APPROACH_OFFSETS := {
	&"cane": Vector3(0.69, 0.08, 3.05),
	&"shop": Vector3(-0.60, 0.08, 2.50),
	&"plaza": Vector3(-2.92, 0.08, -1.23),
}
const CLIP_TARGETS := {&"cane": &"cane", &"shop": &"shop", &"plaza": &"chicken"}

var _clip := &""


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--clip="):
			_clip = StringName(argument.trim_prefix("--clip="))
	if not APPROACH_OFFSETS.has(_clip):
		printerr("Choose one release clip with --clip=cane, --clip=shop, or --clip=plaza.")
		quit(2)
		return

	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	current_scene = game
	await _frames(22)
	_check(game.mode == Game.Mode.TITLE, "configured main scene starts at the normal title")
	await _pick(&"start")
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 30, "normal start button begins a fresh visit")

	var target: StringName = CLIP_TARGETS[_clip]
	var approach: Vector3 = game.world.targets[target] + APPROACH_OFFSETS[_clip]
	var bearing: Vector3 = game.world.targets[target] - approach
	game.player.relocate(approach, atan2(-bearing.x, -bearing.z))
	await _frames(10)
	var trim_start := Engine.get_process_frames()
	print("RELEASE CLIP FIXTURE ", _clip, " player approach=", approach,
		" before the trim; gameplay rules, cameras, HUD, and audio run normally")

	match _clip:
		&"cane":
			await _cane()
		&"shop":
			await _shop()
		&"plaza":
			await _plaza()

	var close_at := trim_start + EXIT_AFTER_FRAMES
	while Engine.get_process_frames() < close_at:
		await process_frame
	var trim_end := Engine.get_process_frames()
	print("RELEASE CLIP TRIM %s frames [%d, %d) with --fixed-fps 60; start=%.3fs duration=%.3fs" % [
		_clip, trim_start, trim_end, trim_start / TICKS_PER_SECOND,
		(trim_end - trim_start) / TICKS_PER_SECOND])
	print("WU_VILLAGE RELEASE CLIP %s: %d assertions, %d failures" % [_clip, checks, failures])
	game.queue_free()
	while is_instance_valid(game):
		await process_frame
	if DisplayServer.get_name() != "headless":
		var audio_deadline := Time.get_ticks_msec() + 180
		while Time.get_ticks_msec() < audio_deadline:
			await process_frame
	quit(1 if failures else 0)


func _cane() -> void:
	await _hold([KEY_W], 26)
	await _frames(34)
	await _open_on(&"cane")
	_check(game.state.debt == 0 and game.mode == Game.Mode.PANEL, "cane warning precedes the fine")
	await _frames(166)
	var farmer_start := game.farmer.global_position
	await _pick(&"take_cane")
	_check(game.state.debt == 200 and game.state.heat == 2 and game.state.carrying_cane
		and game.state.records.has(&"e01"), "stealing through the choice records E01 and the 200-yuan fine")
	_check(game.farmer.rules.phase == Chase.Phase.CHASE, "the normal sugarcane theft starts the pursuit")

	var player_start := game.player.global_position
	await _hold([KEY_D], 36)
	await _turn_toward(game.farmer.global_position, 26)
	await _hold([KEY_SHIFT, KEY_S], 145)
	_check(game.player.global_position.distance_to(player_start) > 2.0
		and game.farmer.global_position.distance_to(farmer_start) > 2.0, "player and chasing farmer both cross actual terrain")

	await _turn_toward(game.farmer.global_position, 28)
	await _hold([KEY_SHIFT, KEY_D], 115)
	await _turn_toward(game.farmer.global_position, 24)
	if game.mode == Game.Mode.PLAYING and game.state.heat >= 2:
		await _hold([KEY_S], 48)
	_check(game.state.debt == 200, "pursuit preserves the actual fine")


func _shop() -> void:
	await _hold([KEY_W], 27)
	await _frames(62)
	await _open_on(&"shop")
	await _frames(104)
	await _pick(&"menu_shop")
	await _frames(106)
	await _pick(&"view_water")
	_check(game.mode == Game.Mode.PANEL and game.state.cash == 30, "inspecting the ordinary water keeps the initial balance")
	await _frames(153)
	await _pick(&"buy_water")
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 29 and game.state.debt == 0
		and game.state.records.is_empty(), "buying ordinary water reduces the actual balance from 30 to 29")
	_check(game.hud._toast.visible and "已饮用矿泉水" in game.hud._toast_title.text
		and "本品确实普通" in game.hud._toast_message.text, "the real purchase receipt reports the ordinary water")
	await _frames(155)
	await _hold([KEY_S], 33)


func _plaza() -> void:
	await _hold([KEY_W], 23)
	await _frames(76)
	await _open_on(&"chicken")
	_check(game.mode == Game.Mode.PANEL and not game._events.has_warning(), "the chicken waits for its actual form submission")
	await _frames(209)
	await _pick(&"chicken")
	_check(game.mode == Game.Mode.PLAYING and game._events.has_warning()
		and game.world._event_props._warning.visible, "the chicken request shows the real warning ring and restores control")
	var before := game.player.global_position
	_check(_ground_distance(before, game._events.warning_center) < game._events.warning_radius,
		"the player starts the dodge inside the warning")
	await _frames(10)
	await _hold([KEY_SHIFT, KEY_S], 46)
	_check(game.mode == Game.Mode.PLAYING and game.player.global_position.distance_to(before) > 1.4
		and not game._events.has_warning() and game.state.records.has(&"e06")
		and game.state.incident_results.get(&"e06") == &"pulse_dodged", "sprinting out of the warning records an actual dodge")
	await _frames(157)
	await _hold([KEY_A], 26)
	await _turn_toward(game.world.targets[&"chicken"], 29)


func _open_on(id: StringName) -> void:
	_check(game.target == id, "the normal world interaction selects %s (got %s)" % [id, game.target])
	await _interact()


func _hold(keys: Array[Key], frames: int) -> void:
	for key: Key in keys:
		_key(key, true)
	await _frames(frames)
	for key: Key in keys:
		_key(key, false)
	await _frames(3)


func _turn_toward(at: Vector3, frames: int) -> void:
	var offset := at - game.player.global_position
	var heading := atan2(-offset.x, -offset.z)
	var angle := wrapf(game.player.yaw - heading, -PI, PI)
	for frame in frames:
		game.player.turn(Vector2(angle / frames, 0.0))
		await physics_frame


func _ground_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if condition:
		print("PASS ", label)
