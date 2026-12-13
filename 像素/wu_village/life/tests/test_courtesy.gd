extends SceneTree
## P1 的 courtesy 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 courtesy failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var dir: String="user://courtesy_p1_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var d=game.diary
	var s=game.sites
	var h=s.home
	var k=s.delivery
	var p=s.pond
	var g=s.market
	await go(Vector3(23,0,-6.3))
	await target("tray")
	await go(Vector3(23,0,-10.95))
	await target("low")
	await go(Vector3(23,0,-6.3))
	await target("tray")
	await go(Vector3(17.5,0,-9.8))
	await target("ladder")
	await ticks(94)
	await target("ledge")
	await go(Vector3(23,0,-6.3))
	await target("tray")
	await go(Vector3(27,0,-8))
	await target("rope")
	await ticks(186)
	check(k.flight.complete(k.data),"Kitchen done")
	await go(Vector3(-30,0,47),-1.58)
	await target("bamboo")
	await target("valve")
	await target("turn")
	await ticks(83)
	check(p.data.done,"Whale got water")
	await go(Vector3(-16,0,9.2),PI/2)
	await target("front_door")
	tap(KEY_2)
	await ticks(15)
	check(h.has_node("HangingBowl") and h.get_node("HangingBowl").visible,"E13 returns a bowl to the yard")
	check(h.extras.netshade.visible and p.data.yesterday,"E01 moves shade to the tea stall")
	check(d.state.yesterday.size()<=3 and d.state.day==2,"No extra recap")
	await go(Vector3(23,0,-6.3))
	await target("tray")
	tap(KEY_2)
	await ticks(3)
	check(not game.ui.opened() and k.data.flavor!="rice" and not k.flight.complete(k.data),"Flavor change only in replay")
	await go(Vector3(-14.54,0,12.51))
	await target("supper")
	tap(KEY_1)
	await ticks(1)
	check(game.ui.page=="invite","Can ask the whale")
	game.ui.dismiss()
	for j in ["G04","G01"]:
		if not h.visit.seen(j): d.meet(j,"聊过了")
		h.reserve(j)
	game.ui.dismiss()
	h.ring()
	await ticks(180)
	check("G04" in h.present(),"Whale physically comes from pond")
	check(k.view.whale.global_position.distance_to(h.TABLE)<8,"Only whale moved")
	var count: int=d.state.receipts.size()
	await go(Vector3(21.73,0,-6.0))
	await target("tray")
	await ticks(9)
	check(not "G04" in h.present() and k.view.whale.global_position.distance_to(k.bowls[2].position)<1,"Release guest for the next action")
	check(count==d.state.receipts.size(),"No new awards")
	game.free()
	finished = true
