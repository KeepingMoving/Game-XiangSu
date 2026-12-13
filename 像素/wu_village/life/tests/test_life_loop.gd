extends SceneTree
## P1 的 life_loop 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false

var game
func ticks(n: int) -> void:
	for i in n: await physics_frame

func key(k: int,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	root.push_input(e,true)

func tap(k: int) -> void:
	key(k,true)
	key(k,false)

func target(id: String) -> void:
	await ticks(2)
	if not game.focus.spots.has(id):
		check(false,"No such target "+id)
		return
	var cursor := InputEventMouseMotion.new()
	cursor.position = game.eye.screen(game.focus.spots[id].p)
	cursor.relative = Vector2(5,5)
	root.push_input(cursor,true)
	await ticks(3)
	check(game.focus.target==id,"Wanted "+id+" got "+game.focus.target)

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:

	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 life_loop failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var arrival = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(arrival)
	await ticks(2)
	check(arrival.buttons[0].text=="老槐庄" and arrival.buttons[3].text=="天上那桌","P1 and practice tickets")
	if failures:
		arrival.free()
		return
	var path := "user://p1_loop_"+str(Time.get_ticks_usec())
	arrival.life_dir = path
	arrival.transition_seconds = 0.0
	tap(KEY_ENTER)
	# 固定帧率只控制村钟。等待资源读入须使用同一台机器的实际时间。
	var deadline:=Time.get_ticks_msec()+45000
	while not root.has_node("Life") and is_instance_valid(arrival) and arrival.loading and Time.get_ticks_msec()<deadline:
		OS.delay_msec(2)
		await process_frame
	if not root.has_node("Life"):
		check(false,"主入口未在 45 秒内交出村庄")
		quit(1)
		return
	game = root.get_node("Life")
	await ticks(8)
	check(game.street.get_node("Houses").get_child_count()==56 and game.people.all.size()==21,"Actual old village")
	check(game.eye.mode=="third" and not game.ui.opened(),"Movement on arrival")
	var p: Vector3 = game.feet
	key(KEY_W,true)
	await ticks(5)
	key(KEY_W,false)
	await ticks(2)
	check(game.feet.z<p.z-0.24,"First valid movement")
	var stop: Vector3 = game.feet
	await ticks(10)
	check(game.feet.distance_to(stop)<0.04,"Stop on release")
	tap(KEY_V)
	await ticks(2)
	check(game.eye.mode=="first","Face view")
	tap(KEY_C)
	await ticks(2)
	check(game.eye.overview,"Whole yard")
	tap(KEY_C)
	tap(KEY_V)
	await ticks(5)
	for id in ["paper","rim","nest"]:
		await target(id)
		tap(KEY_E)
		await ticks(3)
		check(game.diary.state.world.square[id]>0,"Opening action "+id)
	await target("r01")
	tap(KEY_E)
	await ticks(1)
	var time: float = game.diary.state.elapsed
	await ticks(25)
	check(game.ui.opened() and game.diary.state.elapsed==time,"Frozen while talking")
	tap(KEY_1)
	await ticks(2)
	tap(KEY_ESCAPE)
	await ticks(4)
	check(game.diary.state.people.has("r01") and game.diary.state.elapsed>time,"Reply and leave")
	tap(KEY_M)
	await ticks(1)
	check(game.ui.page=="map","Map from entry")
	tap(KEY_ESCAPE)
	key(KEY_W,true)
	game.change_focus(false)
	var before: Vector3 = game.feet
	await ticks(4)
	game.change_focus(true)
	await ticks(5)
	check(game.feet.distance_to(before)<0.02,"Release on switch")
	game.sites.skills.choose()
	await ticks(4)
	check(game.ui.buttons[0].position.y>=165,"Options below two lines")
	game.ui.dismiss()
	game.free()
	finished = true
