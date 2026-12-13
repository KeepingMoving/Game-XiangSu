extends SceneTree
## P1 的 return_visits 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 return_visits failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var dir := "user://repeat_murals_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var soup = game.sites.soup
	await go(Vector3(33,0,-10))
	soup.seats[0].position.z = -11.15
	soup.seats[1].position.z = -12.85
	check(soup.space_mm()==1200 and soup._sweep(soup.START,soup.END),"Only exact width")
	soup.seats[0].position.z = -11.151
	check(soup.space_mm()==1199 and not soup._sweep(soup.START,soup.END),"One millimeter too narrow blocks")
	await go(Vector3(30,0,9.95),PI)
	await target("chalk")
	await go(Vector3(26.57,0,8.16),PI)
	await target("roll")
	await go(Vector3(30,0,8.93))
	await target("ground")
	await go(Vector3(33,0,9),PI)
	await target("quiet")
	await ticks(304)
	check(game.sites.parking.data.method=="影子","Tilt alternative")
	await go(Vector3(30,0,9.95),PI)
	await target("chalk")
	tap(KEY_1)
	await ticks(5)
	await target("chalk")
	await go(Vector3(26.1,0,8.35),PI)
	await target("roll")
	await target("coilspot")
	await go(Vector3(33,0,9),PI)
	await target("quiet")
	await ticks(370)
	check(game.sites.parking.data.method=="空卷" and game.sites.parking.data.routes.has("影子"),"Actual spot, not unused shade")
	await go(Vector3(76,0,-77))
	await target("screen")
	await target("pinhole")
	await target("clip")
	await go(Vector3(77.5,0,-76.2))
	await target("stars")
	await ticks(140)
	check(game.sites.movie.data.method=="星空","Stars alternative")
	await go(Vector3(39,0,-66))
	await target("umbrella0")
	await go(Vector3(43.8,0,-66))
	await target("umbrella2")
	await target("umbrella2")
	await go(Vector3(41.4,0,-66))
	await target("umbrella1")
	await ticks(460)
	check(game.sites.school.data.method=="早摊","Breakfast alternative")
	await go(Vector3(-16,0,26.2))
	await target("drying")
	await go(Vector3(-17.7,0,28.22))
	await target("basin")
	await go(Vector3(-15.3,0,26.6))
	await target("sniff")
	await ticks(330)
	check(game.sites.dragon.data.method=="布坡","Slope alternative")
	await go(Vector3(35.36,0,-7.35))
	await target("awning")
	await go(Vector3(36.67,0,-8.70))
	await target("cheese")
	await ticks(900)
	check(soup.line.data.soup,"Side door")
	soup.line.clock(180-soup.line.data.wait)
	await ticks(5)
	check(soup.line.data.sent and not soup.data.done and not game.diary.state.receipts.has("event/E14"),"Transfer not complete")
	await go(soup.bag_at("leaf")+Vector3.FORWARD*1.25,PI)
	await target("bag_leaf")
	check(game.item().get("uid")=="luggage:leaf","Recovered from store")
	game.free()
	await ticks(3)
	await start_life(dir)
	soup = game.sites.soup
	check(soup.line.data.left=="hand" and game.item().get("uid")=="luggage:leaf","Resume after collection")
	await go(soup.customer("cloud")+Vector3.BACK*1.25)
	await target("guest_cloud")
	await go(soup.bag_at("comb")+Vector3.FORWARD,PI)
	await target("bag_comb")
	await go(soup.customer("feather")+Vector3.BACK*1.25)
	await target("guest_feather")
	await ticks(7)
	check(soup.catcher.visible and soup.has_node("Tracks") and soup.get_node("Tracks").visible,"Show both physical changes immediately")
	check(soup.data.done and soup.data.routes.has("过顶") and soup.data.routes.has("侧门"),"Keep both methods")
	game.free()
	await ticks(3)
	await start_life(dir)
	for pair in [["movie","StarCorner"],["school","MorningNoodles"],["dragon","Slope"],["soup","Tracks"]]:
		var world = game.sites[pair[0]]
		var prop = world.get_node_or_null(pair[1])
		check(prop!=null and prop.visible,"Missing return change "+pair[1])
	game.free()
	finished = true
