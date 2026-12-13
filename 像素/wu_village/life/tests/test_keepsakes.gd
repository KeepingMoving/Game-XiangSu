extends SceneTree
## P1 的 keepsakes 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 keepsakes failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var dir := "user://props_p1_"+str(Time.get_ticks_usec())
	await start_life(dir)
	var s = game.sites
	var h = s.home
	var d = game.diary
	var stock = s.pond.line.data.kept
	await go(Vector3(-14.44,0,12.52),0,0.32)
	await ticks(601)
	check(not h.visit.seen("G01"),"Far from the cat")
	await go(Vector3(5.4,0,5.98))
	await ticks(580)
	check(not h.visit.seen("G01"),"No early familiarity")
	await ticks(32)
	check(h.visit.seen("G01") and d.state.total==0,"Quiet company, no points")
	for ev in ["E01","E02","E03","E04","E08","E13","E14","E15"]: d.settle("event",ev,["心里有数","牵线搭桥"])
	await go(Vector3(-14.44,0,12.52),0,0.32)
	for i in range(1,9):
		var id := "D%02d"%i
		d.state.owned[id]=1
		d.state.prefs.quick=id
		tap(KEY_G)
		await ticks(4)
		check(id in h.visit.data.placed,"Set "+id)
	if not h.visit.data.placed.has("D01"):
		game.free()
		return
	check(h.extras.nodes.D01.visible and h.extras.nodes.D06.visible,"Physical decor")
	await go(Vector3(-16.04,0,8.64),PI/2,0.31)
	await target("use_D06")
	await ticks(3)
	check(h.extras.data.wind>1.7,"Entry draft")
	await go(Vector3(-14.44,0,12.52),0,0.32)
	for label in h.Catalog.FISH:
		stock[label]=1
		h.use_catch(label)
		await ticks(5)
		check(h.extras.data.catch_id==label,"Use "+label)
	check(h.extras.netshade.visible,"Whale shadow")
	d.save()
	game.free()
	await ticks(6)
	await start_life(dir)
	h=game.sites.home
	check(h.visit.data.placed.size()==8 and h.extras.nodes.D02.visible and h.extras.netshade.visible,"Decor survives")
	game.diary.state.prefs.quick="D02"
	tap(KEY_G)
	await ticks(4)
	check(not h.extras.nodes.D02.visible and game.diary.state.owned.has("D02"),"Fold and keep")
	game.free()
	finished = true
