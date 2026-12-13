extends SceneTree
## P1 的 sundries 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 sundries failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var dir := "user://witness_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var d=game.diary
	var m=game.sites.market
	var old=m.boxes
	var p: Vector3=old.BOXES[2][0]
	var n=game.people.all[3]
	await go(p+Vector3.BACK*1.3,0,0.39)
	n.p=game.paths.near(p+Vector3(1.8,0,1.73))
	n.yaw=atan2(n.p.x-game.feet.x,n.p.z-game.feet.z)
	game.people.react(3,"",50.0,"talk",game.feet)
	old.data.drops[2]="顶针"
	await target("old2",true)
	check(d.state.people.get("r03",{}).get("bond")==15,"Real witness")
	check(d.state.bag.get("顶针")==1 and d.state.bag.get("热馒头")==1,"Named item and bun")
	await go(n.p+Vector3.BACK*1.22,0,0.29)
	await target("r03")
	tap(KEY_1)
	await ticks(3)
	check(not d.state.bag.has("顶针") and d.state.total==3 and d.state.people.r03.bond==30,"Return, no extra talk points")
	game.ui.dismiss()
	await target("r03")
	tap(KEY_4)
	await ticks(3)
	check(game.ui.page=="found","Grandma can show an inscription, lend a bag or cover one direction")
	if game.ui.opened(): tap(KEY_3)
	await ticks(3)
	game.ui.dismiss()
	p=old.BOXES[17][0]
	old.data.drops[17]="铜扣"
	await go(p+Vector3.BACK*1.28)
	await target("old17",true)
	check(d.state.bag.get("铜扣",0)==2,"Free bag carries an extra ordinary find")
	d.state.bag.C02=1
	d.state.prefs.quick="C02"
	await go(Vector3(-33.83,0,-25.51),PI,0.26)
	tap(KEY_G)
	await ticks(22)
	check(m.goose.visible,"Follow")
	await ticks(195)
	check(game.item().get("task","")=="cooler" and game.diary.state.total==3,"Goose brings one physical item and no points")
	tap(KEY_R)
	await ticks(190)
	check(game.item().is_empty(),"No second pickup")
	await go(Vector3(-35.22,0,-22.42),0,0.31)
	await target("favor_cooler")
	check(game.item().get("task","")=="cooler","Can still take")
	await go(Vector3(-36.64,0,-22.46),0,0.42)
	await target("handoff")
	check(d.state.total==6,"Deposit one item")
	await go(Vector3(71.68,0,-33.17))
	d.state.owned.T08=1
	await target("trike")
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	await ticks(32)
	check(game.player.velocity.length()>15.8,"Nitro")
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	await ticks(9)
	check(game.player.velocity.length()<0.35,"Full stop")
	tap(KEY_E)
	await ticks(12)
	check(not game.controls.driving and m.bike.position.distance_to(game.feet)>1.04,"Exit beside bike")
	game.free()
	finished = true
