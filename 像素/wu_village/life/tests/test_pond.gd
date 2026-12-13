extends SceneTree
## P1 的 pond 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 pond failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var path := "user://p1_pond_"+str(Time.get_ticks_usec())
	await start_life(path)
	if not game.sites.has("pond"):
		game.free()
		check(false,"No pond")
		return
	var p = game.sites.pond
	var k = game.sites.delivery
	check(not p.dock.bobber.is_visible_in_tree() and not p.dock.shimmer[0].is_visible_in_tree(),"No float or gold at origin")
	var mark := Vector3(-30,0,44.45)
	await go(Vector3(23,0,-6.3))
	await target("tray")
	await go(mark,PI,0.29)
	var water := Vector3(-23.2,1.42,45.55)
	var at := point(water)
	mouse(at,true)
	await ticks(17)
	mouse(at,false)
	await ticks(78)
	check(k.data.sweet and k.data.pause>17.0 and game.item().is_empty(),"Accidental sweet pond")
	await target("rod")
	check(game.locked=="pond","Hold rod")
	var shadow: Vector3 = p.shadow_at(0)
	at = point(shadow)
	mouse(at,true)
	var held := int(round(((Vector2(mark.x,mark.z).distance_to(Vector2(shadow.x,shadow.z))-3.0)/9.0+0.2)*60))
	await ticks(held)
	mouse(at,false)
	await ticks(6)
	var greetings = game.sites.people._talk
	for note in greetings.values(): check(not note.is_visible_in_tree(),"No large greetings over rod")
	check(p.line.index==0,"Picked ordinary fish shadow")
	for n in 420:
		if game.ui.opened(): break
		if p.line.tension<=0.39 and game.press.code==0: mouse(at,true)
		elif p.line.tension>0.60 and game.press.code!=0: mouse(at,false)
		await ticks(1)
	check(game.ui.page=="catch","Ordinary landing")
	tap(KEY_1)
	await ticks(6)
	check(p.line.data.kept.size()==1 and game.diary.state.total==2 and not k.data.sweet,"Pocket species consumes sweet")
	if game.locked=="pond": tap(KEY_ESCAPE)
	await ticks(4)
	await go(Vector3(-30,0,47),-1.58)
	await target("bamboo")
	check(p.data.tube and not p.water.sipped,"Tube installed")
	await target("valve")
	await ticks(90)
	check(not game.diary.state.receipts.has("event/E01"),"Leak is not a sip")
	await target("turn")
	await ticks(28)
	check(not game.diary.state.receipts.has("event/E01"),"Wait continuous full second")
	await go(Vector3(5,0,6))
	await ticks(40)
	check(not p.data.done and p.water.wet==0,"Walking out does not keep flowing for score")
	await go(Vector3(-30,0,47),-1.58)
	await ticks(8)
	p.on_shift(false)
	check(p.water.wet==0,"Partial flow interrupted")
	await ticks(40)
	check(not p.data.done,"Resets flow clock")
	await ticks(24)
	check(game.diary.state.receipts.has("event/E01") and p.water.sipped,"Full second")
	var total: int = game.diary.state.total
	game.free()
	await ticks(3)
	await start_life(path)
	p = game.sites.pond
	check(game.diary.state.total==total and p.line.data.kept.size()==1 and p.data.done,"Unambiguous pond after resume")
	await go(Vector3(-30,0,47),-1.58)
	await target("valve")
	if game.ui.page=="drink_again": tap(KEY_1)
	await target("cup")
	check(p.dock.cup.is_visible_in_tree(),"Hold the actual cup")
	check(game.item().get("id","")=="water","Filled a cup")
	at = point(Vector3(-18,0,45))
	mouse(at,true)
	await ticks(15)
	mouse(at,false)
	await ticks(112)
	check(game.item().is_empty() and p.dock.cup.position==p.Dock.CUP,"Splash returns the empty cup to the stand")
	await target("cup")
	at = point(game.sites.delivery.flight.MOUTH)
	mouse(at,true)
	await ticks(15)
	mouse(at,false)
	await ticks(11)
	tap(KEY_SPACE)
	await ticks(4)
	check(p.state=="pass","Cold cup can relay")
	at = point(game.sites.delivery.flight.MOUTH)
	mouse(at,true)
	await ticks(15)
	mouse(at,false)
	await ticks(110)
	check(p.data.method=="杯子" and p.data.done and game.diary.state.total==total,"Second way, one receipt")
	game.free()
	finished = true
