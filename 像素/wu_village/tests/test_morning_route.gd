extends SceneTree

const Entry = preload("res://wu_village/first_day/production_game.gd")
const Fishing = preload("res://wu_village/first_day/fishing/fishing.gd")

var game: Entry
var failed := 0
var checks := 0
var mobile := false
var shots := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	mobile = OS.get_cmdline_user_args().has("--touch-preview")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	game = (load(entry) as PackedScene).instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(8)
	await _shot("00-cover")
	_check(game._actions[0] == &"morning" and game.hud._active_buttons[0].get_meta(&"action_id") == &"morning"
			and game.hud._screen.get_node("Content/Timetable/Time").text == ProjectSettings.get_setting("application/config/version"),
			"the ordinary front door shows this build and defaults to the new village")
	await _click(&"morning")
	_check(game.morning != null and game.state.minute() == 480, "cover opens at 08:00")
	if not game.morning:
		quit(1)
		return
	var field = game.morning.field
	var river := game.morning.pond as Fishing
	_check(not game.world.get_node("NorthernHills").visible and not game.world.get_node("FarHouses/Roofline").visible,
			"classic northern scenery does not obstruct the morning river")
	await _walk(Vector3(-15.7, 0, 0))
	await _walk(field.waypoint())
	_face(field.global_position + Vector3(-6, 0, -1))
	await _frames(10)
	await _shot("01-west-field")
	await _act()
	await _walk(field.get_node("NarrowBank").global_position)
	await _act()
	_check(not field.is_finished(), "narrow turn can be corrected")
	await _walk(field.get_node("WideStone").global_position)
	await _act()
	await _frames(145)
	_check(field.is_finished() and field.result_text().contains("齐垄"), "complete field via movement and input")
	_face(field.global_position + Vector3(-5, 0, -2))
	await _frames(6)
	await _shot("02-furrows")
	await _walk(Vector3(-15.1, 0, -20.0))
	await _walk(Vector3(-14.95, 0, -22.05))
	await _walk(Vector3(-12.7, 0, -22.02))
	await _walk(river.get_node("BorrowRod").global_position)
	_face(river.get_node("MoonWater").global_position)
	await _frames(8)
	await _shot("03-river-bank")
	await _act()
	await _walk(river.get_node("MoonCast").global_position)
	_face(river.get_node("MoonWater").global_position)
	await _act()
	for frame in 260:
		if river.is_reeling():
			break
		await physics_frame
	var gauge: Control = game.hud.get("reel_gauge") as Control
	if not river.is_reeling() or not is_instance_valid(gauge):
		_check(false, "casting from the reachable bank starts the reeling challenge")
		game.queue_free()
		await _frames(5)
		quit(1)
		return
	await _frames(2)
	var view := root.get_visible_rect().size
	var bounds := gauge.get_global_rect()
	_check(gauge.is_visible_in_tree() and bounds.get_center().x > view.x * 0.5
			and Rect2(Vector2.ZERO, view).encloses(bounds), "reel gauge fits the right side")
	_check(river.catch_kind == Fishing.Catch.NONE and not river.get_node("ShadowRay").visible
			and not river.get_node("Sandal").visible, "nothing identifies the catch at the bite")
	var start_hook := float(river.reel_state()["hook"])
	_hold_hook(true)
	await _frames(11)
	_check(float(river.reel_state()["hook"]) > start_hook, "held action lifts the hook")
	game._guide()
	var frozen := river.reel_state().duplicate()
	await _frames(12)
	_check(frozen == river.reel_state() and not gauge.is_visible_in_tree(), "guide freezes fishing and hides gauge")
	_hold_hook(false)
	await _click(&"back")
	await _frames(16)
	_check(float(river.reel_state()["hook"]) < float(frozen["hook"]), "released action lets the hook sink")
	await _shot("04-river-reel")
	var held := false
	for frame in 1200:
		if not river.is_reeling():
			break
		var values := river.reel_state()
		var lift := float(values["hook"]) < float(values["center"])
		if lift != held:
			_hold_hook(lift, true)
			held = lift
		await physics_frame
	if held:
		_hold_hook(false, true)
	await _frames(3)
	_check(river.stage == Fishing.Stage.LANDED and not gauge.is_visible_in_tree()
			and river.catch_kind != Fishing.Catch.NONE, "real held inputs land and reveal this catch")
	_check(is_instance_valid(river.revealed_model()) and river.revealed_model().is_visible_in_tree(), "landed catch appears in the scene")
	await _shot("05-river-reveal")
	await _frames(90)
	await _act(true)
	await _frames(90)
	_check(river.is_finished() and river.player_finished, "player decides the landed catch's fate")
	_check(game.state.cash == 30 and game.morning.record().contains("齐垄"), "one morning and two legible outcomes")
	_check(game._profile.vouchers == 2, "helping with field and landing the first catch pays each job once")
	game._guide()
	var paused := game.state.elapsed
	await _frames(12)
	_check(game.state.elapsed == paused and game.mode == game.Mode.GUIDE, "records pause the clock")
	await _shot("06-record")
	await _click(&"back")
	var first_catch := river.result_text()
	await _walk(river.get_node("BorrowRod").global_position)
	await _act(true)
	_check(river.is_finished() and river.is_angling() and river.result_text() == first_catch,
			"the same morning offers a second rod while keeping the first result")
	game._pause()
	await _click(&"ask_retry")
	await _click(&"retry")
	_check(not game.morning.field.is_finished() and not game.morning.pond.is_finished(), "retry replaces both sites")
	game.state.elapsed = 239.99
	await _frames(3)
	_check(game.morning.field.result_text().contains("半垄"), "10:00 without a visitor")
	game.state.elapsed = 359.99
	await _frames(3)
	_check(game.morning.pond.is_finished() and game.morning.pond.result_text().contains("建国"), "11:00 without a visitor")
	game._pause()
	await _click(&"ask_title")
	await _click(&"menu")
	_check(not game.morning and game.mode == game.Mode.TITLE, "return to ordinary cover")
	await _click(&"start")
	_check(not game.morning and game.state.minute() == 960, "ordinary 16:00 entry still opens")
	_check(game.world.get_node("NorthernHills").visible and game.world.get_node("FarHouses/Roofline").visible,
			"switching to afternoon restores its northern hills and houses")
	game._title()
	await _frames(8)
	game.queue_free()
	await _frames(8)
	print("MORNING ROUTE: %d checks, %d failures, touch=%s" % [checks, failed, mobile])
	quit(1 if failed else 0)


func _click(action: StringName) -> void:
	var index := game._actions.find(action)
	if index < 0:
		_check(false, "missing menu action " + str(action))
		return
	game.hud._active_buttons[index].pressed.emit()
	await _frames(4)


func _act(secondary := false) -> void:
	if mobile:
		var action := &"secondary" if secondary else &"interact"
		var touch_at: Vector2 = game.hud.touches._center(action)
		var available: bool = game.hud.touches.action_at(touch_at) == action
		_check(available, "touch action available: " + str(action))
		if not available:
			return
		_touch(touch_at, true)
		await _frames(2)
		_touch(touch_at, false)
	else:
		var code := KEY_F if secondary else KEY_E
		_key(code, true)
		await _frames(2)
		_key(code, false)
	await _frames(3)


func _walk(at: Vector3) -> void:
	_face(at)
	if mobile:
		var center: Vector2 = game.hud.touches.center()
		_touch(center, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 1
		drag.position = center + Vector2.UP * 40.0
		drag.relative = Vector2.UP * 40.0
		drag.screen_relative = drag.relative
		root.push_input(drag, true)
	else:
		_key(KEY_W, true)
	var distance := INF
	for tick in 420:
		var offset := at - game.player.global_position
		distance = Vector2(offset.x, offset.z).length()
		if distance < 0.38:
			break
		if tick % 6 == 0:
			_face(at)
		await physics_frame
	if mobile:
		_touch(game.hud.touches.center(), false)
	else:
		_key(KEY_W, false)
	await _frames(14)
	_check(distance < 0.45, "walk to %s (remaining %.2f)" % [at, distance])


func _hold_hook(down: bool, mouse := false) -> void:
	if mobile:
		_touch(game.hud.touches._center(&"interact"), down)
	elif mouse:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		button.position = root.get_visible_rect().get_center()
		root.push_input(button, true)
	else:
		_key(KEY_E, down)


func _face(at: Vector3) -> void:
	var offset := at - game.player.global_position
	var heading := atan2(-offset.x, -offset.z)
	game.player.turn(Vector2(wrapf(game.player.yaw - heading, -PI, PI), 0))


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 1
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _shot(label: String) -> void:
	if shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(shots.path_join(label + ".png")) == OK, "save " + label)


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failed += 1
		printerr("FAIL morning route: ", label)
