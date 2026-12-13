extends "outing.gd"
## 纸箱的外宽、猫洞和布帘共用一处世界坐标。猫能穿时门还关着，人要等绳子拉到底。
const IDS:=["N04"]
const START:=Vector3(19.74,0,23.97)
const GATE:=preload("grounds.gd").FRAME
const MAT:=GATE+Vector3.FORWARD*1.11
const GAP:=0.44
const WIDTH:=1.02
const PULLEY:=GATE+Vector3(-0.65,1.16,0)
const END:=GATE+Vector3(-0.63,0.52,-0.32)
var cat: Node3D
var mat: Node3D
var rope: MeshInstance3D
var blocker: StaticBody3D
var linen: Node3D
var edge: Node3D
var grip: Node3D
var pillow: Node3D
var sunshine: Node3D
var _t:=0.0
var _nudge:=0.0

func build() -> void:
	state.merge({"sun":false,"thread":false,"open":false,"status":"idle","slide":0.0,"lift":0.0,"pull":false,"first":0})
	cat=actors.N04
	site.part("Lintel",GATE).scale.y=1.59
	var wood: Array=[]
	for side in [-1,1]:
		var n:=9 if side>0 else 3
		for i in n:
			var x: int=side*(75+i*28)
			var h:=88+i%3*5
			wood.append([x,h*0.5,0,15,h,10,"ac7043" if i%2 else "bc8153"])
			wood.append([x,h-8,0,17,8,12,"dda965"])
			wood.append([x,72,6,4,4,4,"57382b"])
		for y in [23,72]: wood.append([side*(61+14*n),y,0,28*n,11,12,"8d5538"])
		wood.append([side*59,95,0,10,190,14,"88553a"])
	M.blocks(self,GATE,"ChestnutFence",wood)
	M.body(self,GATE+Vector3.UP*2.17,Vector3(1.31,0.35,0.16))
	mat=site.part("ReedMat",MAT)
	linen=site.part("Calico",GATE+Vector3.UP*2.21)
	# 帘下有低窄小门，两侧缝进垂布。
	linen.scale.y=1.32
	edge=M.root(self,GATE,"Flap")
	for side in [-1,1]:
		M.blocks(edge,Vector3(side*(0.5+GAP*0.5)*0.5,0.27,0),"Tassels",[
			[0,0,0,(1-GAP)*50,54,4,"35587a"],[0,-22,0,28,5,5,"e5dbb8"],
			[0,3,0,9,9,6,"b5dbd0"]])
	blocker=M.body(self,GATE+Vector3.UP*0.99,Vector3(1.13,1.98,0.11))
	grip=M.blocks(self,END,"Toggle",[[0,0,0,18,6,6,"ae3723"],[0,-6,0,4,13,3,"f3b743"],[0,-13,0,6,9,6,"a6392b"]])
	rope=M.span(self,PULLEY,END,0.021,"e4a239")
	sunshine=M.dish(self,MAT+Vector3.UP*0.047,0.57,0.59,0.008,"ffde6b",0.76,0.38)
	sunshine.scale.z=0.78
	pillow=M.blocks(self,MAT+Vector3(0,0.06,-0.26),"Pillow",[
		[0,4,0,43,8,23,"f5ddaf"],[0,9,0,37,5,19,"fff5de"],[-10,12,0,6,3,20,"b44035"]])
	_paint()

func width() -> float:
	return WIDTH*cat.scale.x

func busy(_id: String) -> bool:
	return state.status in ["through","back"] or (state.thread and not state.open) or state.pull

func rolling(_id: String) -> bool:
	return state.status in ["through","back"]

func action(_id: String) -> String:
	if state.status=="snooze": return "sit"
	if rolling(""): return "walk"
	return "work" if state.thread else "idle"

func answer(_id: String,i: int) -> void:
	_nudge=1.4
	if i==1 and state.status=="idle":
		state.sun=true
		_go()

func _paint() -> void:
	var t: float=state.slide
	var step:=smoothstep(0.0,1.0,t)
	var fold:=smoothstep(0.18,0.37,t)*(1-smoothstep(0.63,0.84,t))
	cat.position=START.lerp(MAT,step)
	cat.position.y+=0.06*step
	cat.rotation.y=site.yaw("N04")+0.18*_nudge*sin(_t*7)+PI*fold
	cat.scale=Vector3(1.0-0.604*fold,1.0-0.41*fold,1.0-0.32*fold) if not state.open else Vector3.ONE
	pillow.visible=state.first>0 and diary.state.day>state.first
	grip.visible=not state.open
	grip.position=END if state.slide>=0.999 else cat.position+Vector3(-0.42*cat.scale.x,0.34,0.1)
	if state.pull: grip.position.y-=0.27*state.lift
	rope.visible=not state.open
	if rope.visible:
		var end: Vector3=grip.position if state.thread else GATE+Vector3(-0.68,0.69,0)
		M.beam(rope,PULLEY,end)
		grip.position=end
	var lift: float=state.lift
	linen.scale.y=1.32-1.17*lift
	edge.position=GATE+Vector3.UP*2.00*lift
	edge.scale.y=1.0-0.82*lift
	sunshine.position.x=MAT.x+(0.0 if state.sun else 0.98)
	blocker.collision_layer=0 if state.open else 1

func spots() -> void:
	if site.dining("N04") or state.pull: return
	if not state.thread and not state.open:
		offer("thread","把绳头塞进纸箱",START+Vector3(-0.42,0.28,0.22),"给纸箱穿绳。另一头的垫子要晒暖。",0.28)
	if state.thread and state.status=="idle":
		offer("untie_cat","抽回绳头",START+Vector3(-0.42,0.28,0.22),"放它先睡一会儿。",0.29)
	if not rolling(""):
		offer("sun_mat","挪开日头" if state.sun else "把草垫挪到阳光下",MAT+Vector3(0.27,0.16,0.11),"挪一下日头，摊摊就醒了。后面也能绕过去。",0.45)
	if state.thread and state.status=="snooze" and not state.open:
		offer("lift_cord","拉绳起帘",END,"绳子到这头了，拉开帘子给人走。",0.33,0.23)

func _go() -> void:
	if state.sun and state.status=="idle" and (state.thread or state.open):
		state.status="through"
		say("摊摊正往门缝里挤。去另一边接绳吧。","paper")
	elif not state.sun and state.status=="snooze":
		state.status="back"
		say("箱底打了个哈欠，朝你这头挪过来了。")

func use(id: String,_hold: bool) -> void:
	match id:
		"untie_cat":
			state.thread=false
			say("它把爪子收起来，给你让出绳子。")
		"thread":
			state.thread=true
			if not state.sun: say("箱子睡着了。绕过去，让草垫晒点太阳。","paper")
		"sun_mat":
			state.sun=not state.sun
			if not state.thread and not state.open: say("纸箱边有一截绳头，塞进去试试。")
		"lift_cord":
			if state.status!="snooze": return
			state.pull=true
			state.first=diary.state.day
			say("嘿！一只纸箱带进来一条路。","ratchet")
	_go()
	save()

func tick(dt: float) -> void:
	if not busy("") and not close(GATE,31): return
	_t+=dt
	_nudge=maxf(0,_nudge-dt)
	if rolling(""):
		var end:=1.0 if state.status=="through" else 0.0
		state.slide=move_toward(state.slide,end,dt/1.56)
		if is_equal_approx(float(state.slide),end):
			state.status="snooze" if end>0.0 else "idle"
			if close(GATE,9) and not state.open and end>0.0: say("绳头到了垫子这边，往下拉一把。","knock")
	if state.pull:
		state.lift=minf(1.0,state.lift+dt*1.58)
		if state.lift>=1:
			state.pull=false
			state.thread=false
			state.open=true
			site.contact("N04","给摊摊一米阳光，换来一条近路")
			save()
	_paint()
