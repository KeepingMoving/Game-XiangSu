extends SceneTree
## P1 的 interrupt 验收，用非零退出码和运行时错误双重检查。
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

func mouse(pt: Vector2,down: bool,button:=MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = pt
	e.pressed = down
	root.push_input(e,true)

func point(p: Vector3) -> Vector2:
	var e := InputEventMouseMotion.new()
	e.position = game.eye.screen(p)
	e.relative = Vector2(8,3)
	root.push_input(e,true)
	return e.position

func target(id: String,hold:=false) -> void:
	await ticks(3)
	if not game.focus.spots.has(id):
		check(false,"Missing "+id)
		return
	point(game.focus.spots[id].p)
	await ticks(3)
	var count := 0
	while game.focus.target!=id and count<game.focus.nearby.size():
		tap(KEY_Z)
		await ticks(2)
		count += 1
	check(game.focus.target==id,"Expected "+id+" actual "+game.focus.target)
	key(KEY_E,true)
	if hold: await ticks(75)
	key(KEY_E,false)
	await ticks(2)

func go(p: Vector3,yaw:=0.0,tilt:=0.22) -> void:
	game.move_to(p)
	game.controls.velocity_y = 0
	game.eye.yaw = yaw
	game.eye.tilt = tilt
	await ticks(5)

func start_life(dir: String="") -> void:
	game = load("res://wu_village/life/life.tscn").instantiate()
	game.life_dir = dir
	root.add_child(game)
	await ticks(8)

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:

	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 interrupt failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var path := "user://wait_soup_"+str(Time.get_ticks_usec())
	await start_life(path)
	var s = game.sites.soup
	await go(Vector3(33,0,-9.7))
	s.watching = 37.95
	await ticks(9)
	check(not s.line.data.sent and not game.diary.state.news.is_empty() and "转寄" not in game.diary.state.news[0].line,"No premature transfer story")
	await go(Vector3(32.6,0,-7.5))
	await target("bag_leaf")
	await go(s.customer("cloud")+Vector3.BACK*1.1)
	await target("guest_cloud")
	check(s.line.data.left=="cloud","Leaf accepted early")
	await go(Vector3(33,0,-10))
	await target("seat1")
	await go(Vector3(33.64,0,-11.3))
	await target("seat2")
	await go(Vector3(33,0,-9.7))
	for i in 1000:
		await ticks(1)
		if s.data.stage=="across" and game.people.all[4].p.x>31.5: break
	check(s.data.stage=="across","Really carrying")
	await go(Vector3(36,0,-12))
	await ticks(5)
	check(s.data.stage=="return" and not s.line.data.soup,"Actor entering lane interrupts walk")
	await go(Vector3(33,0,-9.7))
	for i in 620:
		await ticks(1)
		if s.data.stage=="across" and game.people.all[4].p.x>31.6: break
	check(s.data.stage=="across","Retries")
	game.jump_time()
	check(s.data.stage=="return" and not s.line.data.soup and s.line.data.left=="cloud","No skipped delivery")
	await go(Vector3(0,0,4))
	var old: float = s.line.data.wait
	await ticks(60)
	check(is_equal_approx(old,float(s.line.data.wait)),"Freeze while outside area")
	game.free()
	await ticks(5)
	await start_life(path)
	s=game.sites.soup
	check(s.line.data.left=="cloud" and not s.line.data.soup,"Restart preserves bag")
	await go(Vector3(33,0,-9.7))
	await ticks(990)
	check(s.line.data.soup and s.line.data.left=="cloud","Retry after load")
	game.free()
	finished = true
