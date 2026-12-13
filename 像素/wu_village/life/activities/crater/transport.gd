extends RefCounted
## 下坑动作控制器。移动沿物理步，抛物线取解析位置，在连续两次采样之间检查下穿。
const Relay = preload("relay.gd")
const Place = preload("stations.gd")
const Flight = preload("../delivery/flight.gd")
const CROSSBAR := 2.4
var site
var game
var mode := ""
var timer := 0.0
var stage := 0
var cargo := Vector3.ZERO
var hoist := 0.0
var _start := Vector3.ZERO
var _base := Vector3.ZERO
var _speed := Vector3.ZERO
var _entry := 0.0
var _attempt := false
var _rescued := false
var _stop := false
var _straight := false
var _gap := 0.0
var _tilt := 0.0
var _span := 0.0
var _flight := Flight.new()
var _origin := Vector3.ZERO
var _view := false
var _held_yaw := 0.0
var _arc := PackedVector3Array()
var _hits := false

func _init(owner) -> void:
	site=owner
	game=site.host

func start(kind: String,index: int) -> void:
	if mode!="": return
	mode=kind
	stage=index
	game.locked=site.code
	timer=0.0
	hoist=0.0
	_gap=0.0
	_stop=false
	_straight=false
	_attempt=false
	_rescued=false
	_start=game.feet
	cargo=Relay.mouth(stage)
	_tilt=game.eye.tilt
	_held_yaw=game.eye.yaw
	_span=game.eye.size
	if kind in ["aim","lift"]:
		site.cat_here(index)
		cargo=Place.board(index)+Vector3.UP*0.22
		game.hud.age=0.0
		_camera()
	site.data.transit=kind

func _camera() -> void:
	# 从井壁一侧看完整五米落差，准星反投影到同一个 X 平面。
	var cam: Camera3D=game.eye
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.05
	cam.position=Vector3(55,Relay.floor_y(stage)+3.5,56.17)
	cam.look_at(cam.position+Vector3.BACK)
	_view=true

func release() -> void:
	mode=""
	site.data.transit=""
	if game.locked==site.code: game.locked=""
	if _view:
		game.eye.size=_span
		game.eye.yaw=_held_yaw
		game.eye.tilt=_tilt
		game.eye.track(game.feet,0.0)
	_view=false
	_arc.clear()
	game.controls.velocity_y=0.0

func keypress(k: int) -> bool:
	if mode=="": return false
	if k==KEY_R: return false
	if k==KEY_F and _can_press(): return false
	if k==KEY_ESCAPE:
		if mode in ["roll","air","cat","pass","lift"]:
			site.recall()
		elif mode in ["rescue","vine"]:
			site.recover()
		else: release()
		return true
	if k==KEY_SPACE and mode=="air" and not _attempt:
		_catch()
		return true
	return k in [KEY_E,KEY_SPACE,KEY_G,KEY_Q,KEY_F,KEY_C,KEY_V,KEY_P,KEY_X]

func _can_press() -> bool:
	return mode=="aim" and game.diary.state.signs[game.diary.state.active]==6

func _catch() -> void:
	var sq=game.sites.square
	var cat: Vector3=sq.cat.global_position
	var valid: bool=sq.data.cat_home=="crater" and game.focus.clear_line(cat+Vector3.UP*0.54,cargo)
	if not _flight.can_relay({"p":cargo,"relay":_attempt},game.item(),cat,valid):
		site.say("阿柚只接凉的，别让它烫着。","cat")
		return
	_attempt=true
	_rescued=not _hits
	mode="cat"
	cargo.y=minf(cargo.y,Relay.floor_y(stage)+6.3)
	sq.data.cat_at=cargo-Vector3.UP*0.86
	game.press.clear()
	site.say("接住了！换个方向再丢。","cat")

func _aim_x() -> float:
	var at: Vector3=game.eye.project_ray_origin(game.cursor)
	return at.x

func _setup_shot() -> void:
	var destination := Relay.mouth(stage+1)
	if mode=="aim":
		_base=Relay.mouth(stage)
		var speed := clampf((_aim_x()-_base.x)/(Relay.AIR_TIME*0.64),-10.0,10.0)
		_entry=speed
		_speed=Vector3(speed*0.64,13.28,0)
	else:
		_base=cargo
		_speed=Vector3(clampf((_aim_x()-cargo.x)/0.92,-7,7),(destination.y-cargo.y)/0.92+8.0*0.92,0)

func _point(t: float) -> Vector3:
	if not _attempt and mode!="pass": return Relay.ball(stage,_entry,t)
	return _base+_speed*t+Vector3.DOWN*8.0*t*t

func _preview() -> void:
	_setup_shot()
	_arc.clear()
	var t := Relay.AIR_TIME if mode=="aim" else 0.92
	for i in 24: _arc.append(_point(i*t/23.0))
	var aim := Relay.mouth(stage+1,site.elapsed+t+(0.23 if mode=="aim" else 0.0))
	_hits=absf(aim.x-_arc[-1].x)<=site.radius(stage+1)

func fire() -> void:
	if mode not in ["aim","cat"]: return
	# 钢卷从 skills.tick 落到板端时，主镜头刚跟过玩家。先恢复预览的投影再读鼠标。
	_camera()
	_preview()
	timer=0.0
	_origin=cargo
	mode="air" if _attempt else "roll"
	site.data.transit=mode
	_arc.clear()
	game.gesture("throw",0.5)
	game.audio.play_cue("spring")

func toss() -> void:
	# 普通手抛只靠手腕高度和重力，不额外抬升。目标仍要实际穿过筐口。
	var eye=game.eye
	var target: int=clampi(roundi((game.feet.y+15.0)/5),1,3)
	var aim := Relay.mouth(target,site.elapsed)
	start("pass",target-1)
	_base=game.feet+Vector3.UP*1.31
	var tip: Vector3=eye.aim_near(game.cursor,aim,Relay.RADIUS)
	var horizontal := tip-_base
	horizontal.y=0
	_speed=horizontal.limit_length(4.1)/0.75
	_speed.y=5.59
	cargo=_base
	game.gesture("throw",0.56)

func _elapsed_air(dt: float) -> void:
	var remain := dt
	while remain>0.00000001:
		var tick := minf(remain,Relay.STEP)
		var p := cargo
		timer+=tick
		cargo=_point(timer)
		var t: float=site.elapsed-remain
		var from := Relay.mouth(stage+1,t)
		var to := Relay.mouth(stage+1,t+tick)
		var u := _flight.cross(p,cargo,from,to,site.radius(stage+1))
		var wall: float=-1.0
		if mode=="pass" or cargo.x<50 or cargo.x>60:
			var ray := PhysicsRayQueryParameters3D.create(p,cargo,3)
			var hit: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty(): wall=p.distance_to(hit.position)/maxf(p.distance_to(cargo),0.0001)
		if u>=0.0 and (wall<0 or u<wall):
			cargo=p.lerp(cargo,u)
			var path := "toss" if mode=="pass" else "leaf"
			site.arrive(stage+1,path,cargo,t+u*tick,_attempt and _rescued)
			return
		if wall>=0 or (cargo.y<=to.y and _speed.y<timer*16.0) or timer>1.75:
			site.miss()
			return
		remain-=tick

func _wind(dt: float) -> void:
	var holding: bool=game.controls.keys.has(KEY_E)
	if holding and not _stop:
		_gap=0
		hoist=minf(5.0,hoist+2.0*dt)
		if not _straight and hoist>=CROSSBAR:
			hoist=1.4
			_stop=true
			site.say("碰着横梁了。松开 E，篮子只退回上一扣。","knock")
	elif not holding:
		_stop=false
		if hoist>=1.75 and hoist<CROSSBAR:
			_gap+=dt
			if _gap>=0.25 and not _straight:
				_straight=true
				game.audio.play_cue("ratchet")
	var bottom := Relay.mouth(stage)
	var top := Relay.mouth(stage+1,site.elapsed)
	cargo=bottom.lerp(top,hoist/5.0)
	if not _straight: cargo.x+=0.38*sin(site.elapsed*5.4)*(1.0-clampf(_gap*4.0,0,1))
	if hoist>=5.0:
		site.arrive(stage+1,"lift",cargo,site.elapsed)
		return
	var help := "收绳   按住 E"
	if _stop: help="先松开 E"
	elif _straight: help="篮子稳了   继续按 E"
	elif hoist>=1.75: help="松开 E   等篮子摆正"
	game.hud.hint="%s    %.1f / 5 米"%[help,hoist]

func _walk(t: float) -> Vector3:
	var lift := mode=="rescue"
	var at := Place.TROLLEY if lift else Place.bed(stage)
	var high := 15.0 if lift else 5.0
	var point := Vector3(at.x,Relay.floor_y(stage),at.z)
	var above := point+Vector3.UP*(high+0.11)
	var end := Vector3(point.x,above.y,59.0)
	if t<0.5: return _start.lerp(point,t/0.5)
	var climb := 1.84*high/5.0
	if t<=0.5+climb: return point.lerp(above,(t-0.5)/climb)
	return above.lerp(end,clampf((t-0.5-climb)/0.42,0.0,1.0))

func motion(v: Vector3,dt: float) -> Vector3:
	if mode=="": return v
	game.controls.velocity_y=0.0
	if mode not in ["vine","rescue"]: return Vector3.ZERO
	return (_walk(timer+dt)-game.feet)/maxf(dt,0.00001)

func _climb() -> void:
	var lift := mode=="rescue"
	var climbed := 6.49 if lift else 2.81
	if timer<climbed:
		game.hud.hint="大爷把你和红薯一块儿端上去" if lift else "沿藤架上爬    R 长按回到台阶"
		return
	if game.feet.distance_to(_walk(timer))>0.42:
		site.recover()
		return
	release()
	if lift:
		site.watch()
	else:
		if site.holds("E15"): game.item().route="vine"
		site.say("踩稳了。把原件放进兜里，就能换一条路。","step")

func update(dt: float) -> void:
	if mode=="": return
	timer+=dt
	if mode in ["aim","roll","air","cat","lift"]: _camera()
	match mode:
		"aim","cat":
			_preview()
			game.hud.hint="左右瞄准    左键送出    右键取消"+("    F 钢卷压板" if _can_press() else "")
		"roll":
			cargo=_origin.lerp(_base,clampf(timer/0.23,0.0,1.0))
			if timer>=0.23:
				mode="air"
				var rest := timer-0.23
				timer=0.0
				_elapsed_air(rest)
		"air","pass":
			timer-=dt
			_elapsed_air(dt)
			if mode=="air": game.hud.hint="空格 / J   阿柚接一次" if not _attempt else "二传出手了"
		"lift": _wind(dt)
		"vine","rescue": _climb()

func overlay(hud) -> void:
	if mode=="lift":
		var origin: Vector2=hud.size*Vector2(0.5,0.13)
		hud.patch(origin-Vector2(160,9),Vector2(320,18),hud.Green)
		hud.draw_rect(Rect2(origin+Vector2(-155,-4),Vector2(310*hoist/5,8)),hud.Yellow)
		hud.draw_rect(Rect2(origin+Vector2(-46.5,-8),Vector2(40,16)),Color("65e09aa0"))
		hud.draw_line(origin+Vector2(-6.2,-11),origin+Vector2(-6.2,11),Color("f57951"),4)
	if mode not in ["aim","cat"]: return
	var tint := Color("ffdc68" if _hits else "ff9364")
	for i in _arc.size():
		hud.draw_circle(game.eye.screen(_arc[i]),3.2 if i%3==0 else 2.0,tint)
	hud.draw_arc(game.eye.screen(_arc[-1]),12,0,TAU,24,tint,2.4)
