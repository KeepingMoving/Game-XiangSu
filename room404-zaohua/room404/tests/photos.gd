extends SceneTree

var root404: Variant
var directory := ""

func _initialize() -> void:
	call_deferred("_shoot")

func _shoot() -> void:
	directory = OS.get_cmdline_user_args()[0]
	root404 = load("res://room404/main.tscn").instantiate()
	root404.save_path = ""
	root.add_child(root404)
	var scene: Variant = root404
	var game: Variant = scene.game
	await _photo("01_menu")
	scene._action("start")
	if scene.tour:
		scene.tour.finish()
	await _photo("02_checkin")
	game._enter(2,[3],{})
	scene._sync()
	await _photo("03_vip",56)
	scene.hud.toggle_rules()
	await _photo("04_rules")
	scene.hud.toggle_rules()
	scene.hud.open_calendar()
	await _photo("05_calendar")
	scene.hud.close_overlay()
	game.shoot("tv")
	scene._sync()
	await _photo("06_receipt")
	game._enter(3,[12],{})
	scene._sync()
	game.act("green")
	scene._sync()
	await _photo("07_visitor")
	game.act("green")
	game.act("breaker")
	scene._sync()
	await _photo("08_dark")
	game._enter(5,[15],{})
	scene._sync()
	await _photo("09_reverse")
	game._enter(4,[4],{"text":"物业严正声明！举手机的阿姨是热心居委，请立即开灯，推绿门迎接！","is_fake":true,"override_door":""})
	scene.options.mobile = true
	scene._sync()
	await _photo("10_touch")
	scene.hud.toggle_rules()
	await _photo("11_touch_rules")
	scene.hud.toggle_rules()
	scene.options.mobile = false
	game.friends = {"tv_ghost":true,"guanyu":true,"mirror_me":true}
	game._enter(7,[],{})
	scene._sync()
	scene.player.yaw = PI
	scene.player.position = Vector3(-1.61,0,-.52)
	scene.player.yaw = PI + 0.40
	game.act("green")
	scene._sync()
	await _photo("12_boss")
	game.act("breaker")
	for i in 3:
		game.act("altar")
	scene._sync()
	await _photo("13_contract")
	for i in 12:
		game.shoot("contract")
	scene._sync()
	await _photo("14_win",78)
	root404.queue_free()
	for i in 8:
		await process_frame
	print("ROOM404 PHOTO PASS")
	quit()

func _photo(filename: String, frames := 34) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = directory.path_join(filename + ".png")
	var err := root.get_texture().get_image().save_png(path)
	if err != OK:
		push_error("Capture failed %s" % path)
	print(filename, " ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
