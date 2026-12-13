extends "outing.gd"
## 三张牌按最后一次举起的顺序排列。只听最后一个动词，按住停播键可安全放下。
const IDS:=["N10"]
const WORDS:=["送","停","放"]
const RADIO:=preload("grounds.gd").RADIO
const NEAR:=Vector3(-0.95,0,-15.38)
const FAR:=Vector3(-3.23,0,-15.38)
const BREAK:=RADIO+Vector3(0,1.08,0.27)
var table: Node3D
var tiles: Array[Node3D]=[]
var leg: Node3D
var stamp: Node3D
var canes: Node3D
var _waves: Array[Node3D]=[]
var _t:=0.0
var _age:=0.0
var _guide: Label3D

func build() -> void:
	state.merge({"phrase":[],"order":"歇","direction":1,"at":0.0,"height":0.0,"window":false,"put":false,"day":0})
	site.part("Radio",RADIO)
	table=site.part("TrayTable",NEAR)
	for i in 3:
		var p:=M.root(self,_key(i),"Character")
		tiles.append(p)
		var title:=M.label(p,Vector3(0,0,0.02),WORDS[i],"622c24",0.208)
		title.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		title.outline_size=0
		title.visibility_range_begin=0
		var wave:=M.hoop(self,RADIO+Vector3(0,1.37,0.41),0.23,0.017,"ffe58c",0.43)
		wave.rotation.x=PI/2
		_waves.append(wave)
	_guide=M.label(self,RADIO+Vector3.UP*1.96,"","fff2d2",1.68)
	_guide.visibility_range_begin=0
	stamp=M.blocks(table,Vector3(0.35,0.69,0.18),"Label",[
		[0,0,0,19,2,19,"ae4427"],[0,1,0,14,2,14,"f7dfa3"],[0,2,0,7,2,8,"bc5030"]])
	canes=M.root(self,FAR+Vector3(-0.75,1.44,0),"LongChopsticks")
	for side in [-1,1]:
		M.span(canes,Vector3(-0.15,0.14,0.093*side),Vector3(0.69,-0.61,0.026*side),0.047,"d99945")
		M.span(canes,Vector3(-0.15,0.14,0.093*side),Vector3(0.21,-0.17,0.064*side),0.06,"ac412c")
	leg=M.root(self,NEAR,"Guide")
	for j in 7: M.cube(leg,Vector3(-0.38*j,0.028,0.46),Vector3(0.18,0.01,0.08),"f4c45d",0.18)
	_paint()

func _key(i: int) -> Vector3:
	return RADIO+Vector3((i-1)*0.36,0.49,0.23)

func _paint() -> void:
	var t:float=state.at
	table.position=NEAR.lerp(FAR,t)+Vector3.UP*state.height
	var actor: Node3D=actors.N10
	var home: Vector3=site.Roster.GROUND.N10[0]
	actor.position=home.lerp(table.position*Vector3(1,0,1)+Vector3.FORWARD*0.73,clampf(state.height*4.55,0.0,1.0))
	actor.rotation.y=site.yaw("N10") if state.height<=0.013 else sin(_t*3.0)*0.14
	stamp.visible=state.window and state.at>=0.98
	canes.visible=stamp.visible and state.height<=0.01
	if canes.visible:
		canes.rotation.z=0.10+0.092*sin(_t*2.8)
		canes.rotation.y=0.18*cos(_t*1.56)
	for i in 3:
		var q:=fposmod(_t*1.54+float(i)/3,1.0)
		tiles[i].position.y=_key(i).y+(0.026*_age if state.order==WORDS[i] else 0.0)
		_waves[i].visible=q<0.89 and _age>0
		_waves[i].scale=Vector3.ONE*(0.51+1.18*q)
		_waves[i].position.z=RADIO.z+0.41+q*0.44
	_guide.visible=close(RADIO,5.1)
	if _guide.visible:
		var line:=""
		for i in state.phrase: line+=WORDS[i]+"  "
		_guide.text="只听最后一个字" if line=="" else line+"·  "+("就地放稳" if state.order=="歇" else "听见"+state.order)

func action(_id: String) -> String:
	if state.order=="送": return "walk"
	if state.height>0: return "work"
	return "idle"

func busy(_id: String) -> bool:
	return state.height>0 or state.order in ["送","推"]

func rolling(_id: String) -> bool:
	return busy("N10")

func answer(_id: String,i: int) -> void:
	if i==0: _order(1)
	if i==1:
		state.direction=-1
		_order(0)
	if i==2: _halt()

func spots() -> void:
	if site.dining("N10"): return
	if state.order=="歇" and state.at<0.99 and not busy("N10"):
		offer("hand_finish","帮忙搬到窗边",table.position+Vector3.UP*0.72,"停了广播，就能自己来收尾。",0.5)
	for i in 3:
		offer("word"+str(i),"广播「"+WORDS[i]+"」",_key(i),"按次序选牌，最后一个动词一出口就办。桌子到窗边再停、放。",0.18)
	offer("radio_break","长按停播",BREAK,"长按 1.2 秒就地放稳，之后还能接着搬。",0.26)

func use(id: String,hold: bool) -> void:
	if id=="hand_finish":
		host.gesture("hold",0.5)
		state.hand=true
		state.order="推"
		state.put=true
	elif id=="radio_break":
		if not hold: return
		_halt()
		say("广播停了。两勺把两碗都放稳了。","knock")
	else:
		_order(int(id.right(1)))
		match state.order:
			"送": say("两勺贴着黄线走。到窗边，记得喊停！","step")
			"停": say("停！桌子还托着呢。" if state.height>0 else "两勺在原地站得笔直。")
			"放": say("桌子放这儿。两勺先看看有没有洒。","knock")
	save()

func _halt() -> void:
	state.hand=false
	state.order="歇"
	state.put=false
	state.phrase.clear()
	_age=0

func _order(i: int) -> void:
	state.phrase.erase(i)
	state.phrase.append(i)
	state.hand=false
	state.order=WORDS[i]
	_age=1.23
	state.put=state.order=="放"
	if i==0:
		if state.at>=1: state.direction=-1
		elif state.at<=0: state.direction=1

func tick(dt: float) -> void:
	if not close(RADIO,29) and not busy("") and not state.put: return
	_t+=dt
	_age=maxf(0,_age-dt)
	if state.order=="推":
		state.at=move_toward(state.at,1.0,dt*2.54)
		if state.at>=1: state.order="歇"
	elif state.order=="送":
		state.height=move_toward(state.height,0.24,dt*0.94)
		if state.height>=0.239:
			state.at=clampf(state.at+float(state.direction)*dt*0.65,0.0,1.0)
			if state.at>=1.0 or state.at<=0.0: state.order="停"
	elif state.order in ["放","歇"]:
		state.height=move_toward(state.height,0.0,dt*0.86)
		if state.height<=0 and state.put:
			state.put=false
			state.window=state.at>=0.98 and (state.phrase==[0,1,2] or state.get("hand",false))
			if state.window:
				state.day=diary.state.day
				site.contact("N10","桌子正好停在窗边")
				if close(RADIO,12): say("窗外伸来两根长筷子。两勺总算把三个字听全了。","accept")
			save()
	_paint()
