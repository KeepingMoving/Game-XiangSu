extends Node3D
## 红薯坡的短沟，与格子共用一份原土状态。浇水和推薯都不发道具。
const M=preload("../../scenery/shapes.gd")
const Water=preload("irrigation.gd")
const CAN:=Vector3(38.63,0,38.16)
const START:=Vector3(37.907,0.26,37.8)
const GOAL:=START+Vector3.FORWARD*Water.SLIP
const PLANTS:=[Vector2i(37,37),Vector2i(37,36),Vector2i(37,35)]
var pit
var soil
var s:Dictionary
var ripples:Node3D
var yam:Node3D
var sprouts:Array[Node3D]=[]
var bucket:Node3D
var basket:Node3D
var launcher:Node3D
var recall:Node3D
var drops:Array[Node3D]=[]
var _spray:=0.0
var _clock:=0.0
var _bits:=-1

func setup(site) -> void:
	pit=site
	soil=site.soil
	_build()
	_attach()
	_sync()

func _attach() -> void:
	s=soil.data.beds.slope.get_or_add("canal",{"bits":0,"left":0.0,"distance":0.0,"to":0.0,"time":0.0})
	_spray=0.0
	_bits=-1

func _build() -> void:
	bucket=M.root(self,CAN,"Dipper")
	M.dish(bucket,Vector3.UP*0.295,0.256,0.20,0.44,"4c8487")
	M.hoop(bucket,Vector3.UP*0.52,0.248,0.045,"f0e0aa")
	M.hoop(bucket,Vector3.UP*0.13,0.21,0.027,"e6cc95")
	M.dish(bucket,Vector3.UP*0.515,0.222,0.21,0.019,"82d2da",0.16)
	M.span(bucket,Vector3(-0.08,0.48,0.02),Vector3(0.31,0.83,0.05),0.06,"b17236")
	M.dish(bucket,Vector3(-0.1,0.54,0),0.099,0.079,0.082,"e8aa5e")
	M.blocks(self,CAN,"DipperStand",[[0,5,0,51,9,47,"9d532d"],[0,10,0,42,5,41,"704531"]])
	launcher=M.blocks(self,START-Vector3.UP*0.26,"Launcher",[[0,8,22,44,15,11,"86432c"],
		[-19,13,16,5,24,23,"f4b561"],[19,13,16,5,24,23,"f4b561"],[0,16,21,28,4,11,"ba422b"],
		[0,20,21,14,4,5,"ffe19c"],[0,22,24,7,4,6,"ffde87"]])
	recall=M.blocks(launcher,Vector3(0.13,0.18,0.2),"Recall",[
		[0,12,0,5,24,5,"723f27"],[0,25,0,14,8,10,"cd3c21"],[0,31,0,11,5,8,"ee5937"],
		[0,35,0,7,3,7,"ffd872"],[0,20,0,7,4,7,"ebad42"]])
	M.hoop(recall,Vector3(0,0.31,0),0.112,0.026,"ffcf70",0.52)
	yam=M.blocks(self,START,"Root",[
		[0,0,0,24,23,24,"b7504f"],[-12,0,0,8,15,15,"d36151"],[13,0,0,8,16,17,"a43b4b"],
		[17,2,0,6,9,9,"87334c"],[19,7,0,2,6,3,"fead71"],[-5,9,9,8,4,5,"fc8d68"],
		[-13,8,4,6,6,7,"ffab66"],[-17,2,0,11,8,6,"a44248"],[-22,6,0,3,8,3,"9a4a2f"]])
	basket=M.root(self,GOAL-Vector3.UP*0.26,"Basket")
	M.dish(basket,Vector3.UP*0.07,0.29,0.24,0.11,"946138")
	for h in [0.135,0.20,0.266]:
		M.hoop(basket,Vector3.UP*h,0.29+(h-0.135)*0.34,0.055,"bf824d" if h<0.26 else "f5c373")
	for i in 12:
		var q:Vector3=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.0)
		M.span(basket,q*0.24+Vector3.UP*0.06,q*0.34+Vector3.UP*0.28,0.038,"dfad66")
	ripples=M.root(self,Vector3.ZERO,"WetFurrow")
	for c in PLANTS:
		var p:=Vector3(c.x+0.5,0.017,c.y+0.5)
		var n:=M.blocks(self,p,"NewLeaf",[
			[0,26,0,4,51,4,"598238"],[4,47,5,19,4,15,"8eaf32"],[-8,55,-6,21,6,14,"628f36"],
			[-14,61,-8,13,6,11,"92bb41"],[11,51,8,11,5,12,"b5c946"],[-4,60,-2,4,18,4,"72922b"],
			[-5,70,-2,9,7,8,"ffec92"],[-3,73,-4,6,5,6,"fff4d1"]])
		sprouts.append(n)
		var mud:=M.cube(ripples,p,Vector3(0.987,0.012,0.987),"743928")
		mud.material_override.roughness=0.16
		mud.material_override.metallic_specular=0.73
		var puddle:=M.cube(ripples,p+Vector3(0.379,0.012,0),Vector3(0.29,0.012,0.979),"85cacc",0.03,0.52)
		puddle.material_override.roughness=0.08
		for i in 4:
			M.cube(ripples,p+Vector3(0.34+0.06*sin(c.y+i),0.021,0.17*i-0.3),Vector3(0.089+0.011*i,0.007,0.027),"defff0",0.34)
	for i in 12: drops.append(M.cube(self,CAN,Vector3(0.052,0.086,0.052),"a2e1ed",0.17))

func spots() -> void:
	if not pit.host.item().is_empty() or not pit.close(CAN,10.5): return
	pit.spot("sprinkle","请雨龙浇水" if pit._rain() else "浇一瓢水",CAN+Vector3.UP*0.57,0.36,"哪一垄的叶子高，哪一垄就滑。")
	if s.time<=0.0 and _bits==7:
		pit.spot("roll_root","回拉再推" if s.distance>0 else "推红薯",recall.global_position+Vector3.UP*0.28 if s.distance>0 else START,0.37,"瞄准竹筐。泥地上有条很浅的沟。")

func use(id:String) -> void:
	if id=="sprinkle":
		pit.host.gesture("water",0.52)
		_spray=0.76
		s.left=Water.WET
		s.bits|=_bits
		if _bits!=7: pit.say("地翻开了。明天再来推薯吧。","water")
		else: pit.say("这回能滑到竹筐吗？","water")
	elif id=="roll_root" and s.time<=0 and _bits==7:
		pit.host.gesture("serve",0.32)
		s.from=s.distance
		s.to=Water.SLIP if wet() else 1.0
		s.time=1.16 if s.from>0 else 0.94
		pit.host.audio.play_cue("drop")
	_sync()
	pit.diary.save()

func green() -> int:
	var n:=0
	for j in 3:
		if s.bits&_bits&(1<<j): n+=1
	return n

func distance_slid() -> float:
	return s.distance

func hit() -> bool:
	return _bits==7 and s.time<=0 and is_equal_approx(s.distance,Water.SLIP)

func wet() -> bool:
	return s.left>0.000001

func _sync() -> void:
	_bits=0
	for j in 3:
		if Water.crop(soil,PLANTS[j]): _bits|=1<<j
		sprouts[j].visible=bool(s.bits&_bits&(1<<j))
		for k in 6: ripples.get_child(j*6+k).visible=sprouts[j].visible
	ripples.visible=wet()
	basket.visible=_bits==7
	yam.visible=basket.visible
	launcher.visible=basket.visible
	_motion()

func _motion() -> void:
	recall.visible=s.distance>0 or s.time>0
	recall.rotation.x=-0.49 if s.time<=0 else (0.64 if s.time>0.86 else -0.22)
	var t:=1.0-float(s.time)/0.94
	yam.position=START+Vector3.FORWARD*float(s.distance)
	yam.rotation.x=-s.distance*3.91
	if s.to>1.0 and s.time>0 and t>0.48:
		yam.position.y+=0.325*sin((t-0.48)*PI/0.52)
	bucket.rotation.z=0.72*sin(_spray*PI/0.76)
	for i in drops.size():
		var f:=fposmod(_clock*1.81+i*0.137,1.0)
		var v:Node3D=drops[i]
		v.visible=_spray>0
		if v.visible:
			v.position=(CAN+Vector3(-0.35,0.48,0)).lerp(Vector3(37.5+0.16*sin(i),0.035,37.5-i%3),f)
			v.position.y+=0.35*sin(f*PI)

func tick(dt:float) -> void:
	if not is_same(s,soil.data.beds.slope.get("canal")):
		_attach()
		_sync()
	if s.left>0:
		s.left=maxf(0.0,s.left-dt)
		ripples.visible=wet()
	if not pit.close(CAN,25.0) and s.time<=0 and _spray<=0: return
	var bits:=0
	for j in 3:
		if Water.crop(soil,PLANTS[j]): bits|=1<<j
	if bits!=_bits: _sync()
	if _spray<=0 and s.time<=0: return
	_clock+=dt
	_spray=maxf(0,_spray-dt)
	if s.time>0:
		s.time=maxf(0.0,s.time-dt)
		var t:=1.0-float(s.time)/0.94
		if t<0:
			s.distance=float(s.get("from",0.0))*smoothstep(0.94,1.16,float(s.time))
		else:
			s.distance=s.to*t*(2.0-t)
		if s.time<=0:
			if pit.close(CAN,13.0):
				if _bits!=7: pit.say("沟断了，薯留在地里。")
				elif hit(): pit.say("进筐了！老吴说这叫泥上漂。","accept")
				else: pit.say("还差一大截。试试旁边的水瓢。","drop")
			pit.diary.save()
	_motion()
