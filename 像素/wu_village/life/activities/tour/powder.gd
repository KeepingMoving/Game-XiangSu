extends "outing.gd"
## 桃雾踩进湿布才沾色，颜色沿脚下走过的路留下。雨只洗掉落点附近的印子。
const IDS:=["N09"]
const Walk=preload("walk.gd")
const START:=Vector3(-44.15,0,-33.98)
const TUB:=preload("grounds.gd").DYE
const BRIDGE:=Vector3(-42,0,-34)
const BACKSTAGE:=Vector3(37,0,-38)
const LAST:=Vector3(37.68,0.95,-37.25)
const MAX_ROUTE:=286
const Sole=preload("powder_steps.gd")
var run
var guest: Node3D
var cloth: Node3D
var portrait: Node3D
var stamp: MultiMeshInstance3D
var paint: StandardMaterial3D
var _sun:=false
var _dirty:=true
var _feel:=0.0
var _water:=0.0
var _drops: Array[Node3D]=[]
var _t:=0.0
var _far:=0.0
var _drawn_at:=Vector3.INF

func build() -> void:
	run=Walk.new(host,state,"N09",START)
	guest=actors.N09
	state.merge({"ink":false,"prints":[],"archive":[],"kept":false,"dipped":0,"mirror":false,"player":[],"rinsed":false,
		"heel":{},"boot":{},"fresh":0.0,"person_age":[],"trace_age":[]})
	if state.player.size()!=state.person_age.size(): state.player.clear()
	if state.prints.size()!=state.trace_age.size(): state.prints.clear()
	site.part("DyeTub",TUB)
	var slats: Array=[]
	for j in 11:
		slats.append([(j-5)*13,2.3,0,12.5,4,112,["9e683f","ab7347","b37d4c"][j%3]])
		for d in [-1,1]: slats.append([(j-5)*13,4,d*47,4.6,1.2,4.6,"584334"])
	M.blocks(self,BRIDGE,"Culvert",slats)
	cloth=M.blocks(self,BRIDGE,"DyeCloth",[
		[0,5,0,66,3,103,"c95e60"],[0,7,0,47,1,95,"e88f83"],[0,8,34,66,1,6,"f6deb3"],
		[0,8,-34,66,1,6,"f6deb3"],[0,8,0,13,1,13,"fcdd9e"]])
	for i in 15: _drops.append(M.dish(self,Vector3.ZERO,0.013,0.026,0.18,"aedfe8",0.63))
	M.blocks(self,LAST,"Wing",[
		[0,-45,0,7,103,9,"886140"],[0,0,0,74,59,7,"824a30"],[0,0,0,61,47,9,"325666"],
		[0,32,0,75,5,12,"dba45b"],[-23,27,0,5,23,4,"c2382e"],[24,27,0,5,23,4,"b83c29"]])
	portrait=M.blocks(self,LAST,"Batiks",[
		[0,-1,5,56,43,2,"e9ac92"],[0,-1,7,44,36,2,"e78d86"],[-11,0,9,11,12,3,"f2d9b8"],
		[9,0,9,12,12,3,"315575"],[9,8,9,17,6,3,"4b7f8c"],[-11,7,9,13,6,3,"664036"],
		[6,-1,11,3,3,2,"f4d492"],[-9,0,11,3,3,2,"644441"],[0,-10,8,19,4,4,"f6b85a"]])
	_build_stamps()
	guest.position=state.at
	_pose()

func _build_stamps() -> void:
	# 所有鞋印共用一次网格绘制，白天看染色，黄昏有余光。
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(0.143,0.014,0.193)
	paint=M.material("e67574")
	paint.emission=Color("ff9291")
	paint.emission_enabled=true
	mesh.material=paint
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=Sole.LIMIT*2
	multi.visible_instance_count=0
	stamp=MultiMeshInstance3D.new()
	stamp.multimesh=multi
	stamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stamp)

func _trace() -> void:
	var index:=0
	var multi:=stamp.multimesh
	# 行进履历留在档案里供吴婶补染，镜头最多只能看见二十四步。
	for group in 2:
		var row: Array=state.player if group==0 else state.prints
		var ages: Array=state.person_age if group==0 else state.trace_age
		for i in range(row.size()-1,-1,-1):
			if index>=Sole.LIMIT*2: break
			var solid:=lerpf(0.23,1.0,smoothstep(0,0.52,Sole.LIFE-float(ages[i])))
			var pf: Vector3=row[i]
			if group==1 and pf.distance_squared_to(host.feet)>169.0: continue
			var prev: Vector3=row[i-1] if i else (pf-Vector3.RIGHT)
			var d:=pf-prev
			var yaw:=atan2(d.x,d.z)
			var r:=Basis(Vector3.UP,yaw).scaled_local(Vector3(solid,1.0,solid))
			var at: Vector3=pf+Vector3.UP*(0.09 if pf.distance_to(BRIDGE)<0.79 else 0.036)
			at+=r.x*(0.087 if i%2 else -0.087)
			multi.set_instance_transform(index,Transform3D(r.scaled_local(Vector3(0.71,1,0.64)),at-r.z*0.118))
			multi.set_instance_transform(index+1,Transform3D(r,at+r.z*0.073))
			index+=2
	multi.visible_instance_count=index
	_dirty=false
	_drawn_at=host.feet

func lit() -> bool:
	return diary.phase()==2

func busy(_id: String) -> bool:
	return state.job in ["approach","out","return"]

func rolling(_id: String) -> bool:
	return busy("N09")

func action(_id: String) -> String:
	if _feel>0: return "work"
	if busy("N09") and run.walking: return "walk"
	return "idle"

func answer(_id: String,index: int) -> void:
	_feel=1.9
	if index==1: _give_powder()
	if index==2 and state.job=="behind": _come_home()

func _give_powder() -> void:
	state.mirror=true
	state.fresh=Sole.LIFE
	Sole.reset(state.boot,host.feet)

func spots() -> void:
	if not site.dining("N09"):
		var verb: String="再浸一遍" if state.job!="home" else "铺半幅湿布"
		offer("pink_cloth",verb,TUB+Vector3.UP*0.43,"跟着粉印走。阴影里看得清，傍晚更亮。",0.378)
		if state.ink: offer("wash_ink","冲一阵水",TUB+Vector3(-0.19,0.94,0),"雨能洗掉一截脚印，吴婶的染缸可以补上。",0.21)
		if state.job=="behind":
			offer("pink_return","送桃雾回去",state.at+Vector3(0.36,0.53,0.05),"它会自己跑回吴婶后院。",0.27)
		if state.job!="home" and state.job!="return":
			offer("pink_recall","请桃雾回来",BRIDGE+Vector3.UP*0.16,"它认得路。",0.39)
	if state.job=="behind" or state.kept:
		offer("back_pass","看看染布" if state.kept else "往布上按个印",LAST+Vector3.BACK*0.12,"顺脚印找到戏楼后台。桃雾说扎染不怕雨。",0.45)

func _come_home() -> void:
	state.job="return"
	state.ink=false
	run.go(START)
	say("桃雾轻轻一跺脚，认出回后院的路了。","step")

func use(id: String,_hold: bool) -> void:
	match id:
		"pink_cloth":
			state.dipped+=1
			if state.job=="home":
				state.job="approach"
				run.go(BRIDGE)
				state.prints.clear()
				state.trace_age.clear()
				state.archive.clear()
				state.ink=false
				state.rinsed=false
				_dirty=true
				say("桃雾踩上去了。岔路看脚印，傍晚更清楚。","water")
			else:
				state.prints=state.archive.duplicate()
				state.trace_age.resize(state.prints.size())
				state.trace_age.fill(Sole.LIFE)
				_dirty=true
				say("吴婶一抖布，褪色的那一截又显出来了。","water")
		"wash_ink":
			_water=2.12
			_wash(BRIDGE)
			say("冲掉了桥头的脚印。去缸边再浸一次。","water")
		"back_pass":
			state.kept=true
			site.contact("N09","和桃雾把合影印在布上")
			say("两个人的鞋印子，拼出一张不怕淋的合影。","paper")
		"pink_return","pink_recall": _come_home()
	_pose()
	save()

func _wash(where: Vector3) -> void:
	for i in range(state.prints.size()-1,-1,-1):
		if state.prints[i].distance_squared_to(where)<13.0:
			state.prints.remove_at(i)
			state.trace_age.remove_at(i)
			state.rinsed=true
			_dirty=true

func _foot() -> void:
	for p in Sole.steps(state.heel,state.at):
		if state.archive.size()>=MAX_ROUTE: break
		state.archive.append(p)
		state.prints.append(p)
		state.trace_age.append(Sole.LIFE)
		_dirty=true

func _pose() -> void:
	run.pose(guest,site.yaw("N09"))
	cloth.visible=state.job!="home"
	portrait.visible=state.kept
	if _dirty: _trace()
	var glow:=lit()
	if glow!=_sun or _t==0:
		_sun=glow
		paint.emission_energy_multiplier=0.77 if glow else 0.15
	for i in _drops.size():
		var v:=_drops[i]
		v.visible=_water>0
		if v.visible:
			var t:=fposmod(_t*1.76+0.86*i,1.0)
			v.position=BRIDGE+Vector3(0.68*sin(i*42.4),2.4-2.35*t,0.58*cos(i*1.75))

func _march(dt: float) -> void:
	var arrived: bool=run.advance(dt,3.14)
	if state.job=="out": _foot()
	if not arrived: return
	match state.job:
		"approach":
			state.ink=true
			state.job="out"
			Sole.reset(state.heel,state.at)
			run.go(BACKSTAGE)
		"out":
			state.job="behind"
			_far=0
			site.contact("N09","循粉脚印到戏楼")
			if close(BACKSTAGE,10): say("帘子旁有块蓝布，可以留张合影。","paper")
		"return":
			state.job="home"
			state.ink=false
	save()

func tick(dt: float) -> void:
	_t+=dt
	_feel=maxf(0,_feel-dt)
	_water=maxf(0,_water-dt)
	if state.ink and state.prints:
		var storm: Dictionary=host.sites.pond.data
		if storm.rain>0: _wash(storm.rain_at)
	if busy("N09"): _march(dt)
	elif state.job=="behind" and not close(BACKSTAGE,22):
		_far+=dt
		if _far>145: _come_home()
	_dirty=Sole.advance(state.prints,state.trace_age,dt) or _dirty
	_dirty=Sole.advance(state.player,state.person_age,dt) or _dirty
	if state.mirror:
		state.fresh=maxf(0.0,state.fresh-dt)
		if state.fresh<=0: state.mirror=false
		elif not host.player.is_on_floor() or host.controls.driving: Sole.reset(state.boot,host.feet)
		else:
			for at in Sole.steps(state.boot,host.feet):
				if state.player.size()>=Sole.LIMIT:
					state.player.pop_front()
					state.person_age.pop_front()
				state.player.append(at)
				state.person_age.append(Sole.LIFE)
				_dirty=true
	if state.prints and _drawn_at.distance_squared_to(host.feet)>0.10: _dirty=true
	if not _dirty and _water<=0 and not _drops[0].visible and not busy("N09") and not close(state.at,32) and _sun==lit(): return
	_pose()
