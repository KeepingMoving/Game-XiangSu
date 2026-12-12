extends SceneTree

var game: Node
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	start.call_deferred()

func start() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if not ResourceLoader.exists(path):
		printerr("FAIL missing playable main scene")
		quit(1)
		return
	game = load(path).instantiate()
	root.add_child(game)
	current_scene = game
	await frames(4)
	await exercise()
	await frames(2)
	if checks > 0 and failures == 0:
		print("PASS ", get_script().resource_path.get_file().get_basename().trim_prefix("test_"), " ", checks)
	else:
		failures += 1
	game.queue_free()
	await process_frame
	# --fixed-fps advances game time faster than the dummy audio thread.
	var drain_until := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < drain_until:
		OS.delay_msec(4)
		await process_frame
	quit(int(failures != 0))

func exercise() -> void:
	check(false, "test missing")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		printerr("FAIL ", message)
		failures += 1

func frames(count: int = 2) -> void:
	for i in count:
		await physics_frame

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code, true)
	key(code, false)
	await frames()

func click_option(index: int, double_click: bool = false) -> void:
	var p: Vector2 = root.get_final_transform() * game.hud.buttons[index - 1].get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = down
		event.double_click = double_click and down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await frames()


func stand(x: float, z: float, angle: float = 0.0) -> void:
	game.player.position = Vector3(x, 0.03, z)
	game.player.velocity = Vector3.ZERO
	game.player.pivot.rotation = Vector3(0, angle, 0)
	game.player.arm.rotation.x = -0.21
	await frames(5)

func talk(choice: Key) -> void:
	await stand(10, -3.7)
	await tap(KEY_E)
	await tap(choice)
	await tap(KEY_SPACE)

func deliver() -> void:
	await stand(0, 7.4)
	await tap(KEY_E)
	await stand(14, -7)
	await tap(KEY_Q)
	await stand(8, -5, -1.1)
	await tap(KEY_Q)
	await tap(KEY_E)
