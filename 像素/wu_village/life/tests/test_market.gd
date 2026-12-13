extends SceneTree
## P1 的 market 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 market failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var path := "user://market_p1_"+str(Time.get_ticks_usec())
	await start_life(path)
	if not game.sites.has("market"):
		game.free()
		return
	var scene = game.sites.market
	await go(Vector3(-35,0,-21),PI)
	await target("shop")
	check(game.ui.page=="shop","Shop card")
	tap(KEY_1)
	await ticks(3)
	check(game.ui.page=="wares","Merchandise")
	tap(KEY_1)
	await ticks(2)
	check(game.ui.page=="buy","Price label")
	tap(KEY_1)
	await ticks(3)
	check(game.diary.state.balance==0 and game.diary.state.bag.is_empty(),"No free influence")
	game.ui.dismiss()
	var d = game.diary
	d.settle("tea","welcome")
	d.settle("event","E04")
	await target("shop")
	tap(KEY_1)
	tap(KEY_1)
	tap(KEY_1)
	await ticks(3)
	check(d.state.bag.get("C01")==1 and d.state.balance==5,"Exchange")
	if game.ui.opened(): game.ui.dismiss()
	tap(KEY_G)
	await ticks(3)
	check(game.sites.pond.dog.data.guard>59 and game.sites.pond.dog.data.owner!="dog" and d.state.bag.get("C01",0)==0,"Guard active")
	var guard = game.sites.pond.dog
	guard.data.guard = 0
	d.state.owned.T01 = true
	d.state.prefs.quick = "T01"
	tap(KEY_G)
	await ticks(32)
	check(guard.data.follow and guard.data.guard==0,"Whistle calls without guarding")
	var p: Vector3 = scene.boxes.BOXES[2][0]
	await go(p+Vector3.BACK*1.31)
	await target("old2")
	check(not scene.boxes.data.searched.has(2),"Short label")
	point(game.focus.spots.old2.p)
	key(KEY_E,true)
	key(KEY_D,true)
	await ticks(9)
	key(KEY_D,false)
	key(KEY_A,true)
	await ticks(9)
	key(KEY_A,false)
	await ticks(70)
	key(KEY_E,false)
	check(not scene.boxes.data.searched.has(2),"Motion cancels search")
	await go(p+Vector3.BACK*1.31)
	await target("old2",true)
	var thing: String = scene.boxes.finding(2)
	check(scene.boxes.data.searched.has(2) and d.state.bag.has(thing),"Search")
	var qty: int = d.state.bag[thing]
	game.free()
	await ticks(5)
	await start_life(path)
	await go(p+Vector3.BACK*1.31)
	await target("old2",true)
	check(game.diary.state.bag[thing]==qty,"No repeated pickup")
	await go(Vector3(72,0,-33))
	await target("trike")
	check(game.controls.driving,"Borrow")
	var start: Vector3 = game.feet
	key(KEY_S,true)
	await ticks(18)
	key(KEY_S,false)
	check(game.feet.distance_to(start)>2.5,"Trike moves")
	tap(KEY_E)
	await ticks(3)
	check(not game.controls.driving,"Exit trike")
	var counter: Vector3 = game.sites.market.FAVORS.cooler[1]
	await go(Vector3(counter.x,0,counter.z+1.28))
	await target("favor_cooler")
	check(game.item().get("task","")=="cooler","Take pitcher")
	var before: int = game.diary.state.total
	await go(Vector3(counter.x-1.4,0,counter.z+1.18))
	await target("handoff")
	check(game.item().is_empty() and game.diary.state.total==before+3,"Physical deposit")
	check(game.diary.state.people.get("r05",{}).get("bond",0)==35,"Daily favor bonus")
	game.free()
	finished = true
