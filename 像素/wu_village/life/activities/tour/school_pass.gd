extends "outing.gd"
## 本人、合照与地上九道影子分开。伞是否连通只读 E04 的实际阴影片。
const IDS:=["G07","G08","G09"]
const PHOTO:=Vector3(32.28,1.22,-66.78)
const WOOL:=Vector3(36.12,0.74,-69.41)
var school
var canopy: Node3D
var photos: Array[Node3D]=[]
var marked: Node3D
var holder: Node3D
var hood: Node3D
var crutch: Node3D
var gap: Node3D
var _word: Label3D
var _last:=-1
var _echo:=0.0
var _flash:=0.0
var _cloud: Node3D
var _shapes: Array=[]
var _clock:=0.0

func build() -> void:
	state.merge({"umbrella":false,"ticket":-1,"hush":false,"group":false,"rang":0})
	school=host.sites.school
	canopy=Props.umbrella(self,Vector3(34.46,0,-69.19),["406c87","fbe0ad"])
	_cloud=M.dish(self,Vector3(34.63,0.022,-68.75),1.15,1.15,0.023,"183440",0,0.42)
	canopy.scale=Vector3.ONE*(0.91 if state.umbrella else 0.01)
	# 借来的小伞只动在树下的两个人之间，不改主路。
	holder=M.blocks(self,PHOTO,"NinePrints",[
		[0,0,0,134,113,8,"7a4930"],[0,0,5,125,105,4,"206258"],
		[-51,-69,0,7,106,7,"91592e"],[51,-69,0,7,106,7,"91592e"],
		[0,59,1,147,8,15,"a04327"]])
	for i in 9:
		var p:=Vector3((i%3-1)*0.398,(1-floori(i/3.0))*0.323,0.09)
		var card:=M.blocks(holder,p,"Print",[
			[0,0,0,32,27,2,"ffeac2"],[0,1,2,28,20,2,["699484","a66c42","6c959f"][i%3]],
			[0,2,4,13,11,1,"fac28e"],[0,8,4,17,5,1,"3b3e53"],[-4,6,5,6,4,2,"5da5c7"],
			[4,6,5,6,4,2,"5da5c7"],[-3,1,6,2,2,1,"422f2f"],[3,1,6,2,2,1,"422f2f"],
			[0,-6,4,18,5,2,"f07c37"],[0,13,3,4,5,3,"c94d23"]])
		card.rotation.z=0.05*sin(2.7*i)
		photos.append(card)
	marked=M.hoop(holder,Vector3.ZERO,0.211,0.026,"ffb937",0.39)
	marked.rotation.x=PI/2
	var slip:=M.label(holder,Vector3(0,0.87,0.02),"九人合照","ffedcf",0.85)
	slip.outline_size=18
	hood=M.blocks(actors.G09,Vector3(0,0.55,0),"Knitted",[
		[0,0,0,55,18,51,"457968"],[0,10,0,45,7,43,"e4cc91"],
		[0,15,0,37,9,35,"b8492e"],[0,22,0,15,12,14,"ffefcb"]])
	var seat:=Props.seat(self,WOOL-Vector3.UP*WOOL.y)
	seat.scale.y=1.15
	M.blocks(self,WOOL-Vector3.UP*0.12,"Yarn",[[0,0,0,42,15,27,"498479"],[0,10,0,32,9,24,"d66c41"],[0,14,0,12,8,21,"f9de89"]])
	crutch=M.blocks(school.pupil,Vector3(-0.4,0.044,0.1),"WalkingStick",[
		[0,0,0,6,3,75,"5f4432"],[0,0,-38,31,3,8,"3b2720"],[0,0,37,10,3,6,"eea745"]])
	gap=M.blocks(self,Vector3.ZERO,"MissingSunPatch",[
		[-8,0,0,30,2,8,"fcad3b"],[5,0,0,14,2,20,"fdd276"],[15,0,0,10,2,10,"ffbc54"]])
	_word=M.label(gap,Vector3.UP*0.31,"这儿烫","ffe6a6",0.63)
	for j in 3:
		var ring:=M.hoop(self,Vector3.ZERO,0.26,0.022,"f6d275",0.47)
		_shapes.append(ring)
	_refresh()

func _refresh() -> void:
	marked.visible=state.ticket>=0
	if marked.visible: marked.position=photos[state.ticket].position+Vector3.BACK*0.12
	hood.visible=state.hush
	canopy.visible=state.umbrella
	_cloud.visible=state.umbrella

func spots() -> void:
	if not close(school.START,12.0): return
	if not site.dining("G08"):
		offer("prints","在合照里找自己",PHOTO+Vector3.BACK*0.22,"票角带面汤的是左上角那个。",0.46)
	if not site.dining("G09"):
		offer("bell_cap","摘绒套" if state.hush else "给铃铛戴绒套",WOOL,"铃再响一次，听听声音从哪儿传来。")
	if not site.dining("G07"):
		offer("sunshade","收起借来的小伞" if state.umbrella else "借伞给卷卷",Vector3(34.44,1.18,-69.09),"只给卷卷本人遮住头顶。")

func use(id: String,_hold: bool) -> void:
	match id:
		"prints":
			state.ticket=(state.ticket+1)%9
			_flash=0.64
			if state.ticket==0:
				site.contact("G08","找出了吃过一碗面的那个我")
				say("照片左上角那张，鼻尖还沾着葱。","paper")
			else:
				say("这张票是空的。再往前翻翻。","paper")
		"bell_cap":
			state.hush=not state.hush
			_ring()
			site.contact("G09","给铃铛试了件衣服")
		"sunshade":
			state.umbrella=not state.umbrella
			site.contact("G07","帮卷卷照看影子")
			say("头顶凉了。它的影子还差三把伞。" if state.umbrella else "伞拢起来了。","paper")
	_refresh()
	save()

func _ring() -> void:
	state.rang+=1
	_echo=1.08
	host.audio.play_cue("knock" if state.hush else "schoolbell")

func answer(id: String,choice: int) -> void:
	match id:
		"G07": state.umbrella=true
		"G08":
			if choice<2: state.ticket=0
			state.group=choice==1
			_flash=1.2
		"G09":
			if choice<2: state.hush=choice==0
			_ring()
	_refresh()

func action(id: String) -> String:
	if id=="G07" and not school.data.done: return "work"
	if id=="G09" and _echo>0: return "work"
	if id=="G08" and _flash>0: return "work"
	return "idle"

func tick(dt: float) -> void:
	if not close(school.START,28): return
	_clock+=dt
	if _last<0: _last=school.data.safe
	if school.data.safe!=_last:
		_last=school.data.safe
		if not site.dining("G09") and not school.data.done: _ring()
	if state.umbrella:
		canopy.scale=canopy.scale.move_toward(Vector3.ONE,dt*4.0)
		_cloud.scale=canopy.scale
	if not canopy.visible: canopy.scale=Vector3.ONE*0.024
	crutch.visible=not school.data.done
	crutch.rotation.y=0.16*sin(_clock*5.2)
	gap.visible=school.gap.is_finite() and not school.data.done
	if gap.visible:
		gap.position=school.gap+Vector3.UP*(0.076+sin(_clock*5.1)*0.04)
		gap.rotation.y=school.pointing
		_word.visible=school.data.participated
	for j in 3:
		var ring: Node3D=_shapes[j]
		var pct:=1.0-_echo/1.08-j*0.17
		ring.visible=not site.dining("G09") and pct>0 and pct<0.63
		if ring.visible:
			ring.position=actors.G09.position+Vector3.UP*(0.52+pct*1.7)
			ring.scale=Vector3.ONE*(0.52+pct*(0.72 if state.hush else 2.2))
	_echo=maxf(0,_echo-dt)
	if _flash>0:
		_flash=maxf(0,_flash-dt)
		for i in 9:
			var margin:float=_flash if i==state.ticket else _flash*0.24
			photos[i].scale=Vector3.ONE*(1.0+minf(0.36,margin)*0.4)
	school.gather(state.group)
