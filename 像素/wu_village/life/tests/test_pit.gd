extends SceneTree
## 从真实街道验收开口、坡道、三路和原件在保存及读档后的归属。
var failures := 0
var finished := false
var game

func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1

func ticks(n: int) -> void:
	for i in n: await physics_frame

func start_life(dir: String) -> void:
	game = load("res://wu_village/life/life.tscn").instantiate()
	game.life_dir = dir
	root.add_child(game)
	await ticks(7)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await exercise()
	check(finished,"Incomplete pit exercise")
	if is_instance_valid(game): game.free()
	print("P1 pit failures ",failures)
	quit(int(failures!=0))

func key(k: int,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func tap(k: int) -> void:
	key(k,true)
	key(k,false)

func mouse(pt: Vector2,down: bool,button:=MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position=pt
	e.button_index=button
	e.pressed=down
	root.push_input(e,true)

func point(p: Vector3) -> Vector2:
	var e := InputEventMouseMotion.new()
	e.position=game.eye.screen(p)
	e.relative=Vector2(8,3)
	root.push_input(e,true)
	return e.position

func go(p: Vector3,yaw:=0.0,tilt:=0.22) -> void:
	game.move_to(p)
	game.controls.velocity_y=0
	game.eye.yaw=yaw
	game.eye.tilt=tilt
	await ticks(6)

func target(id: String,n:=1) -> void:
	await ticks(3)
	if not game.focus.spots.has(id):
		check(false,"Missing "+id+" at "+str(game.feet))
		return
	point(game.focus.spots[id].p)
	await ticks(3)
	for j in game.focus.nearby.size():
		if game.focus.target==id: break
		tap(KEY_Z)
		await ticks(2)
	check(game.focus.target==id,"Expected "+id+" actual "+game.focus.target+" at "+str(game.feet))
	if game.focus.target!=id: return
	key(KEY_E,true)
	await ticks(n)
	key(KEY_E,false)
	await ticks(3)

func walk(k: int,to: float) -> void:
	key(k,true)
	for n in 200:
		var pos: float = game.feet.x if k in [KEY_A,KEY_D] else game.feet.z
		if (pos-to)*(1 if k in [KEY_D,KEY_S] else -1)>=0: break
		await physics_frame
	key(k,false)
	await ticks(4)

func descend() -> void:
	await go(Vector3(62,0,61.3))
	for n in 3:
		await walk(KEY_A,51.0)
		check(absf(game.feet.y+(n+1)*5)<0.1,"实走下坡第 %d 层 %s"%[n,str(game.feet)])
		await walk(KEY_W,59.1)
		if n<2:
			await walk(KEY_D,59.1)
			await walk(KEY_S,61.3)

func ascend() -> void:
	for n in 3:
		await walk(KEY_A,51.0)
		await walk(KEY_S,61.3)
		await walk(KEY_D,59.05)
		check(absf(game.feet.y+10-5*n)<0.1,"实走上坡第 %d 层 %s"%[n,str(game.feet)])
		await walk(KEY_W,59.05)
		if n<2: await walk(KEY_A,51.0)

func launch(p: Vector3) -> void:
	var at := point(p)
	mouse(at,true)
	await ticks(16)
	mouse(at,false)
	await ticks(4)

func crossing() -> void:
	await go(Vector3(56.5,0,51.8))
	for step in [[KEY_S,53.6],[KEY_A,50.66],[KEY_S,59.0],[KEY_D,61.8],[KEY_S,60.9],
		[KEY_W,59.0],[KEY_A,50.63],[KEY_W,53.6],[KEY_D,56.5],[KEY_W,51.8]]:
		await walk(step[0],step[1])
		var axis: float=game.feet.x if step[0] in [KEY_A,KEY_D] else game.feet.z
		check(absf(game.feet.y)<0.05 and absf(axis-step[1])<0.18,"三岔路桥面往返 "+str(game.feet))

func exercise() -> void:
	var slot := "user://test_pit_"+str(Time.get_ticks_usec())
	await start_life(slot)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(54,2,57.25),Vector3(54,-17,57.25),3)
	var floor_hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not floor_hit.is_empty() and absf(floor_hit.position.y+15)<0.02,"坑口有地板挡人，或缺少十五米深的实际坑底")
	if not game.sites.has("crater"):
		check(false,"缺 E15 检修筐与三条接力线")
		return
	var pit = game.sites.crater
	await crossing()
	await go(Vector3(34.5,0,33.5),-PI/2,0.58)
	await target("spade_slope")
	check(game.item().get("tool","")=="破铁锹","田边取锹")
	var dig_at := Vector3(35.5,0,33.5)
	var pixel := point(dig_at)
	mouse(pixel,true)
	mouse(pixel,false)
	await ticks(20)
	check(pit.soil.depth(Vector2i(35,33))==0,"不到 0.45 秒不挖")
	await ticks(10)
	check(pit.soil.depth(Vector2i(35,33))==1 and game.diary.state.bag.get("任务薯",0)==1,"整锹后得到一根保底薯")
	pixel=point(dig_at)  # 俯看一米坑口，第三人称射线先碰到坑内侧壁。
	mouse(pixel,true,MOUSE_BUTTON_RIGHT)
	await ticks(16)
	mouse(pixel,false,MOUSE_BUTTON_RIGHT)
	check(pit.soil.depth(Vector2i(35,33))==1,"右键观察不能填格")
	mouse(pixel,true,MOUSE_BUTTON_RIGHT)
	mouse(pixel,false,MOUSE_BUTTON_RIGHT)
	await ticks(3)
	check(pit.soil.depth(Vector2i(35,33))==0,"右键垫土恢复碰撞")
	pixel=point(dig_at)
	mouse(pixel,true)
	mouse(pixel,false)
	await ticks(30)
	check(pit.soil.depth(Vector2i(35,33))==1 and game.diary.state.bag.get("任务薯",0)==1,"回填不发奖励")
	key(KEY_W,true)
	await ticks(11)
	key(KEY_W,false)
	await ticks(40)
	check(absf(game.feet.y+1)<0.06,"挖除后人物踩进真实土坑")
	game.diary.advance(2160.0)
	pit.on_shift(true)
	await ticks(10)
	check(absf(game.feet.y+1)<0.06 and pit.soil.depth(Vector2i(35,33))==1,"跨日不填埋")
	key(KEY_R,true)
	await ticks(123)
	key(KEY_R,false)
	await ticks(34)
	check(game.feet.y>=-0.01 and pit.soil.depth(Vector2i(35,33))==0,"脱困后恢复原土")
	tap(KEY_R)
	await ticks(4)
	await descend()
	check(game.diary.state.total==0,"下坑不能领奖")
	await target("cell")
	var uid: String = game.item().get("uid","")
	check(uid!="" and not pit.data.cool,"提起烫手的原件")
	await ascend()
	await target("rim")
	check(pit.data.safe==3 and pit.data.at=="rack" and game.diary.state.total==0 and game.item().is_empty(),"热件退到坑沿")
	await go(Vector3(57.85,0,59.1))
	await target("cloth3")
	await target("cell",45)
	check(not pit.data.cool,"松手不足一秒二")
	await target("cell",74)
	check(pit.data.cool and game.item().get("uid")==uid,"就地降温，编号保留")
	await target("rim")
	check(game.diary.state.receipts.has("event/E15") and game.diary.state.owned.get("猫爪铲",0)==1,"一次交接一次收据")
	pit.impact(Vector3(39.5,0,36.5))
	check(pit.soil.depth(Vector2i(39,36))==3,"钢卷开三米原土")
	game.diary.save()
	var total: int=game.diary.state.total
	game.free()
	await ticks(3)
	await start_life(slot)
	pit=game.sites.crater
	check(pit.data.done and pit.data.uid==uid and game.item().is_empty(),"重进无复制")
	check(pit.soil.depth(Vector2i(39,36))==3,"交接之后开挖仍持久化")
	await target("again_pit",75)
	await go(Vector3(53.9,-15,59.05))
	await target("bucket0")
	await target("ditch0")
	await ticks(98)
	check(pit.data.cool and pit.data.vines[0]==5,"先引水再拾件")
	await go(Vector3(51.4,-15,59.0))
	await target("cell")
	await go(Vector3(53.95,-15,59))
	await target("vine0")
	await ticks(210)
	check(absf(game.feet.y+10)<0.12 and game.item().get("uid")==uid,"手持原件爬五米")
	await go(Vector3(56.75,-10,59.05))
	await target("stow1")
	check(pit.data.safe==1 and game.item().is_empty(),"一层换手")
	await target("cell")
	await target("leaf1")
	await launch(Vector3(58,-9,57.4))
	await ticks(135)
	check(pit.data.safe==1 and pit.data.at=="net" and game.item().is_empty(),"落错不撤销第一层")
	await target("cell")
	await target("leaf1")
	await launch(Vector3(53.65,-4,57.4))
	await ticks(115)
	check(pit.data.safe==2 and not pit.data.done,"落入第二层仍未交差")
	game.free()
	await ticks(3)
	await start_life(slot)
	pit=game.sites.crater
	check(pit.data.safe==2 and pit.data.uid==uid and game.item().is_empty(),"原件与最近网兜重载")
	await go(Vector3(53.65,-5,59))
	await target("cell")
	key(KEY_R,true)
	await ticks(123)
	key(KEY_R,false)
	await ticks(3)
	check(pit.data.safe==2 and pit.data.at=="net" and game.item().is_empty() and absf(game.feet.y+5)<0.14,"长按 R 只收回到已有平台")
	await go(Vector3(53.8,-5,59.0))
	await target("cell")
	await target("latch2")
	await target("hook2")
	key(KEY_E,true)
	await ticks(76)
	key(KEY_E,false)
	await ticks(28)
	check(pit.data.safe==2 and not pit.data.done,"横梁只退一扣")
	key(KEY_E,true)
	await ticks(21)
	key(KEY_E,false)
	await ticks(28)
	key(KEY_E,true)
	await ticks(135)
	key(KEY_E,false)
	await ticks(6)
	check(pit.data.done and pit.data.route==["vine","leaf","lift"],"藤、叶、绞盘混用")
	check(game.diary.state.total==total and game.diary.state.owned.get("猫爪铲",0)==1,"重演不重付")
	finished=true
