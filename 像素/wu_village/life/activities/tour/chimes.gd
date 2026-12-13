extends "outing.gd"
## 用两块竹板的实际法向反射行进方向。板边和空碗都按原来那只蛋的坐标判。
const IDS:=["N08"]
const START:=Vector3(-37.11,0,-6.76)
const A:=START+Vector3(1.26,0,0)
const B:=A+Vector3(0,0,-1.32)
const GOAL:=B+Vector3(1.27,0,0)
const MISSES:=[A+Vector3(0.91,0,0),B+Vector3(0,0,-0.83)]
const ANCHORS:=[START,A,B,GOAL]
const LEVEL:=[0.56,0.39,0.25,0.09]
const CHIME:=A+Vector3(0,0.58,-0.71)
var levers: Array[Node3D]=[]
var chime: Node3D
var ball: Node3D
var shadow: Node3D
var model: Node3D
var _bounce:=0.0
var _blinks:=0.0
var _time:=0.0
var _visiting:=0.0
var _home: Transform3D
var _offstage:=false
var _ring: Node3D
var _arrow: Array[Node3D]=[]

func build() -> void:
	state.merge({"paddle":[false,false],"place":"start","last":0,"at":START,"segment":0,"turn":0.0,"miss":false,"served":false,"bells":0})
	ball=actors.N08
	model=ball.get_node("Model")
	shadow=ball.get_node("ContactShadow")
	levers.append(site.part("Paddle",A+Vector3.UP*LEVEL[1]))
	var second:=levers[0].duplicate()
	add_child(second)
	second.position=B+Vector3.UP*LEVEL[2]
	levers.append(second)
	site.part("Bowl",GOAL)
	chime=site.part("Chime",CHIME)
	M.blocks(self,CHIME,"BellFrame",[
		[33,-13,0,5,91,5,"b07441"],[0,28,0,74,5,7,"e3b661"],[0,26,0,2,8,2,"bb4231"]])
	_ring=M.hoop(self,CHIME,0.23,0.024,"ffc64b",0.87)
	_ring.hide()
	var wood:=M.root(self,START,"TofuRack")
	for i in 3:
		var from: Vector3=ANCHORS[i]+Vector3.UP*LEVEL[i]-START
		var to: Vector3=ANCHORS[i+1]+Vector3.UP*LEVEL[i+1]-START
		for j in 10:
			var u:=from.lerp(to,(j+0.5)*0.1)
			var along: bool=i==1
			var sz:=Vector3(0.49,0.05,0.131) if along else Vector3(0.126,0.05,0.49)
			M.cube(wood,u-Vector3.UP*0.03,sz,["c68e4b","d3a55e","d49b51"][j%3])
			if j in [0,8]:
				M.cube(wood,Vector3(u.x,u.y*0.5-0.021,u.z),Vector3(0.148,u.y-0.042,0.15),"95643c")
	for i in 2:
		var grass:=M.root(self,MISSES[i],"Nest")
		M.dish(grass,Vector3.UP*0.052,0.39,0.28,0.105,"7c9238")
		for j in 14:
			var angle:=TAU*j/14.0
			var tuft:=M.cube(grass,Vector3(0.28*sin(angle),0.1,0.28*cos(angle)),Vector3(0.09,0.22,0.09),"b4b94e" if j%2 else "97a349")
			tuft.rotation=Vector3(0.56,angle,0)
		var arrow:=M.root(self,levers[i].position+Vector3.UP*0.29,"Ribbon")
		_arrow.append(arrow)
		M.cube(arrow,Vector3(0,0,0.22),Vector3(0.065,0.022,0.36),"f5d04d",0.29)
		for d in [-1,1]:
			M.span(arrow,Vector3(0,0,0.43),Vector3(d*0.119,0,0.28),0.053,"ffeb9a")
	_update_boards()
	_place()

func _update_boards() -> void:
	for i in 2:
		levers[i].rotation.y=PI/4 if state.paddle[i] else float(i)*PI/2
		# 摆在切点外一只蛋壳半径处，避免转弯时木板穿过蛋心。
		var sign_out: float=1.0 if i==0 else -1.0
		levers[i].position=ANCHORS[i+1]+Vector3.UP*LEVEL[i+1]+levers[i].basis.z*0.192*sign_out
		var exit:=_exit_dir(i)
		_arrow[i].rotation.y=atan2(exit.x,exit.z)

func _exit_dir(index: int) -> Vector3:
	var incoming: Vector3=ANCHORS[index].direction_to(ANCHORS[index+1])
	return incoming.bounce(levers[index].basis.z.normalized())

func action(_id: String) -> String:
	if _bounce>0: return "react"
	return "work" if state.place=="run" else "idle"

func busy(_id: String) -> bool:
	return state.place=="run"

func rolling(_id: String) -> bool:
	return true

func answer(_id: String,i: int) -> void:
	if i==0: _turn(0)
	elif i==1: _sound()
	else: _bounce=0.75

func _turn(i: int) -> void:
	state.paddle[i]=not state.paddle[i]
	_update_boards()

func spots() -> void:
	if site.dining("N08") or state.place=="run": return
	for i in 2:
		offer("paddle"+str(i+1),"转"+("第一" if not i else "第二")+"块板",levers[i].position+Vector3.UP*0.13,"金箭头指向滚出去的方向。",0.32)
	if state.place in ["grass","bowl"]:
		offer("try_roll","再滚一趟" if state.place=="bowl" else "抱回上一段",ball.position+Vector3.UP*0.09,"在草窝就能把它抱回最近那段。",0.32,0.14)
	else:
		offer("roll_it","放溜圆下坡",ball.position+Vector3(0,0.01,0.27),"瞧瞧两支箭头，让它掉到空碗里。",0.23)
	offer("laugh_catch","听铃找笑禾",CHIME,"路过铃铛，它跟公厨那位就一起笑。",0.21)

func use(key: String,_hold: bool) -> void:
	match key:
		"paddle1","paddle2":
			_turn(0 if key=="paddle1" else 1)
			say("听，板卡住了。顺着箭头再看看。","ratchet")
		"try_roll":
			if state.place=="bowl":
				state.last=0
				_visiting=0
			state.place="start"
			state.segment=state.last
			state.miss=false
			state.at=ANCHORS[state.last]
			state.turn=0.0
			_place()
			say("从铃铛前面接着滚。" if state.last else "又回到坡顶了。")
		"roll_it":
			state.place="run"
			state.at=ANCHORS[state.last]
			state.segment=state.last
			state.turn=0.0
			state.miss=false
			_bounce=0.0
			say("留神看板子。","ratchet")
		"laugh_catch":
			_sound()
			_call_frog()
	save()

func _roll(dt: float) -> void:
	var i: int=state.segment
	var end: Vector3=MISSES[i-1] if state.miss else ANCHORS[i+1]
	var old: Vector3=state.at
	var start: Vector3=ANCHORS[i]
	var k:=1.66+float(i)*0.31+old.distance_to(start)*0.37
	state.at=old.move_toward(end,k*dt)
	state.turn+=old.distance_to(state.at)/0.153
	if not state.miss and i==1 and old.z>CHIME.z and state.at.z<=CHIME.z:
		state.bells+=1
		_sound()
		_call_frog()
	if state.at!=end: return
	if state.miss:
		state.place="grass"
		state.last=i-1
		_bounce=0.35
		if close(START,14): say("草窝接住了。转一转板，再从这一段来。","step")
	elif i==2:
		state.place="bowl"
		state.served=true
		_bounce=0.43
		site.contact("N08","在空碗里碰见了溜圆")
		if close(START,14): say("蛋先入席了，正从碗里往外看。","knock")
	else:
		state.segment+=1
		state.miss=_exit_dir(i).dot(end.direction_to(ANCHORS[i+2]))<0.95
		if close(START,14): host.audio.play_cue("knock")
		return
	save()

func _place() -> void:
	var at: Vector3=state.at
	var h: float=LEVEL[state.last]
	var tilt:=0.0
	var i: int=state.segment
	if state.place=="grass": h=0.096
	elif state.place=="bowl": h=0.098
	elif state.place=="run":
		var finish: Vector3=MISSES[i-1] if state.miss else ANCHORS[i+1]
		var fraction: float=ANCHORS[i].distance_to(at)/ANCHORS[i].distance_to(finish)
		h=lerpf(LEVEL[i],0.096 if state.miss else LEVEL[i+1],fraction)
		if state.miss: h+=0.12*sin(fraction*PI)
		tilt=state.turn
	ball.position=at+Vector3.UP*(h+0.19*_bounce*absf(sin(_time*13)))
	# 溜圆的壳以身体中心滚动，接触阴影跟着脚下的竹板，不随壳翻转。
	ball.rotation.y=site.yaw("N08")
	var axis:=Vector3.LEFT if i==1 else Vector3.FORWARD
	var rot:=Basis(axis.rotated(Vector3.UP,-ball.rotation.y),tilt)
	var centre:=Vector3.UP*0.154
	model.transform=Transform3D(rot,centre-rot*centre)
	shadow.position.y=0.012-(ball.position.y-h)

func _sound() -> void:
	_blinks=0.63
	if close(START,14): host.audio.play_cue("knock")

func _call_frog() -> void:
	if not close(START,12) or site.dining("G02") or host.sites.delivery.state!="free": return
	_visiting=6.2
	host.sites.delivery.view.leaf.laugh()

func restore() -> void:
	if _offstage:
		host.sites.delivery.view.leaf.frog.global_transform=_home
		_offstage=false

func _visitor(dt: float) -> void:
	if _visiting<=0: return
	_visiting=maxf(0,_visiting-dt)
	if _visiting==0 or not close(START,12) or site.dining("G02") or host.sites.delivery.state!="free":
		_visiting=0
		return
	var frog: Node3D=host.sites.delivery.view.leaf.frog
	_home=frog.global_transform
	_offstage=true
	var fraction:=clampf((6.2-_visiting)*1.22,0,1)
	var arc:=1.57*sin(PI*fraction)+0.11*absf(sin(_time*6.3))
	frog.global_position=GOAL+Vector3(0.42+3.68*(1.0-fraction),0.14+arc,0.71)
	frog.global_rotation.y=-0.95

func tick(dt: float) -> void:
	_visitor(dt)
	if not close(START,38) and not busy("N08"): return
	_time+=dt
	_bounce=maxf(0,_bounce-dt)
	_blinks=maxf(0,_blinks-dt)
	if state.place=="run": _roll(dt)
	chime.rotation.z=_blinks*0.79*sin(_time*18)
	_ring.visible=_blinks>0
	_ring.scale=Vector3.ONE*(1.83-1.9*_blinks)
	_place()
