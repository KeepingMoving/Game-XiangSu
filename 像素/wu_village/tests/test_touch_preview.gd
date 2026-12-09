extends SceneTree

const Game = preload("res://wu_village/session/village_game.gd")

var failures := 0
var checks := 0
var game: Game


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = scene.instantiate()
	game.profile_path = ""
	root.add_child(game)
	await _frames(24)
	_check(game.hud.touches != null, "launch test with --touch-preview")
	if game.hud.touches == null:
		quit(1)
		return
	game.hud._active_buttons[game._actions.find(&"start")].pressed.emit()
	await _frames(20)
	var touch := game.hud.touches
	var center := touch.center()
	var camera_start := game.player.yaw
	var start := game.player.position
	var look := Vector2(touch.size.x * 0.67, touch.size.y * 0.49)
	_contact(0, center + Vector2(3, 0), true)
	await _frames(14)
	_check(game.intent.move.is_zero_approx(), "C02 dead-zone input")
	_drag(0, center + Vector2(24, -78), Vector2(21, -78))
	_contact(1, look, true)
	_drag(1, look + Vector2(80, 0), Vector2(80, 0))
	_contact(2, touch._center(&"sprint"), true)
	_contact(2, touch._center(&"sprint"), false)
	await _frames(24)
	_check(game.intent.sprinting, "C03 sprint stays engaged while the move contact is held")
	_check(game.player.position.distance_to(start) > 0.8, "C02 parallel touch look and sprint move")
	_check(absf(wrapf(game.player.yaw - camera_start, -PI, PI)) > 0.07,
		"C02 right touch turns camera")
	_contact(3, touch._center(&"jump"), true)
	await _frames(6)
	_check(game.player.position.y > 0.13, "C02 third touch jumps while moving and looking")
	_contact(3, touch._center(&"jump"), false)
	_contact(0, center, false)
	_contact(1, look, false)
	await _frames(43)
	_check(game.intent.move.is_zero_approx() and not game.intent.sprinting
		and game.player.velocity.length() < 0.25, "C03 touch release and brake")
	_contact(4, center + Vector2(0, -60), true)
	_contact(5, touch._center(&"guide"), true)
	await _frames(5)
	_check(game.mode == Game.Mode.GUIDE and game.intent.move.is_zero_approx(), "C05 guide consumes contacts")
	_contact(5, touch._center(&"guide"), false)
	if game.mode != Game.Mode.GUIDE or game.hud._active_buttons.is_empty():
		quit(1)
		return
	game.hud._active_buttons[0].pressed.emit()
	await _frames(8)
	_drag(4, center + Vector2(0, -68), Vector2(0, -8))
	_check(game.mode == Game.Mode.PLAYING and game.intent.move.is_zero_approx(), "C05 no dragging a stale contact")
	_contact(6, center + Vector2(0, -60), true)
	await _frames(5)
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	await _frames(10)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	await _frames(4)
	_check(game.mode == Game.Mode.PAUSE and game.intent.move.is_zero_approx(), "C06 background resets controls")
	await _capture()
	await _shop_interaction()
	await _rope_interaction()
	await _map_interaction()
	print("WU_VILLAGE TOUCH PREVIEW: %d assertions, %d failures" % [checks, failures])
	game.queue_free()
	await _frames(8)
	quit(1 if failures else 0)


func _map_interaction() -> void:
	var map := game.hud.overlay.find_child("VillageMinimap", true, false) as Control
	_check(map != null and map.visible, "normal touch exploration shows map")
	if map == null:
		return
	var touch := game.hud.touches
	var footprint := map.get_global_rect()
	for action: StringName in touch.CIRCLES:
		var center: Vector2 = touch._center(action)
		var nearest := center.clamp(footprint.position, footprint.end)
		_check(center.distance_to(nearest) > touch._radius(action) + 4.0, "map clears full touch hit area " + action)
	var finance := game.hud._money_card.get_global_rect()
	_check(not map.get_global_rect().intersects(finance), "touch map clears finances")
	for action: StringName in [&"guide", &"pause"]:
		var center: Vector2 = touch._center(action)
		var nearest := center.clamp(finance.position, finance.end)
		_check(center.distance_to(nearest) > touch._radius(action) + 4.0, "finance clears full utility hit area " + action)
	var look := map.get_global_rect().get_center()
	var initial_yaw := game.player.yaw
	_contact(32, look, true)
	_drag(32, look + Vector2(80, 0), Vector2(80, 0))
	await _frames(10)
	_contact(32, look + Vector2(80, 0), false)
	_check(absf(wrapf(game.player.yaw - initial_yaw, -PI, PI)) > 0.05, "touch over map still rotates camera")


func _rope_interaction() -> void:
	var at := game.world.targets[&"red_rope"] + Vector3(-1.05, 0.08, 1.2)
	var toward := game.world.targets[&"red_rope"] - at
	game.player.relocate(at, atan2(-toward.x, -toward.z))
	await _frames(10)
	var touch := game.hud.touches
	var center := touch.center()
	var interaction := touch._center(&"interact")
	_check(game.target == &"red_rope", "M3 actual rope target on touch")
	_contact(20, center + Vector2(0, -41), true)
	_contact(21, interaction, true)
	await _frames(4)
	_contact(21, interaction, false)
	_check(game._inline_rope and not game.intent.move.is_zero_approx(),
		"M3 touch confirmation leaves first move contact active")
	_contact(21, interaction, true)
	await _frames(4)
	_contact(21, interaction, false)
	_check(game.state.records.has(&"e04") and game.intent.move.is_zero_approx(),
		"M3 touch confirm relocates and drops the old move contact")
	_contact(20, center, false)


func _contact(id: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)


func _drag(id: int, position: Vector2, difference: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = position
	event.relative = difference
	event.screen_relative = difference
	root.push_input(event, true)


func _capture() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--shot="):
			continue
		game.hud._active_buttons[0].pressed.emit()
		await _frames(8)
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(arg.trim_prefix("--shot="))
		_check(result == OK, "desktop-rendered touch layout")


func _shop_interaction() -> void:
	if game.mode == Game.Mode.PAUSE:
		await _tap_menu(&"back")
	game.player.relocate(game.world.shop_at + Vector3(-0.32, 0.08, 1.25), 0.0)
	await _frames(14)
	var interact_at := game.hud.touches._center(&"interact")
	_check(game.target == &"shop", "M2 mobile fixture faces the actual counter")
	_contact(10, interact_at, true)
	await _frames(5)
	_contact(10, interact_at, false)
	_check(game.mode == Game.Mode.PANEL, "M2 interaction touch opens the real counter")
	await _tap_menu(&"menu_shop")
	await _tap_menu(&"view_water")
	await _tap_menu(&"buy_water")
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 29,
		"M2 touch-simulated menu clicks buy water once")


func _tap_menu(action: StringName) -> void:
	var index := game._actions.find(action)
	if index < 0:
		_check(false, "M2 mobile menu action missing: " + action)
		return
	var button: Button = game.hud._active_buttons[index]
	var point := button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await _frames(5)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", message)
