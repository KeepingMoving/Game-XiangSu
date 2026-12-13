extends SceneTree
## P1 的 intent 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 intent failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	await start_life()
	var g=game
	var s=g.sites
	var before: int=s.square.data.paper
	await ticks(14)
	var blank := Vector2(8,134)
	var motion := InputEventMouseMotion.new()
	motion.position=blank
	motion.relative=Vector2(-15,-37)
	root.push_input(motion,true)
	await ticks(3)
	check(g.focus.target=="" and not g.focus.revealed(),"Pointer left all targets")
	mouse(blank,true)
	mouse(blank,false)
	tap(KEY_E)
	await ticks(5)
	check(s.square.data.paper==before and not g.ui.opened(),"No empty click action")
	if g.ui.opened(): g.ui.dismiss()
	tap(KEY_Z)
	await ticks(15)
	check(g.focus.target!="" and g.focus.revealed(),"Z explicitly cycles keyboard candidate")
	await target("rim")
	check(s.square.pull>0.3,"A paw pushes back")
	await go(Vector3(24.22,0,-6.6),0,0.23)
	await target("kitchen_tea")
	check(g.diary.state.total==1,"Welcome")
	await go(Vector3(21.29,0,-6.0))
	await target("tray")
	var first: String=g.item().get("uid","")
	var pt := point(s.delivery.bowls[1].position)
	mouse(pt,true)
	await ticks(18)
	tap(KEY_M)
	key(KEY_W,true)
	mouse(pt,false)
	tap(KEY_ESCAPE)
	await ticks(5)
	check(g.item().get("uid")==first and g.press.code==0 and not g.controls.keys.has(KEY_W),"Menu cancels throw")
	await go(Vector3(-16,0,10),PI/2)
	await target("front_door")
	var phase: int=g.diary.phase()
	tap(KEY_1)
	await ticks(6)
	check(g.diary.phase()==phase+1 and g.item().get("uid")==first and g.locked=="","Jump keeps original dish and cancels aiming")
	g.ui.dismiss()
	tap(KEY_R)
	await ticks(3)
	await go(Vector3(-16.05,0,9.3),PI/2)
	await target("front_door")
	tap(KEY_1)
	await ticks(6)
	check(g.diary.phase()==2 and g.item().is_empty(),"Jump after recall")
	g.free()
	finished = true
