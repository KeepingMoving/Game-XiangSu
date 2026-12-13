extends SceneTree
## P1 的 skill_routes 验收，用非零退出码和运行时错误双重检查。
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
	print("P1 skill_routes failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var slot := "user://talent_p1_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var d = game.diary
	for id in ["A04","A05","A06","A07","A08"]: d.state.owned[id] = 1
	var skills = game.sites.skills
	var c = game.sites.crater
	await go(Vector3(39.5,0,38.7),0,0.35)
	skills.equip(6)
	tap(KEY_F)
	await ticks(4)
	check(skills.data.roll>14 and skills.coil.position.y>0.35,"A06 must fall before contact")
	check(c.soil.depth(Vector2i(39,36))==0,"No early terrain mutation")
	await ticks(29)
	check(c.soil.depth(Vector2i(39,36))==3 and c.soil.data.beds.slope.draws==0,"One real impact, no drops")
	check(absf(skills.coil.position.y+3)<0.12,"Lands in exposed soil")
	await go(Vector3(-11.65,0,13.48),0,0.32)
	skills.equip(8)
	tap(KEY_F)
	await ticks(3)
	check(not skills.talent.data.bundle.is_empty(),"Borrow a folding stool")
	check(not skills.talent.equip(6),"No sign swap with cargo")
	var uid: String=skills.talent.data.bundle.get("uid","")
	check(uid!="" and not game.sites.home.movable[uid].visible,"No duplicate prop")
	d.save()
	game.free()
	await ticks(4)
	await start_life(slot)
	skills = game.sites.skills
	check(skills.talent.data.bundle.get("uid")==uid and not game.sites.home.movable[uid].visible,"Save packed UID")
	await go(Vector3(-13.51,0,15.4),0,0.41)
	tap(KEY_F)
	await ticks(3)
	check(skills.talent.data.bundle.is_empty() and game.sites.home.movable[uid].visible,"Place in clear space")
	await go(Vector3(31.87,0,-8.61),0,0.32)
	await target("bell")
	var s = game.sites.soup
	var turns: int = s.data.turns
	skills.equip(5)
	tap(KEY_F)
	await ticks(5)
	check(s.data.turns==turns+1 and game.diary.state.total==0,"Only replay environment")
	skills.equip(7)
	tap(KEY_F)
	await ticks(366)
	check(s.data.turns==turns+4,"Three pulses")
	skills.equip(6)
	skills.talent.update(20)
	await go(Vector3(52.0,-15,59.0))
	await target("cloth0")
	await target("cell",true)
	await target("leaf0")
	point(Vector3(56.75,-9,57.4))
	tap(KEY_F)
	await ticks(5)
	check(game.sites.crater.rig.mode=="aim" and skills.remaining()==0,"Body in the way cannot be pressed")
	tap(KEY_ESCAPE)
	await go(Vector3(51.4,-15,59.63))
	await target("leaf0")
	point(Vector3(56.75,-9,57.4))
	tap(KEY_F)
	await ticks(160)
	check(game.sites.crater.data.safe==1 and not game.sites.crater.data.done,"A06 presses board, no automatic finish")
	game.free()
	finished = true
