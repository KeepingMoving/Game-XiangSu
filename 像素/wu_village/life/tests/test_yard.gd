extends SceneTree
## P1 的 yard 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 yard failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var path := "user://yard_p1_"+str(Time.get_ticks_usec())
	await start_life(path)
	if not game.sites.has("home"):
		game.free()
		return
	var home = game.sites.home
	var guests = home.visit
	var d = game.diary
	check(home.view.get_node_or_null("Feast/Teaware")!=null and home.view.get_node_or_null("Feast/Mat")!=null,"Blender setup")
	await go(Vector3(-14.62,0,12.1),0,0.38)
	await target("home_tea")
	check(d.state.total==1,"Yard tea")
	await go(Vector3(24.28,0,-6.01))
	await target("kitchen_tea")
	check(d.state.total==1,"Shared welcome")
	await go(Vector3(5.22,0,6.07))
	await target("nest")
	check(guests.seen("G01"),"Real contact")
	d.settle("event","E01")
	await go(Vector3(-14.15,0,12.0),0,0.36)
	await target("supper")
	check(game.ui.page=="supper","Invitation card")
	tap(KEY_1)
	check(game.ui.page=="invite","Guest list")
	tap(KEY_1)
	await ticks(3)
	check(guests.data.invited==["G01"] and not guests.data.dinner,"Real seat reserved")
	game.ui.dismiss()
	await target("supper")
	tap(KEY_2)
	tap(KEY_1)
	await ticks(3)
	game.ui.dismiss()
	check(guests.data.placed.has("box"),"Borrowed setup")
	await target("supper")
	tap(KEY_3)
	await ticks(180)
	check(guests.data.dinner and "G01" in home.present(),"A single guest arrives")
	check(d.state.total==7,"No passive prize")
	await go(Vector3(-15.12,0,8.45),0,0.4)
	await target("warmth")
	await ticks(134)
	check(d.state.total==7,"Tail still caught")
	await target("gap")
	await ticks(52)
	await target("warmth")
	await ticks(81)
	check(d.state.total==7,"Uninterrupted two seconds")
	await target("warmth")
	var travel := 0
	while home.prep._held==0.0 and travel<69:
		await ticks(1)
		travel+=1
	check(travel>1 and travel<69,"Walk from chair to warm floor before counting")
	await ticks(118)
	check(d.state.total==7,"No early payout after 119 actual frames")
	await ticks(1)
	check(d.state.total==14 and "party/H01" in d.state.receipts,"Warm cat +7")
	check(home.visit.data.keeps.is_empty() and not home.view.feast.Net.visible,"Net not yet there")
	await go(Vector3(-15.97,0,8.72),PI/2,0.23)
	for turn in 3:
		await target("front_door")
		tap(KEY_1)
		await ticks(12)
	check(d.state.day==2 and not d.state.yesterday.is_empty(),"Next morning")
	check(d.state.world.visits.keeps.has("H01") and home.view.feast.Net.visible,"Cat's net")
	game.free()
	await ticks(6)
	await start_life(path)
	home = game.sites.home
	check(game.diary.state.day==2 and game.diary.state.total==14,"Reload the next morning")
	check(home.visit.data.keeps.has("H01") and home.visit.data.placed.has("box"),"Layout and return")
	check(game.sites.square.data.cat_home!="yard" and not home.visit.data.dinner,"Returned to ordinary life")
	game.free()
	finished = true
