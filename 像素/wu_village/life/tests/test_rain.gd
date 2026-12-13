extends SceneTree
## P1 的 rain 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 rain failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	await start_life()
	var s=game.sites
	var p=s.pond
	var spot:=Vector3(-30,0,44.45)
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	var e := InputEventMouseMotion.new()
	e.position = Vector2.ONE*22
	e.relative = Vector2.ONE*11
	root.push_input(e,true)
	await ticks(45)
	check(p.state=="rain" and not p.data.cool_cup,"No default target on empty sky")
	tap(KEY_1)
	await ticks(26)
	check(p.data.rain==0.0 and not p.data.grown,"Must dwell")
	tap(KEY_2)
	await ticks(22)
	check(p.state=="rain" and not p.data.spray,"Changing sites resets dwell")
	await ticks(17)
	check(s.dragon.data.rain and s.dragon.data.water==1.0 and p.data.rain_at==p.PLACES[1] and p.data.rain>3.89 and p.state=="free","Rain at line")
	await go(Vector3(-16,0,26.2))
	await ticks(3)
	check(s.dragon.data.rain and s.dragon.data.water==1.0,"Wet paper and bedding")
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	tap(KEY_1)
	await ticks(38)
	check(p.data.grown and p.data.rain>3.9,"Growth after a stable aim")
	await go(Vector3(-25,0,42.59),0,0.11)
	await target("cucumber")
	check(game.diary.state.bag.get("黄瓜",0)==0,"Too high")
	key(KEY_SPACE,true)
	await ticks(21)
	await target("cucumber")
	key(KEY_SPACE,false)
	check(game.diary.state.bag.get("黄瓜",0)==1,"Jump to pick the cucumber")
	await ticks(80)
	await go(spot,PI,0.39)
	p.state="rain"
	game.locked="pond"
	tap(KEY_3)
	await ticks(37)
	check(p.data.cool_cup and not s.crater.data.cool,"Rain isn't coolant")
	await go(Vector3(-30.5,0,46.62),PI,0.35)
	await target("wet_cloth")
	check(s.crater.data.cloth and not s.crater.data.cool,"Damp cloth available for pit")
	check(game.diary.state.total==0,"No passive rewards")
	game.free()
	finished = true
