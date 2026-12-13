extends Node3D
## 本场是 v5 的老槐庄试吃。离场时整局释放，不写入村庄晨练进度。
const Supper = preload("rules/supper.gd")
const ThrowSettings = preload("rules/throw_settings.gd")
const Route := preload("route.gd")
const Bounds := preload("../world/landscape/p1_bounds.gd")
const START: Vector3 = Route.STOPS[0].feet
@export var settings: ThrowSettings = ThrowSettings.new()
@export_range(3.0,8.0) var walk_speed := 5.4
@export_range(0.1,0.8) var aim_speed := 0.24
@export_range(0.25,0.9) var slow_speed := 0.52
@export_range(14.0,20.0) var view_size := 16.0
@onready var camera = $Camera
@onready var court = $Street
@onready var body: CharacterBody3D = $Player
@onready var cast = $Cast
@onready var serving = $Serving
@onready var sight = $Interface/Sight
@onready var menu = $Interface/Menu
@onready var audio = $Soundscape
var game
var feet := START
var destination := START
var walking := false
var height := 0.0
var lifted := false
var aiming := false
var placing := false
var slow := false
var reserved := false
var cursor := Vector2.ZERO
var forecast := {}
var near := ""
var _pressed := {}
var _foreground := true
var _standing := 0.0
var _right_down := false
var _right_start := Vector2.ZERO
var _dragging := false
var _map: Image
var _step := 0.0
var _misses := 0
var _next_bill := -1.0

func _ready() -> void:
	get_window().title = "欢迎来到吴家村 · 天上那桌"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game = Supper.new(settings)
	body.position = feet
	court.set_claimed(true)
	camera.make_current()
	camera.prepare_canopy(court)
	_map = court.terrain.get_image()
	game.water_check = _is_water
	camera.frame(feet,0.0,0.0)
	get_viewport().size_changed.connect(_frame)
	_frame()
	sight.scene = self
	sight.camera = camera
	menu.intent.connect(command)
	cursor = camera.screen(game.bowls[0])
	_sync(Vector3.ZERO,0.0)
	menu.flash("吴婶：替我给天上那桌端碗汤圆。",3.6)

func _frame() -> void:
	# 观察时保留脚下周围一片街坊。
	var size := get_viewport().get_visible_rect().size
	camera.size = maxf(view_size,26.0*size.y/size.x)

func flat(pixel: Vector2, y: float) -> Vector3:
	return camera.floor_hit(pixel,y)

func _is_water(local: Vector3) -> bool:
	var at := to_global(local)
	if absf(at.x+30)<1.65 and at.z>41.8 and at.z<51.65: return false
	if at.x < -30 and at.x > -42 and absf(at.z-42+0.5*(at.x+30))<1.08: return false
	var px := Vector2i((Vector2(at.x,at.z)/256+Vector2.ONE*0.5)*Vector2(_map.get_size()))
	if not Rect2i(Vector2i.ZERO,_map.get_size()).has_point(px): return false
	var cell := _map.get_pixelv(px)
	return cell.b-cell.r*0.94>0.46

func _aim() -> Vector3:
	var y: float = game.aim_height(lifted)
	var high: bool = lifted or game.mode == "cat"
	# 沿准星计算偏移，不移动目标或锁死碗心。
	for i in (3 if high else 1):
		if game.served[i] or not camera.visible_at(game.bowls[i]): continue
		if game.origin(feet,lifted).distance_to(game.bowls[i]) > settings.high_range+3: continue
		var bowl: Vector3 = game.bowls[i]
		var at: Vector3 = camera.aim_near(cursor,bowl,game.radius(i))
		if at.distance_to(bowl) < game.radius(i)+0.46:
			return at
	if not high:
		# The mouse sees the water and leaf at ground level. Invert the
		# vertical flight time to retain free aim across these footprints.
		var ground := flat(cursor,0)
		var water := _is_water(ground)
		var over_leaf := ground.distance_to(game.leaf) <= Supper.LEAF_RADIUS
		# 踩叶点位于实际抛物线终点。按叶中心时以低碗平面为
		# 瞄准参考，让半程摆叶的水平速度足以接上屋檐。
		if over_leaf:
			ground.y = y
			return ground
		if water:
			var t := settings.low_time
			var g := settings.gravity
			var vy := (y-settings.hand)/t + g*t*0.5
			var ground_time := (vy + sqrt(vy*vy+2*g*settings.hand))/g
			var point := feet.lerp(ground,t/ground_time)
			point.y = y
			return point
	return flat(cursor,y)

func _clear_input() -> void:
	_right_down = false
	_dragging = false
	_pressed.clear()
	walking = false
	aiming = false
	placing = false
	forecast = {}
	if is_node_ready(): serving.traveler.set_motion(0.0)

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_foreground = false
		_clear_input()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_foreground = true

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not _foreground: return
	if event is InputEventKey:
		var code: int = event.keycode if event.keycode else event.physical_keycode
		get_viewport().set_input_as_handled()
		if event.echo: return
		if not event.pressed:
			_pressed.erase(code)
			return
		if menu.page != "":
			menu.key(code)
			return
		match code:
			KEY_ESCAPE:
				if aiming or placing: _clear_input()
				else: command("pause")
			KEY_C: command("view")
			KEY_T: command("travel")
			KEY_M: command("route")
			KEY_E: command("talk")
			KEY_H: command("help")
			KEY_B: command("book")
			KEY_R: command("recall")
			KEY_Q: command("leaf")
			KEY_SPACE: command("cat")
			KEY_V: sight.last_left = 2.4
			KEY_N:
				if game.complete: command("next")
			KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SHIFT:
				_pressed[code] = true
				walking = false
	elif event is InputEventMouseMotion:
		cursor = event.position
		if _right_down and not camera.overview and not menu.page:
			_dragging = _dragging or _right_start.distance_to(cursor)>4
			if _dragging:
				camera.orbit(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		if _right_down and not _dragging and not menu.page:
			destination = flat(event.position,0)
			walking = true
		_right_down = false
		_dragging = false
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and aiming:
		# 收尾在 GUI 之前处理，即使拖过按钮也不会留下蓄力。
		cursor = event.position
		aiming = false
		if get_viewport().get_visible_rect().has_point(cursor) and not menu.page:
			_fire()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not is_node_ready() or not _foreground or menu.page: return
	if not (event is InputEventMouseButton and event.pressed): return
	cursor = event.position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		if placing or aiming:
			_clear_input()
			return
		_right_down = true
		_right_start = cursor
		_dragging = false
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		camera.distance = clampf(camera.distance+(-0.55 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.55),3.2,9.0)
	elif event.button_index == MOUSE_BUTTON_LEFT and not game.complete:
		if placing:
			var spot := flat(cursor,0)
			if court.safe_spawn(spot).is_equal_approx(spot) and game.move_leaf(spot):
				placing = false
				audio.play_cue("spring")
				menu.flash("笑禾：冲我来！抛高一点，落在圈里。")
			else: menu.flash("挑村里一块空地，再点一次。")
		elif game.mode == "flying":
			command("cat")
		elif absf(height-(settings.lift_height if lifted else 0.0))<0.01:
			aiming = true
			_preview()
		else:
			menu.flash("等大爷站稳再抛。",1.0)

func _preview() -> void:
	var aim := _aim()
	forecast = game.preview(feet,aim,lifted)
	if game.mode=="ready": serving.face(aim-feet)

func _fire() -> void:
	var again: bool = game.mode=="cat"
	var aim := _aim()
	if not game.launch(feet,aim,lifted): return
	forecast = {}
	menu.toast.hide()
	if not again: serving.traveler.gesture("reach")
	audio.play_cue("spring")

func _panel(id: String) -> void:
	_clear_input()
	menu.open(id)

func _travel(index: int) -> void:
	if index < 0 or index >= Route.STOPS.size(): return
	if game.mode != "ready" or aiming or placing:
		menu.flash("先送完这一手。也可以按 R 收回。")
		return
	_clear_input()
	menu.close()
	var stop: Dictionary = Route.STOPS[index]
	feet = stop.feet
	body.reset_at(feet)
	height = 0
	lifted = false
	_standing = 0
	camera.yaw = stop.yaw
	camera.tilt = 0.38
	camera.distance = 7.45
	camera.frame(feet,0,0)
	serving.face(Vector3.FORWARD.rotated(Vector3.UP,camera.yaw))
	sight.last_left = 0
	sight.age = 2.0
	_misses = 0
	_sync(Vector3.ZERO,0)
	menu.flash(stop.name + "    " + stop.host,1.9)

func command(id: String) -> void:
	if id.begins_with("stop_"):
		_travel(id.trim_prefix("stop_").to_int())
		return
	match id:
		"travel": _travel(Route.recommended(game.served,feet))
		"route":
			if game.mode == "ready" and not aiming and not placing:
				_panel(id)
			else: menu.flash("先送完这一手。也可以按 R 收回。")
		"view":
			camera.overview = not camera.overview
			camera.frame(feet,height,0.0)
			if aiming: _preview()
		"resume":
			menu.close()
		"help","book","pause":
			_panel(id)
		"home":
			get_tree().change_scene_to_file("res://wu_village/arrival/arrival.tscn")
		"slow":
			slow = not slow
			menu.close()
			menu.flash("慢动作已开启" if slow else "已恢复正常速度")
		"ring":
			menu.close()
			if game.wide: menu.flash("竹圈已套在三只碗上。")
			elif game.buy_ring(): menu.flash("三只碗都加宽了 0.32 米。   −2 工分")
			else: menu.flash("先端上吴婶家那桌，攒够 2 工分。")
		"hold":
			menu.close()
			_hold()
		"leaf":
			if game.mode != "ready" or game.complete:
				menu.flash("先把这一手送完，或按 R 收回。")
			else:
				aiming = false
				placing = not placing
				menu.toast.hide()
		"cat":
			if game.catch_cat():
				cast.react({"type":"catch","where":game.ball,"index":-1,"gain":0})
				audio.play_cue("cat")
				menu.flash("阿柚：唔！唔！    换个方向，再抛一次。",1.8)
			elif game.mode=="flying": menu.flash("阿柚一颗只接一次。",1.2)
			elif not game.complete: menu.flash("先抛出去，在半空中叫阿柚。",1.6)
		"recall":
			_clear_input()
			game.recall()
			menu.flash("收回了。换个站位再试试。",1.45)
		"talk": _talk()
		"next":
			if not game.next_pot(): return
			camera.overview = false
			_travel(0)
			_next_bill = -1
			menu.flash("吴婶挪了桌。换个法子上菜？")
			audio.play_cue("paper")

func _hold() -> void:
	game.hold_whale()
	menu.flash("二叔：我给它讲个笑话。十八秒，够吗？")

func _talk() -> void:
	if game.mode != "ready" or aiming or placing:
		menu.flash("手上这颗先送出去，或按 R 收回。")
		return
	match near:
		"lift":
			if lifted: menu.flash("吴大爷：挪一步就送你下去。")
			elif _standing < 0.15: menu.flash("吴大爷：站稳了再叫我！",1.2)
			else:
				lifted = true
				camera.yaw = 0.68
				camera.tilt = 0.38
				feet = Supper.LIFT
				body.position = feet
				walking = false
				menu.flash("吴大爷：等我蹬直了，再往外送。")
				audio.play_cue("ratchet")
		"uncle": _hold()
		"cat":
			reserved = true
			menu.flash("阿柚：我坐你旁边。小板凳我自己搬。")
		"guest":
			slow = not slow
			menu.flash("何闲：慢慢来，我还不饿。" if slow else "何闲：来，照常抛。")
		"aunt": menu.flash("吴婶：我说天上那桌，你还真往天上送啊！")
		_: menu.flash("走近乡亲再搭话。按 M 看乡亲们在哪儿。")

func near_label() -> String:
	return {"lift":"E  吴大爷借力","uncle":"E  请二叔停鲸","cat":"E  给阿柚留座","guest":"E  何闲慢动作","aunt":"E  找吴婶搭话"}.get(near,"")

func _move(delta: float) -> Vector3:
	var x := int(_pressed.has(KEY_D) or _pressed.has(KEY_RIGHT)) - int(_pressed.has(KEY_A) or _pressed.has(KEY_LEFT))
	var z := int(_pressed.has(KEY_S) or _pressed.has(KEY_DOWN)) - int(_pressed.has(KEY_W) or _pressed.has(KEY_UP))
	var dir := Vector3(x,0,z).rotated(Vector3.UP,0 if camera.overview else camera.yaw)
	var speed: float = body.settings.run if _pressed.has(KEY_SHIFT) else walk_speed
	if walking:
		dir = destination-feet
		if dir.length() <= speed*delta: walking = false
	if dir.length_squared() > 0.00001:
		_standing = 0
		lifted = false
		if height > 0.0: aiming = false
		body.velocity = global_basis * dir.normalized()*minf(speed*delta,dir.length()) / get_physics_process_delta_time()
		var previous := feet
		body.move_and_slide()
		feet = body.position
		feet.y = 0
		if not Bounds.contains(feet):
			feet = previous
		body.position = feet
		if previous.distance_squared_to(feet)<0.000001: walking = false
		if not aiming: serving.face(dir)
		_step -= delta
		if _step <= 0:
			audio.play_cue("step")
			_step = 0.26
	else:
		body.velocity = Vector3.ZERO
		_standing += delta
	height = move_toward(height,settings.lift_height if lifted else 0.0,delta*8.0)
	return dir.normalized()*walk_speed

func _physics_process(delta: float) -> void:
	if not _foreground or menu.page: return
	if _next_bill >= 0:
		_next_bill -= delta
		if _next_bill <= 0:
			_next_bill = -1
			_panel("done")
			return
	var dt := delta * (aim_speed if aiming else (slow_speed if slow else 1.0))
	var velocity := _move(dt)
	camera.frame(feet,height,delta)
	var event: Dictionary = game.tick(dt)
	if not event.is_empty():
		_result(event)
	if aiming: _preview()
	sight.age += delta
	sight.last_left = maxf(0,sight.last_left-delta)
	_sync(velocity,dt)

func _sync(velocity: Vector3, dt: float) -> void:
	serving.sync(game,feet,height,velocity,dt)
	cast.sync(game,feet,height,dt)
	serving.traveler.visible = camera.overview or camera.position.distance_to(feet+Vector3.UP*(height+1.5)) > 1.1
	near = ""
	var closest := 1.56
	var spots := {"lift":Supper.LIFT,"uncle":Supper.UNCLE,"guest":Supper.BELOW_EAVES,"aunt":Supper.COOK,"cat":Supper.CAT}
	for who in spots:
		var d := feet.distance_to(spots[who])
		if d < closest:
			near = who
			closest = d
	menu.refresh(game,slow,reserved,_hint(),placing)
	sight.queue_redraw()

func _hint() -> String:
	if game.complete: return "三桌齐了！   N  再开一锅     Esc  回首页或歇会儿"
	if placing: return "点地挪荷叶。试试你和屋檐席的半路。   Q  取消"
	if aiming and not forecast.is_empty():
		if forecast.hit >= 0: return "能进碗！松开左键上菜。"
		if forecast.water: return "落进塘里会怎样？松手试试。"
		if forecast.bounce >= 0: return "金线是反弹。挪一点，让落点进碗。"
		if game.mode=="cat": return "从阿柚嘴里送出。瞄准碗口，绿线再松手。"
		return "白线还差一点。走近些，或半空按空格接力。"
	if game.mode=="cat": return "阿柚含住了。按住左键再瞄一次。   R  收回"
	if game.mode=="flying":
		return "这一颗接过了。   R  收回" if game.cat_used else "空格或再点左键，让阿柚接住改投！"
	if lifted: return "大爷托着你。瞄高碗，走动就下来。"
	if _misses >= 2: return "V  看上一手    H  开慢动作    B  借宽口竹圈"
	if near == "lift" and not game.served[2]: return "站稳按 E 借力，瞄准云鲸。   B  请鲸等一等"
	if not near.is_empty(): return "靠近乡亲按 E 搭话     M  看路单     右键拖动转身"
	if not game.served[0] and feet.distance_to(game.bowls[0])<10:
		return "按住左键瞄准红桌上的碗，绿线松手。   右键拖动转身"
	if not game.served[1] and feet.distance_to(game.bowls[1])<13:
		return "先抛向屋檐，半空按空格，接住后再瞄高碗。"
	if not game.served[2] and feet.distance_to(Supper.LIFT)<9:
		return "靠近吴大爷，站稳按 E 借力。   B  请鲸等一等"
	var stop: Dictionary = Route.STOPS[Route.recommended(game.served,feet)]
	return "%s   %d 米      T  前往     M  查看路单" % [stop.name,roundi(feet.distance_to(stop.feet))]

func _result(event: Dictionary) -> void:
	cast.react(event)
	sight.react(event)
	serving.impact(event)
	match event.type:
		"serve":
			_misses = 0
			var i: int = event.index
			menu.flash("%s收到了！  %s" % [menu.TABLES[i],game.methods[i]])
			audio.play_cue("receipt" if game.complete else "knock")
			if game.complete: _next_bill = 1.2
		"pond":
			audio.play_cue("water")
			menu.flash("云鲸探头，停 18 秒。"+("  塘里有客  +1" if event.gain>0 else ""))
		"bounce":
			audio.play_cue("spring")
			menu.flash("笑禾：哈哈哈！  空格还能接！" if not game.cat_used else "笑禾：哈哈哈！",1)
		"miss":
			audio.play_cue("drop")
			_misses += 1
			sight.last_left = 1.65
			menu.flash("差一点，换个方向。按 V 看上一手。" if game.bounced else "落地了。下回趁它还在半空，按空格！")
