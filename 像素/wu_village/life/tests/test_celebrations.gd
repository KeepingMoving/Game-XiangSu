extends SceneTree
## P1 的 celebrations 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 celebrations failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	await start_life()
	var h = game.sites.home
	var d = game.diary
	var v = h.visit
	var s = game.sites
	for ev in ["E01","E02","E03","E04","E08","E13","E14","E15"]: d.settle("event",ev,["花样翻新"])
	await go(Vector3(-14.4,0,11.66),0,0.41)
	for id in v.NAMES: d.meet(id,"聊过")
	for task in ["H02","H03","H04","H05","H06"]:
		var n := int(task.right(1))-1
		for id in v.EXPECT[task]: check(v.invite(id),"Eligible "+id)
		h.borrow(v.FREE[n])
		h.ring()
		await ticks(180)
		check(v.eligible(task,h.present(),true),"Seated "+task)
		var before: int = d.state.total
		match task:
			"H02":
				await go(Vector3(-13.5,0,8.47),0,0.32)
				await target("bathe")
				await go(Vector3(-15.09,0,8.39),0,0.39)
				for j in 3: await target("spud"+str(j))
			"H03":
				await go(Vector3(-11.24,0,12.1),0,0.43)
				await target("drape")
				await go(Vector3(-11.51,0,14.11),0,0.25)
				await target("reel")
			"H04":
				await go(Vector3(-14.32,0,15.2),0,0.26)
				await target("jujube")
				await ticks(84)
				check(d.state.total==before,"No lotus, no goal")
				await go(Vector3(-15.94,0,13.2),0,0.41)
				await target("lily")
				await ticks(31)
				await go(Vector3(-14.42,0,15.48),0,0.27)
				await target("jujube")
				await ticks(39)
				tap(KEY_SPACE)
				await ticks(5)
				check(game.locked=="home" and h.relay.state=="caught","Cat waits after rising")
				var pt := point(h.view.BOWL)
				mouse(pt,true)
				await ticks(19)
				mouse(pt,false)
			"H05":
				await go(Vector3(-14.15,0,13.01),PI,0.22)
				await target("wall_space")
				for i in [1,2,0]:
					await go(Vector3(h.view.DOORS[i].x,0,13.42),PI,0.29)
					await target("ding"+str(i))
			"H06":
				await go(Vector3(-16.56,0,11.1),PI,0.5)
				await target("side_path")
				await go(Vector3(-14.69,0,12.34),PI,0.5)
				await target("push_board")
				await go(Vector3(-11.25,0,12.47),PI,0.45)
				await target("ring_bags")
		await ticks(207)
		check(d.state.receipts.has("party/"+task) and d.state.total>before and d.state.total<=before+8,"Result "+task)
		if not d.state.receipts.has("party/"+task): print(task," ",h.data," ",h.seats.curled," ",h._physically_ready())
		h.sleep()
		await ticks(12)
		check(v.data.keeps.has(task) and h.view.gifts[task].visible,"Present "+task)
		v.data.invited.clear()
		await go(Vector3(-14.23,0,12.05))
	d.meet("r01","聊过天")
	check(v.invite("r01"),"A local can come")
	h.ring()
	await ticks(10)
	check(game.people.all[1].owner=="home" and game.people.all[1].path.size()>0,"Walk, no clone")
	await go(Vector3(22,0,-6))
	await ticks(15)
	check(game.people.all[1].owner!="home" and h.present().is_empty(),"May return to work")
	game.free()
	finished = true
