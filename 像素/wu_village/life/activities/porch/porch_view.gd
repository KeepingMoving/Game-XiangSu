extends Node3D
## 模型上的原点与动作点一致。游戏决定水位、影子和杯子是否出现。
const Art=preload("teahouse.glb")
const Model=preload("../../scenery/shapes.gd")
const Fade=preload("shy.gdshader")
var h
var source
var pan: Node3D
var second: Node3D
var first: Node3D
var blind: Node3D
var pull: Node3D
var _cord: Node3D
var ring: Node3D
var still: Node3D
var moon: Node3D
var shade: Node3D
var shade_mat: StandardMaterial3D
var dots: Array[Node3D]=[]
var mist: Array[Node3D]=[]
var streaks: Array[Node3D]=[]
var shy:=ShaderMaterial.new()
var _paint: Array[MeshInstance3D]=[]
var _saved: Array[Material]=[]
var _faded:=false
var _ripples: Array[Node3D]=[]
var _water: MeshInstance3D
var _t:=0.0
var _appears:=0.0

func setup(porch) -> void:
	source=porch
	h=porch.host
	var set3d: Node3D=Art.instantiate()
	add_child(set3d)
	var scenery:=set3d.get_node("Quiet")
	var veranda:=scenery.get_node("Veranda") as Node3D
	veranda.position=source.SHADOW
	pan=scenery.get_node("Enamel")
	second=scenery.get_node("BlueCup")
	first=scenery.get_node("RedCup")
	blind=scenery.get_node("Reeds")
	blind.position=source.SHADOW+Vector3(0,2.52,-0.42)
	pull=scenery.get_node("Pull")
	pull.position=source.SHADOW+Vector3(0.63,1.68,0.72)
	_cord=Model.cube(self,Vector3.ZERO,Vector3(0.032,1.0,0.032),"b63923")
	Model.cube(self,source.SHADOW+Vector3(0.63,2.47,0.72),Vector3(0.135,0.115,0.155),"ebaf56")
	scenery.get_node("Seat").position=source.BENCH
	scenery.get_node("Companion").position=source.GUEST
	scenery.get_node("TeaStand").position=source.SHADOW
	scenery.get_node("ShoreRack").position=source.RACK
	scenery.get_node("Runoff").position=source.RAIN+Vector3(0,1.96,-0.13)
	var p:Vector3=source.SHADOW
	Model.shadow(self,0.96,0.47).position=p+Vector3.UP*0.028
	shade=Model.dish(self,p+Vector3.UP*0.04,1.0,1.0,0.011,"283437",0.0,0.52)
	shade_mat=(shade as MeshInstance3D).material_override
	_water=Model.dish(pan,Vector3.UP*0.177,0.341,0.316,0.016,"477e87",0.1)
	still=Model.root(pan,Vector3.UP*0.192,"Reflection")
	moon=Model.root(still,Vector3.ZERO,"Moon")
	Model.dish(moon,Vector3(0.12,0,0.041),0.099,0.10,0.012,"fff7cf",0.88)
	Model.dish(moon,Vector3(0.091,0.008,0.063),0.088,0.083,0.011,"366984",0.1)
	for i in 9:
		var angle:=i*TAU/9
		var d:=Model.cube(still,Vector3(cos(angle),0,sin(angle))*(0.21+0.07*cos(2.41*i)),Vector3(0.032,0.019,0.035),"ffe5a2",0.64)
		dots.append(d)
	for i in 2:
		_ripples.append(Model.hoop(pan,Vector3.UP*(0.193+0.004*i),0.26,0.014,"99e6dc",0.24))
	for i in 7:
		streaks.append(Model.cube(self,Vector3.ZERO,Vector3(0.045,0.19,0.047),"b7e6f0",0.25,0.8))
		mist.append(Model.cube(self,Vector3.ZERO,Vector3(0.05,0.06,0.044),"def4f5",0.1,0.42))
	ring=Model.hoop(self,source.RAIN+Vector3.UP*0.033,0.44,0.034,"9fdfdc",0.39)
	Model.dish(self,source.RAIN+Vector3.UP*0.02,0.53,0.57,0.018,"457c80",0.0,0.59)
	Model.signpost(self,source.RACK+Vector3(-0.72,0,-0.14),"借 盆",0.98)
	Model.signpost(self,p+Vector3(2.04,0,0.14),"等 茶",0.89,-0.09)
	shy.shader=Fade
	for mesh in h.sites.movie.guest.find_children("*","MeshInstance3D",true,false):
		if mesh.name=="ContactShadow": continue
		_paint.append(mesh)
		_saved.append(mesh.material_override)

func clear_shade() -> void:
	if not _faded: return
	for i in _paint.size(): _paint[i].material_override=_saved[i]
	_faded=false

func _jelly(dt: float) -> void:
	var guest:Node3D=h.sites.movie.guest
	var seats=h.sites.home.seats
	_appears=move_toward(_appears,1.0 if source.reflected() else 0.0,dt*1.62)
	if not source.available() or not source.data.set_down or (_appears<=0 and not source.reflected()):
		clear_shade()
		_appears=0.0
		return
	if _appears>=0.995:
		clear_shade()
	else:
		if not _faded:
			for mesh in _paint: mesh.material_override=shy
			_faded=true
		shy.set_shader_parameter("seen",_appears)
	seats.remembered.G11=guest.global_transform
	guest.global_position=source.GUEST+Vector3(0,0.42+0.049*sin(2.1*_t),0)
	guest.global_rotation=Vector3(0,0.41+0.045*sin(_t*1.5),0)
	guest.pose(h.diary.state.elapsed,"sit")
	# 柳一人原模右手已有搪瓷杯。杯的颜色和出现位置在完全显形时交给原模型。
	first.position=guest.to_global(Vector3(0.35,0.41,0.303))
	first.visible=_appears<0.42

func _water_level(dt: float) -> void:
	var data:Dictionary=source.data
	var carrier=h.sites.people.visitor
	if source.held():
		var touch:Vector3=carrier.socket("serve").global_position
		pan.position=touch+Vector3.DOWN*0.119
		pan.rotation.y=carrier.rotation.y
		pan.visible=h.eye.mode!="first"
	elif data.set_down:
		pan.position=source.SHADOW+Vector3.UP*0.48
		pan.rotation.y=0.0
		pan.show()
	elif data.placed.is_finite():
		pan.position=data.placed
		pan.rotation.y=0.0
		pan.show()
	else:
		pan.position=source.RACK+Vector3.UP*0.58
		pan.rotation.y=0.0
		pan.show()
	_water.visible=data.full or source.pouring>0.0
	var level:=1.0 if data.full else float(source.pouring)
	_water.position.y=0.06+level*0.117
	var ripple:float=source.mirror.progress()
	_water.material_override.albedo_color=Color("729e9c").lerp(Color("2c607c"),ripple)
	still.visible=source.held()==false and data.full and ripple>0
	moon.visible=source.reflected()
	still.rotation.y=lerp_angle(still.rotation.y,data.angle,minf(1,dt*4.8))
	for i in dots.size():
		var a:float=0.13+i*0.083
		dots[i].scale=Vector3.ONE*maxf(0.001,(0.91+0.15*sin(_t*2.86+6.4*i))*smoothstep(a-0.1,a+0.1,ripple))
	for i in _ripples.size():
		_ripples[i].visible=_water.visible and ripple<0.995
		_ripples[i].scale=Vector3.ONE*(0.23+fmod(i*0.5+_t,1.0))*(1.0-ripple)
		_ripples[i].position.y=_water.position.y+0.015

func tick(dt: float) -> void:
	_t+=dt
	var d:Dictionary=source.data
	_water_level(dt)
	var near:bool=source.close(source.RAIN,21)
	ring.visible=near
	if near: ring.scale=Vector3.ONE*(0.4+fmod(_t*2.62,0.63))
	for i in streaks.size():
		streaks[i].visible=near
		if near:
			var f:=fmod(i*0.141+_t*1.26,1.0)
			var dest:Vector3=pan.position+Vector3.UP*0.16 if source.pouring>0 else source.RAIN
			streaks[i].position=(source.RAIN+Vector3.UP*1.73).lerp(dest,f*f)+Vector3.RIGHT*0.032*sin(_t*3+i)
	blind.scale.y=0.21+0.79*source.cover
	pull.position.y=source.SHADOW.y+1.68-source.cover*0.30
	var top:float=source.SHADOW.y+2.52
	var loop:float=pull.position.y+0.32
	_cord.position=pull.position+Vector3.UP*((top+loop)*0.5-pull.position.y)
	_cord.scale.y=top-loop
	shade.position.z=source.SHADOW.z+0.29-1.02*(1.0-source.cover)
	shade.scale=Vector3(1.64,1,0.45+0.56*source.cover)
	shade_mat.albedo_color=Color("202c3e",0.26+0.24*source.cover)
	first.position=source.GUEST+Vector3.UP*0.415
	first.rotation=Vector3.ZERO
	first.visible=d.visited>0 or d.set_down
	second.visible=d.visited>0 and d.visited<h.diary.state.day
	second.position=source.BENCH+Vector3(0.28,0.424,-0.068)
	second.rotation.y=PI
	_jelly(dt)
	for i in mist.size():
		mist[i].visible=(first.visible or _appears>0.0) and source.close(source.SHADOW,12)
		if not mist[i].visible: continue
		var f:=fposmod(_t*0.62+i*0.14,1)
		var cup: Node3D=second if second.visible and i%2 else first
		mist[i].position=cup.position+Vector3(0.06*sin(9*i+6*f),0.24+0.56*f,0.055*cos(i+4*f))
		mist[i].scale=Vector3.ONE*(1.02-f)
