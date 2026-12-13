extends SceneTree
## P1 的 kitchen 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 kitchen failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var slot := "user://test_kitchen_"+str(Time.get_ticks_usec())
	await start_life(slot)
	if not game.sites.has("delivery"):
		check(false,"Kitchen missing")
		game.free()
		return
	var k = game.sites.delivery
	var start := Vector3(23,0,-6.3)
	await go(start)
	await target("tray")
	check(game.sites.delivery.view.whale.is_visible_in_tree(),"Cloud guest present")
	check(game.item().get("id")=="rice","Took one fresh serving")
	var uid: String = game.item().uid
	await target("tray")
	check(game.item().uid==uid,"No duplicate on E")
	game.free()
	await ticks(4)
	await start_life(slot)
	k=game.sites.delivery
	check(k._cat_ready and game.item().uid==uid,"Restore a serving with cat availability")
	var at: Vector2 = point(k.bowls[0].position)
	mouse(at,true)
	await ticks(17)
	check(k.forecast.get("hit",-20)==0,"Projection")
	mouse(at,false)
	await ticks(66)
	check(k.data.dishes[0]==uid and game.item().is_empty(),"Direct low")
	tap(KEY_R)
	check(k.data.dishes[0]==uid and game.item().is_empty(),"No recall after serve")
	await target("tray")
	at = point(k.data.leaf)
	mouse(at,true)
	await ticks(18)
	check(k._last!=1,"Aiming at the leaf is not selecting the roof")
	check(k.forecast.get("hit",-20)==1 and k.forecast.bounce,"Bounce arc")
	mouse(at,false)
	await ticks(169)
	check(k.data.dishes[1]!="","Roof")
	await target("tray")
	at = point(k.bowls[1].position)
	mouse(at,true)
	await ticks(19)
	mouse(at,false)
	await ticks(21)
	tap(KEY_SPACE)
	await ticks(4)
	check(k.state=="cat","Catch a miss")
	# 鲸仍会动。按上一秒的碗心出手会错过，像玩家一样等预览入碗再放手。
	at = point(k.bowls[2].position)
	mouse(at,true)
	await ticks(20)
	if k.forecast.get("hit",-20)!=2:
		at = point(k.flight.bowl(k.data,2,1.04))
		await ticks(2)
	check(k.forecast.get("hit",-20)==2,"Cat changed to whale")
	mouse(at,false)
	await ticks(88)
	check(k.data.special and game.diary.state.receipts.has("event/E13") and game.diary.state.total>=6,"News follows final contact")
	var total: int = game.diary.state.total
	game.free()
	await ticks(4)
	await start_life(slot)
	k=game.sites.delivery
	check(k.flight.complete(k.data) and game.item().is_empty() and game.diary.state.total==total,"Restore finished")
	await go(start)
	await target("tray")
	check(game.ui.page=="again","Replay")
	tap(KEY_1)
	await ticks(5)
	await target("tray")
	at=point(k.bowls[1].position)
	mouse(at,true)
	await ticks(16)
	mouse(at,false)
	await ticks(11)
	tap(KEY_SPACE)
	await ticks(2)
	check(k.state=="cat","Interrupted in cat")
	k.on_shift(false)
	check(not k._caught and not k._would_miss and k._first==-1,"Reset credited actions")
	await go(Vector3(23,0,-10.95))
	mouse(Vector2(610,367),true)
	mouse(Vector2(610,367),false)
	await ticks(4)
	check(k.data.dishes[0]!="","Place near rim")
	await go(start)
	await target("tray")
	await go(Vector3(17.5,0,-9.8))
	await target("ladder")
	await ticks(100)
	await target("ledge")
	check(k.data.dishes[1]!="","Ladder no cat")
	await go(start)
	await target("tray")
	await go(Vector3(27,0,-8))
	await target("rope")
	await ticks(188)
	check(k.flight.complete(k.data) and game.diary.state.total==total,"Rope no cat and no repeat money")
	game.free()
	finished = true
