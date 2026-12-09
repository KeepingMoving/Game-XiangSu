extends SceneTree

const Hud = preload("res://wu_village/ui/village_hud.gd")
const Run = preload("res://wu_village/session/village_run.gd")
const Game = preload("res://wu_village/session/village_game.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	var mobile := "--touch-preview" in OS.get_cmdline_user_args()
	hud.build(mobile, true)
	var roads: Array[Rect2] = [Rect2(-2, -20, 4, 40)]
	var roofs: Array[Rect2] = [Rect2(6, -9, 7, 8)]
	var shop := Vector3(8, 0, -3)
	var targets: Dictionary[StringName, Vector3] = {&"shop": shop}
	hud.configure_navigation(Rect2(-20, -20, 40, 40), roads, roofs, targets)
	hud.update_navigation(shop, Vector3.RIGHT, &"shop", shop, true, true)
	var map: Control = hud.overlay.find_child("VillageMinimap", true, false)
	_check(map != null and map.visible, "Map appears with surveyed geometry")
	if not map:
		hud.free()
		quit(1)
		return
	var state := Run.new()
	hud.refresh(state, "", "", true)
	_check(not hud._debt.visible and not hud._attention.visible,
		"A new arrival sees only the wallet and the quiet attention scale")
	_check(hud._help.get_theme_font_size("font_size") > hud._objective.get_theme_font_size("font_size"),
		"The immediate action has the strongest typographic emphasis")
	var stars := hud.overlay.find_child("Stars", true, false)
	var unlit: Texture2D = stars.get_child(0).texture
	state.apply(&"accept_papers")
	state.apply(&"deliver")
	state.apply(&"take_cane")
	hud.refresh(state, "小卖部", "", true)
	await process_frame
	await process_frame
	var ledger := hud._money_card.get_global_rect()
	_check(ledger.encloses(hud._clock.get_global_rect()) and ledger.encloses(hud._money.get_global_rect()) and
		ledger.encloses(hud._debt.get_global_rect()) and not ledger.intersects(map.get_global_rect()),
		"Time, cash and active debt share a strip clear of the map")
	var task_card: Control = hud._street.get_node("%TaskCard")
	var attention_card: Control = hud._street.get_node("%AttentionCard")
	_check(attention_card.position.y >= task_card.position.y + task_card.size.y and
		attention_card.size.x < task_card.size.x and hud._attention.is_visible_in_tree(),
		"The warning sits below the current task and labels active heat")
	_check(stars.get_child_count() == 4, "Wanted strip always has four individual stars")
	_check(stars.get_child(0).texture != unlit and stars.get_child(0).texture == stars.get_child(1).texture and
		stars.get_child(2).texture == unlit and stars.get_child(3).texture == unlit, "Two heat points light precisely two stars")
	_check(hud._money.text.contains("60") and hud._debt.text.contains(str(Run.CANE_FINE)), "Both amounts reflect the run")
	_check(hud._attention.text != "普通游客" and hud._debt.get_theme_color("font_color").r >
		hud._debt.get_theme_color("font_color").g * 1.6, "An active fine reads as a warning even between pursuit phases")
	_check(hud._clock.text == "16:00", "Clock reads the simulated minute")
	_check(hud._prompt_frame.visible and hud._prompt.text.contains("小卖部"), "Valid aim reveals the context prompt")
	var cane_slot: Control = hud.overlay.find_child("CaneSlot", true, false)
	_check(cane_slot.is_visible_in_tree(), "Held cane appears as an inventory slot")
	var arrow: TextureRect = map.get_node("PlayerArrow")
	var mark: Vector2 = map.call("project_world", Vector3(8, 0, -3))
	_check((arrow.position + arrow.size / 2).distance_to(mark) <= 1.5, "Player occupies the surveyed shop location")
	var metres_to_pixels := (minf(map.size.x, map.size.y) * 0.5 - 18.0) / Vector2(20, 20).length()
	_check(mark.distance_to(map.size * 0.5 + Vector2(8, -3) * metres_to_pixels) < 1,
		"East and north project to the surveyed position within two logical pixels")
	_check(map.get("goal_id") == &"shop" and hud._destination.text.contains("小卖部"),
		"Map highlight and skinned task card refer to the same destination")
	_check(absf(angle_difference(arrow.rotation, PI / 2)) < 0.001, "East-facing player rotates arrow clockwise")
	var terrain: Image = map.get_node("Terrain").texture.get_image()
	var center := terrain.get_size() / 2
	_check(terrain.get_pixelv(center) != terrain.get_pixelv(center + Vector2i(-16, 0)),
		"A north–south road changes the terrain at the corresponding location")
	var inventory := hud.overlay.find_child("Inventory", true, false) as Control
	_check(Rect2(Vector2.ZERO, hud.overlay.size).encloses(inventory.get_global_rect()), "Inventory fits viewport")
	var hints := hud.overlay.find_child("Hints", true, false) as Control
	_check(hints.is_visible_in_tree() != mobile, "Only desktop shows keyboard hints")
	if mobile:
		var touch := hud.touches
		for action: StringName in touch.CIRCLES:
			_check(touch.action_at(touch._center(action)) == action, "Touch center still routes " + str(action))
			_check(not map.get_global_rect().has_point(touch._center(action)), "Map clears " + str(action))
	state.apply(&"return_cane")
	hud.refresh(state, "", "", false)
	_check(not cane_slot.is_visible_in_tree() and not hud._prompt_frame.visible, "Spent item and stale aim disappear")
	_check(not mobile or not hud.touches.visible, "Modal input hides world contacts")
	hud.free()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--world-shot="):
			await _world_shot(arg.trim_prefix("--world-shot="))
	print("STREET HUD: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _world_shot(path: String) -> void:
	var entry: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
	var scene := load(entry) as PackedScene
	var game := scene.instantiate() as Game
	game.profile_path = ""
	root.add_child(game)
	for i in 6:
		await physics_frame
	game.hud._active_buttons[game._actions.find(&"start")].pressed.emit()
	for i in 6:
		await physics_frame
	game.state.apply(&"accept_papers")
	game.player.relocate(Vector3(7.60, 0.04, -6.86), 0.03)
	for i in 14:
		await physics_frame
	# Photograph normal counter exploration after the initial input tutorial closes.
	for i in 420:
		if not game.hud._toast.is_visible_in_tree():
			break
		await physics_frame
	_check(not game.hud._toast.is_visible_in_tree(), "The first-arrival receipt clears on its normal timer")
	_check(game.hud._prompt_frame.is_visible_in_tree(), "Counter photograph has the legal aim prompt")
	_check(game.hud._street.get_node("%PaperSlot").is_visible_in_tree(), "Counter photograph shows the carried delivery")
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame.save_png(path) == OK, "Rendered street HUD saved at " + str(frame.get_size()))
	print("STREET HUD FRAME ", frame.get_size(), " ", path)
	if game.hud.touches:
		await _touch_delivery(game)
	game.queue_free()
	# The audio server retires playback on its own thread after the modal closes.
	var deadline := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await process_frame


func _touch_delivery(game: Game) -> void:
	var touch := game.hud.touches
	var point: Vector2 = touch._center(&"interact")
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 3
		event.position = point
		event.pressed = down
		root.push_input(event, true)
		await physics_frame
	await physics_frame
	_check(game.mode == Game.Mode.PANEL and not touch.visible, "Legal interaction opens the shop and hides world controls")
	var index := game._actions.find(&"deliver")
	_check(index >= 0, "Shop exposes the actual delivery")
	if index < 0:
		return
	var button: Button = game.hud._active_buttons[index]
	point = button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.global_position = point
		click.pressed = down
		root.push_input(click, true)
	for i in 4:
		await physics_frame
	_check(game.mode == Game.Mode.PLAYING and game.state.cash == 60 and
		not game.hud._street.get_node("%PaperSlot").is_visible_in_tree(), "One delivery consumes paper and credits 30")
	var move := InputEventScreenTouch.new()
	move.index = 0
	move.pressed = true
	move.position = touch.center() + Vector2(0, -48)
	root.push_input(move, true)
	await physics_frame
	_check(not game.intent.move.is_zero_approx(), "Skinned joystick claims movement")
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	for i in 2:
		await physics_frame
	_check(game.mode == Game.Mode.PAUSE and game.intent.move.is_zero_approx() and not touch.visible,
		"Returning to the app pauses and clears the held stick")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", message)
