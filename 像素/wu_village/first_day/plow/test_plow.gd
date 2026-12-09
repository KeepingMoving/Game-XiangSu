extends SceneTree

const WEST_FIELD := preload("res://wu_village/first_day/plow/plow.tscn")
const Plow = preload("res://wu_village/first_day/plow/plow.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var field := _fresh_field()
	var start := field.waypoint()
	var narrow := field.get_node("NarrowBank").global_position as Vector3
	var wide := field.get_node("WideStone").global_position as Vector3
	_check(field.primary_hint(start + Vector3.RIGHT*8).is_empty(), "cannot take flag from beyond reach")
	field.primary(start)
	_check(field.waypoint().is_equal_approx(wide), "taking the flag tracks the wide headland")
	field.tick_activity(1.0/60.0, 540, narrow)
	field.primary(narrow)
	_check(not field.is_finished() and field.primary_hint(narrow) == "在窄埂试桩", "narrow warning allows recovery")
	field.tick_activity(1.0/60.0, 540, wide)
	field.primary(wide)
	_check(field.primary_hint(wide) == "踩实红桩", "beast turns before the share arrives")
	for frame in 100:
		field.tick_activity(1.0/60.0, 599, wide)
	field.primary(wide)
	_check(not field.is_finished() and field.secondary_hint(wide).is_empty(), "committed turn takes time")
	for frame in 150:
		field.tick_activity(1.0/60.0,600,wide)
	_check(field.result_text().begins_with("齐垄") and field.get_node("Art/Seeds").visible,
		"wide turn already committed remains full over closing time")
	_check(field.get_node("Art/OuterFurrow").visible and not field.get_node("Art/Hoe").visible,
		"only finished outer furrow leaves beans")
	field.primary(start)
	field.secondary(start)
	_check(field.result_text().begins_with("齐垄") and not field.get_node("Art/Flag").visible, "review is idempotent")
	field.free()

	field = _fresh_field()
	field.primary(start)
	field.secondary(narrow)
	_check(field.result_text().contains("你喊停") and field.get_node("Art/Hoe").visible, "calling stop records who helped")
	field.tick_activity(1,600,start)
	_check(not field.get_node("Art/Seeds").visible, "unfinished soil never plants beans")
	field.free()

	field = _fresh_field()
	field.primary(start)
	field.tick_activity(0.1,540,start + Vector3.RIGHT*9)
	_check(field.result_text().contains("大爷自己") and not field.get_node("Art/Flag").visible,
		"walking away returns the original flag to the farmer")
	field.free()

	field = _fresh_field()
	field.tick_activity(0.1,599,start)
	_check(not field.is_finished(), "available before ten")
	field.tick_activity(0.1,600,start)
	_check(field.result_text().begins_with("半垄") and field.primary_hint(start) == "查看犁沟",
		"absent at ten leaves only the half furrow to inspect")
	field.free()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--views="):
			await _capture_from_village(argument.trim_prefix("--views="))
	print("WEST FIELD: %d assertions, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _fresh_field() -> Plow:
	var field := WEST_FIELD.instantiate() as Plow
	field.position = Vector3(-17.4,0,-13.8)
	root.add_child(field)
	return field


func _capture_from_village(directory: String) -> void:
	var packed: PackedScene = load(ProjectSettings.get_setting_with_override("application/run/main_scene"))
	var game = packed.instantiate()
	root.add_child(game)
	await _frames(8)
	var index: int = game._actions.find(&"morning")
	_check(index >= 0, "production title opens the morning route")
	if index < 0:
		game.free()
		return
	game.hud._active_buttons[index].pressed.emit()
	await _frames(40)
	var field: Plow = game.morning.field
	game.player.relocate(Vector3(-14.70,.07,-10.45),1.03)
	await _frames(42)
	await _shot(directory, "01-headland")
	game.player.relocate(field.get_node("FlagStake").global_position + Vector3.UP*.06,1.03)
	await _frames(8)
	_use()
	await _frames(22)
	game.player.relocate(field.get_node("NarrowBank").global_position + Vector3(.88,.06,.12),2.1)
	game.player.turn(Vector2(0,.16))
	await _frames(10)
	_use()
	await _frames(9)
	await _shot(directory, "02-narrow-edge")
	game.player.relocate(field.get_node("WideStone").global_position + Vector3(.94,.06,.08),1.64)
	game.player.turn(Vector2(0,.13))
	await _frames(90)
	_use()
	await _frames(26)
	await _shot(directory, "03-turn")
	await _frames(152)
	_check(field.result_text().begins_with("齐垄"), "production controls completed a wide turn")
	await _shot(directory, "04-beans")
	game.queue_free()
	await _frames(6)


func _use() -> void:
	for pressed: bool in [true,false]:
		var action := InputEventKey.new()
		action.keycode = KEY_E
		action.physical_keycode = KEY_E
		action.pressed = pressed
		Input.parse_input_event(action)
		Input.flush_buffered_events()


func _frames(n: int) -> void:
	for frame in n:
		await physics_frame


func _shot(directory: String, label: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame.save_png(directory.path_join(label + ".png")) == OK, "capture " + label)


func _check(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: "+reason)
