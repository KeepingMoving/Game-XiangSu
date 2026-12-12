extends SceneTree
## The travel ticket moves over stationary controls. These events exercise the real hit targets.
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures += 1


func _tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _run() -> void:
	var page = load("res://wu_village/arrival/arrival.tscn").instantiate()
	page.session = load("res://wu_village/morning/session.gd").new("user://ticket_" + str(Time.get_ticks_usec()))
	root.add_child(page)
	await process_frame
	var targets: Array[Rect2] = []
	for row: Button in page.buttons:
		targets.append(row.get_global_rect())
		_check(row.size == Vector2(320,68), "Travel ticket hit area")
	var slip := page.get_node_or_null("Menu/TravelTicket") as Panel
	_check(slip != null and slip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Ticket must not intercept the mouse")
	_tap(KEY_UP)
	_tap(KEY_DOWN)
	_tap(KEY_DOWN)
	_check(page.selection == 1, "Repeat keys must move one shared focus")
	await create_timer(0.22).timeout
	for i: int in targets.size():
		_check(targets[i] == page.buttons[i].get_global_rect(), "Selection moved a hit target")
	if slip:
		_check(slip.get_global_rect() == targets[1], "Ticket did not settle on focus")
	_tap(KEY_UP)
	var motion := InputEventMouseMotion.new()
	motion.position = targets[1].end - Vector2(14, 34)
	motion.relative = Vector2(8, 3)
	root.push_input(motion, true)
	_check(page.selection == 1, "Hover at ticket stub")
	_tap(KEY_UP)
	_check(page.selection == 0, "Keyboard must take over from a stationary cursor")
	motion.position.x -= 8
	motion.relative = Vector2(-8, 0)
	root.push_input(motion, true)
	_check(page.selection == 1, "Motion within a hovered row must recover mouse focus")
	var click := InputEventMouseButton.new()
	click.position = motion.position
	click.button_index = MOUSE_BUTTON_LEFT
	for down: bool in [true,false]:
		click.pressed = down
		root.push_input(click,true)
	_check(page.help.visible and not page.loading, "Click through animation")
	_tap(KEY_ESCAPE)
	_check(page.menu.visible and page.selection == 1, "Guide must restore focus")
	page.free()
	if not failures:
		print("PASS travel ticket geometry, keyboard, mouse and guide")
	quit(int(failures > 0))
