extends SceneTree
## P1 的 vignettes 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 vignettes failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	await start_life("user://stories_"+str(Time.get_ticks_usec()))
	for key in ["parking","movie","school","dragon","soup"]:
		if not game.sites.has(key):
			check(false,"Missing "+key)
			game.free()
			return
	var notices: Dictionary = game.diary.state.receipts
	await go(Vector3(30,0,9.95),PI)
	await target("chalk")
	await target("wall")
	await ticks(214)
	check(not notices.has("event/E02"),"Parking not enough without nest")
	await go(Vector3(32.8,0,9.35),PI)
	await target("quiet")
	await ticks(50)
	check(not notices.has("event/E02"),"Settle two seconds")
	await ticks(162)
	check(notices.has("event/E02"),"Parked vertically with cat")
	await go(Vector3(76,0,-77))
	await target("screen")
	await target("pinhole")
	await ticks(130)
	check(not notices.has("event/E03"),"Seats too bright")
	await target("clip")
	await ticks(56)
	await target("clip")
	await ticks(60)
	check(not notices.has("event/E03"),"Reset before 240 steps")
	await target("clip")
	await ticks(155)
	check(notices.has("event/E03"),"Audience and glow")
	await go(Vector3(39,0,-66))
	await target("umbrella0")
	await go(Vector3(43.8,0,-66))
	await target("umbrella2")
	await ticks(245)
	check(not notices.has("event/E04"),"Shadow stopped in a gap")
	await go(Vector3(41.4,0,-66))
	await target("umbrella1")
	await ticks(368)
	check(notices.has("event/E04"),"Shadow reached school")
	await go(Vector3(-16,0,26.2))
	await target("drying")
	await ticks(76)
	await target("crease")
	await ticks(216)
	check(not notices.has("event/E08"),"Can't dry outside wind path")
	await target("sniff")
	await ticks(300)
	check(notices.has("event/E08"),"Stable paper dragon")
	var soup = game.sites.soup
	await go(Vector3(33,0,-10.03))
	await ticks(95)
	check(soup.data.started and not soup.line.data.soup,"Aunt sees queue")
	await target("seat1")
	key(KEY_W,true)
	await ticks(10)
	key(KEY_W,false)
	await ticks(3)
	await target("seat2")
	await go(Vector3(35,0,-12))
	await ticks(2200)
	check(not soup.line.data.soup,"Blocked on actual route")
	await go(Vector3(33,0,-9.75))
	await ticks(930)
	check(soup.line.data.soup and not notices.has("event/E14"),"Crossed but no bags")
	await go(soup.bag_at("leaf")+Vector3.BACK*1.0)
	await target("bag_leaf")
	await go(soup.customer("feather")+Vector3.BACK*1.1)
	await target("guest_feather")
	check(game.item().get("id")=="leaf","Wrong guest refuses")
	await go(soup.customer("cloud")+Vector3.BACK*1.1)
	await target("guest_cloud")
	check(soup.line.data.left=="cloud" and game.item().is_empty(),"Delivered once")
	await go(soup.bag_at("comb")+Vector3.BACK*1.05)
	await target("bag_comb")
	await go(soup.customer("feather")+Vector3.BACK*1.1)
	await target("guest_feather")
	await ticks(4)
	check(notices.has("event/E14") and notices.size()==5,"Five real scenes")
	await go(Vector3(76,0,-76.7))
	await ticks(6)
	check(game.sites.movie.has_node("BallPoster"),"Ball projection memory")
	check(game.sites.school.board.get_child_count()>=10,"Nine handwritings optional")
	check(game.sites.dragon.has_node("WindowPaper"),"Window decoration")
	game.free()
	finished = true
