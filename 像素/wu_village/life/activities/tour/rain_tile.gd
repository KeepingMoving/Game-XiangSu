extends "outing.gd"
## 团子用瓦片接三点落雨，影响旁边的星光小角。球赛依然要实地放映。
const IDS:=["G33"]
const WATER:=Vector3(80.96,0,-79.65)
const TRAY:=WATER+Vector3.UP*0.85
var slab: Node3D
var echo: Node3D
var drops: Array[Node3D]=[]
var rounds:=0
var ring: Node3D
var _time:=0.0
var _last:=0.0
var _patter:=0.0

func build() -> void:
	state.merge({"angle":0,"heard":false,"step":1})
	M.blocks(self,WATER,"Eaves",[
		[0,38,-26,7,76,8,"7e482d"],[0,154,-26,7,177,8,"745234"],[0,78,0,64,8,68,"aa6a3b"],
		[0,244,-5,44,5,56,"405869"],[0,244,24,12,6,12,"698794"]])
	slab=M.root(self,TRAY,"ClayTile")
	for j in range(-3,4):
		var v:=M.cube(slab,Vector3(j*0.067,0.007*j*j,0),Vector3(0.075,0.04,0.54),"9e412a" if j%2==0 else "bb5233")
		v.rotation.z=0.19*j
	for j in 4: drops.append(M.dish(self,Vector3.ZERO,0.039,0.026,0.13,"a6e1ea",0.33,0.92))
	echo=M.root(self,WATER+Vector3(0,0.86,-0.23),"NightWindow")
	M.hoop(echo,Vector3.UP*0.8,0.31,0.024,"ffc66e",0.49).rotation.x=PI/2
	for i in 9:
		var pt:=Vector3(0.29*sin(i*TAU/9),0.8+0.29*cos(i*TAU/9),0)
		M.cube(echo,pt,Vector3.ONE*0.044,"ffe5a8",0.92)
	ring=M.hoop(self,TRAY,0.17,0.029,"99f7ef",0.53)
	_refresh()

func _refresh() -> void:
	echo.visible=state.heard
	slab.rotation.y=PI/2*state.angle
	slab.position=TRAY+Vector3(-0.33+state.angle*0.33,0.0,0.16)

func spots() -> void:
	if not site.dining("G33"):
		offer("tile","换一面瓦" if state.heard else "挪动旧瓦",slab.position+Vector3.UP*0.04,"把瓦挪到檐水下面，听见三声，看看团子的耳朵。",0.44)

func _place(index: int) -> void:
	state.angle=index
	rounds=0
	_patter=0
	_refresh()

func answer(_id: String,index: int) -> void:
	if index==0: _place(1)
	_last=4.2

func use(_id: String,_hold: bool) -> void:
	# 到轨道末端时反向一格，避免从右侧直接跳回左边。
	if state.angle==2: state.step=-1
	elif state.angle==0: state.step=1
	_place(state.angle+state.step)
	say("瓦片收着水，等几滴。" if _under() else "水珠落在瓦外头，往旁边挪挪。","knock")
	save()

func _under() -> bool:
	var p:=slab.to_local(WATER+Vector3(0,0.87,0.24))
	return absf(p.x)<0.215 and absf(p.z)<0.265

func action(_id: String) -> String:
	return "work" if _last>0 else "idle"

func tick(dt: float) -> void:
	if not close(WATER,25): return
	_last=maxf(0.0,_last-dt)
	_time+=dt
	var inset:=_under()
	var hearing: bool=close(WATER,8) and not site.dining("G33")
	var drop:=fmod(_time,0.61)
	for i in 4:
		var f:=fmod(drop+i*0.037,0.61)/0.61
		drops[i].position=WATER+Vector3(0,2.4-1.5*f*f,0.24)
		drops[i].scale=Vector3.ONE*(1.0-0.16*i)
	if drop+0.000001<dt:
		if inset and hearing:
			_last=1.2
			rounds+=1
			_patter=0.34
			host.audio.play_cue("water" if rounds%2 else "knock")
			if rounds>=3 and not state.heard:
				state.heard=true
				site.contact("G33","陪团子听雨打瓦")
				_refresh()
				save()
				say("瓦缝里亮起一小圈月光。团子把耳朵贴了上去。","water")
	if not inset or not hearing: rounds=0
	_patter=maxf(0,_patter-dt)
	ring.visible=_patter>0
	if ring.visible:
		ring.position=WATER+Vector3(0,0.924,0.24)
		ring.scale=Vector3.ONE*(1.12-2.4*_patter)
	slab.rotation.z=0.29*_patter*sin(_time*24)
	echo.rotation.z=_time*0.12
