extends RefCounted
## Off-axis projection onto the actual silver plane. No copy of the 404 scene.
## Layer 19 holds the tenant (only the mirror can see them), 20 the reflecting surface.
const M:=preload("res://scripts/apartment/palette_model.gd")
const Actors:=preload("res://room404/world/cast.gd")
const Props:=preload("res://scripts/apartment/item_models.gd")
const Metal:=preload("res://scripts/apartment/mirror_plate.gdshader")
const FontFile404:=preload("res://room404/assets/sans.ttf")
const PERSON:=1<<18
const PLATE:=1<<19
const HEIGHT:=1.334
const WIDTH:=.896
var glass:MeshInstance3D
var cam:Camera3D
var plate:ShaderMaterial
var feed:SubViewport
var fill:OmniLight3D
var person:Node3D
var head:Node3D
var wrist:Node3D
var _mat:ShaderMaterial
var _fade:GradientTexture2D
var _items:Dictionary={}
var _key:=""
var _cooldown:=0.
var _live:=false
var _low:=false
var _distance:=0.
var _last:Vector3=Vector3.INF
var _age:=0.

func build(parent:Node3D,mat:ShaderMaterial,fade:GradientTexture2D)->void:
	_mat=mat
	_fade=fade
	feed=SubViewport.new()
	feed.name="SilveredRoom"
	feed.size=Vector2i(344,512)
	feed.disable_3d=false
	feed.gui_disable_input=true
	feed.transparent_bg=false
	feed.render_target_update_mode=SubViewport.UPDATE_DISABLED
	parent.add_child(feed)
	feed.world_3d=parent.get_world_3d()
	cam=Camera3D.new()
	feed.add_child(cam)
	cam.cull_mask=1|PERSON
	cam.current=true
	cam.rotation.y=PI*.5
	plate=ShaderMaterial.new()
	plate.shader=Metal
	plate.set_shader_parameter("silver",preload("res://room404/assets/materials/metal.png"))
	plate.set_shader_parameter("room_image",feed.get_texture())
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(WIDTH,HEIGHT)
	glass=MeshInstance3D.new()
	glass.layers=PLATE
	glass.name="Silver"
	glass.position=Vector3(0,1.311,.114)
	glass.mesh=mesh
	glass.material_override=plate
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visible=false
	parent.add_child(glass)
	_actor(parent.get_parent())

func _model(parent:Node3D,id:String,at:Vector3=Vector3.ZERO)->M:
	var m:=M.new(parent,id,_mat,FontFile404,at)
	m.root.set_meta("fade",_fade)
	return m

func _mask(branch:Node)->void:
	if branch is VisualInstance3D:branch.layers=PERSON
	if branch is GeometryInstance3D:branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child:Node in branch.get_children():_mask(child)

func _actor(parent:Node3D)->void:
	var m:=_model(parent,"GlassTenant")
	person=m.root
	m.b(0,.914,0,.433,.546,.263,"315776",M.PLAID)
	m.b(0,.778,0,.421,.111,.271,"1d3341")
	m.b(0,1.209,0,.449,.18,.277,"3c6492",M.PLAID)
	m.b(0,1.085,.14,.091,.428,.018,"d4cdbb")
	m.b(0,1.39,0,.175,.25,.159,"deb18e")
	for side:float in [-1.,1.]:
		m.b(side*.122,.365,0,.19,.68,.189,"2d3245")
		m.b(side*.12,.107,.037,.203,.157,.289,"322721")
		m.b(side*.102,1.219,.157,.144,.196,.037,"a2babb",0,side*19.)
		m.post(Vector3(.249*side,1.22,0),Vector3(.343*side,.96,.12),.163,"396383")
	m.post(Vector3(.343,.96,.12),Vector3(.288,.83,.285),.121,"305c72")
	m.b(.29,.82,.294,.118,.145,.145,"e3ae8c")
	m.post(Vector3(-.343,.96,.12),Vector3(-.216,1.103,.344),.128,"3f6381")
	m.b(-.206,1.097,.354,.125,.124,.136,"d49e77")
	m.flush(false)
	var face:=_model(person,"TenantHead",Vector3(0,1.589,.012))
	head=face.root
	head.scale=Vector3.ONE*.827
	Actors.face(face,"ebb886","322424","worker")
	for d:float in [-1.,1.]:
		for y:float in [.057,-.047]:face.b(.111*d,y,.245,.178,.019,.019,"322525")
		for dx:float in [-.083,.083]:face.b(.111*d+dx,.004,.245,.017,.116,.019,"322525")
		face.b(.137*d,.034,.258,.035,.009,.018,"bfcfd1",M.STEEL)
	face.b(0,.032,.243,.063,.018,.025,"392925")
	face.flush(false)
	wrist=Node3D.new()
	wrist.name="ReflectedHand"
	person.add_child(wrist)
	wrist.position=Vector3(-.196,1.094,.431)
	_mask(person)
	fill=OmniLight3D.new()
	fill.light_cull_mask=PERSON
	fill.light_color=Color("ffe8bb")
	fill.omni_range=3.
	fill.omni_attenuation=.86
	fill.position=Vector3(.52,2.22,1.21)
	person.add_child(fill)
	person.hide()

func _grip(item:String,qty:int)->void:
	var units:=clampi(qty,1,3) if item=="incense" else 1
	var key:=item+str(units)
	if _key==key:return
	if _key in _items:_items[_key].hide()
	_key=key
	if item.is_empty():return
	if not _items.has(key):
		var prop:=_model(wrist,"Item"+item)
		if item=="tool":
			prop.b(0,.091,.099,.173,.166,.34,"275880",M.ENAMEL)
			prop.b(0,.112,.249,.147,.143,.133,"82cbdd",M.LED)
			prop.b(0,.112,.299,.105,.105,.082,"284249",M.STEEL)
			prop.b(0,.112,.346,.067,.067,.03,"bcf6f1",M.NEON)
			prop.b(0,-.025,.009,.09,.21,.11,"1e3048")
			prop.flush(false)
		else:
			Props.build(prop,item,units)
			if item=="thermos":prop.root.position.y=-.208
			if item=="mop":prop.root.position.y=-.817
		_mask(prop.root)
		_items[key]=prop.root
	_items[key].show()

func _hide()->void:
	if not _live:return
	_live=false
	glass.hide()
	person.hide()
	feed.render_target_update_mode=SubViewport.UPDATE_DISABLED

func frame(view:Camera3D,s:Dictionary,dt:float)->void:
	if not glass or not view:return
	view.cull_mask&=~PERSON
	if dt<=0. and _live and s.get("panel")=="play":return
	_age+=dt
	if s.get("panel","")!="play" or s.get("hiding",false) or not glass.get_parent().is_visible_in_tree() or "mirror" in s.get("ghosts",{}):
		_hide()
		return
	var eye:=view.global_position
	var target:=glass.global_position
	var depth:float=target.x-eye.x
	var offset:=target-eye
	if depth<.22 or offset.length_squared()>44. or (-view.global_basis.z).dot(offset.normalized())<.08:
		_hide()
		return
	_cooldown-=dt
	if _live and _cooldown>0.:return
	if _live and s.get("overlay","")!="":return
	if _low!=s.get("low",false):
		_low=not _low
		feed.size=Vector2i(162,240) if _low else Vector2i(344,512)
	_distance=offset.length()
	var changed:=eye.distance_squared_to(_last)>.000002
	_last=eye
	_cooldown=(1./15. if _low else .0) if changed and _distance<3.5 else (1./10. if _low else 1./20.)
	if _distance>3.5:_cooldown=maxf(_cooldown,1./9.)
	_live=true
	glass.show()
	var near_z:=depth+.012
	# View direction is fixed perpendicular to the mirror. Off-axis shift places
	# the edges at the same world points as the real glass for any head position.
	cam.position=Vector3(target.x+depth,eye.y,eye.z)
	var k:=near_z/depth
	cam.set_frustum(HEIGHT*k,Vector2(-offset.z,offset.y)*k,near_z,depth+11.)
	plate.set_shader_parameter("glow",1. if s.circuits.light else .14)
	fill.light_energy=1.65 if s.circuits.light else .075
	person.visible=true
	person.position=Vector3(eye.x,eye.y-1.594,eye.z)
	person.rotation.y=atan2(-view.global_basis.z.x,-view.global_basis.z.z)
	head.rotation.x=-asin(clampf(-view.global_basis.z.y,-1.,1.))*.72+.018*sin(2.7*_age)
	var item:String=s.get("hand","")
	_grip(item,s.items.get(item,1))
	wrist.rotation.z=.016*sin(_age*3.)+.41*s.get("hold",0.)
	feed.render_target_update_mode=SubViewport.UPDATE_ONCE
