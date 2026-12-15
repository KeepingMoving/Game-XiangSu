extends Control
## Both camera images use the same live figure. CCTV reveals the entire silhouette.
const Model := preload("res://room404/world/model.gd")
const Figure := preload("res://scripts/ui/visitor_cast.gd")
const Paint := preload("res://room404/world/surface.gdshader")
const Lens := preload("res://scripts/ui/peephole.gdshader")
const Typeface := preload("res://room404/assets/sans.ttf")

var _stage := SubViewport.new()
var _hall_root := Node3D.new()
var _feed := SubViewport.new()
var _pic := TextureRect.new()
var _lens := ShaderMaterial.new()
var _paint := ShaderMaterial.new()
var _fade := GradientTexture2D.new()
var _head: Node3D
var _spine:Node3D
var _phone:Node3D
var _claws:Array[Node3D]=[]
var _cam := Camera3D.new()
var _body: Node3D
var _start_y: float
var _frost := false
var _age := 0.
var _camera_interval := 0.
var _mobile := false

var _mouth:Node3D
var _eyes:Node3D
var _taped:=false
var enlarged:=false
var _zoom:Button
var _left:=0.
var _gesture:=-1
var _act:=0.
var _twist:=false
var _bend:=false
var _feed_only:=false
var _view:TextureRect
var _visitor_id:int
var _cut_camera_y:=0.
var _cut_tilt:=0.

# A single immutable noise texture is shared by all eight portraits.
static var _grain:ImageTexture

static func _hall_grain()->ImageTexture:
	if _grain:return _grain
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var bytes := PackedByteArray()
	bytes.resize(65536)
	for i in bytes.size(): bytes[i] = rng.randi()%256
	_grain=ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_L8,bytes))
	return _grain

func setup(id:int,fake:bool,mobile:bool,variant:int=0,feed_only:bool=false) -> void:
	_mobile = mobile
	_visitor_id=id
	_frost = id==6 and fake
	_twist = id==2 and fake and variant==1
	_bend = id==3 and fake and variant!=2
	_feed_only=feed_only
	var side := 688 if mobile else 1024
	_stage.size = Vector2i(side,side)
	_stage.world_3d = World3D.new()
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	_stage.add_child(_hall_root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161E23")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("829DA0")
	env.ambient_light_energy = .49
	_stage.world_3d.environment = env
	_stage.add_child(_cam)
	_cam.fov = 101.
	_cam.near = .025
	_cam.far = 9.
	var y := 1.387 if id!=6 else 1.657
	if id==1 or id==7 or id==8:y=1.368
	if id==2:y=1.434
	if id in [9,10] and variant==4:y=1.478
	if _bend: y = 1.926
	if id==1 and fake and variant!=2: y+=.14
	_cam.position = Vector3(0,y,.909 if not _bend else 1.17)
	if id in [1,2,7,8,9,10]:_cam.position.z=1.027
	_cam.current = true
	_light(Vector3(-.804,2.784,.919),Color("FFDFB5"),1.81,3.7)
	_light(Vector3(.869,2.615,-.913),Color("94EAD5"),2.45,3.9)
	_light(Vector3(.39,1.103,.819),Color("A5D0FB"),.29,2.08)
	_paint.shader = Paint
	preload("res://scripts/apartment/finishes.gd").apply(_paint)
	var gr := Gradient.new()
	gr.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,0.)])
	_fade.gradient=gr
	_fade.fill=GradientTexture2D.FILL_RADIAL
	_fade.fill_from=Vector2(.5,.5)
	_fade.fill_to=Vector2(1.,.5)
	_fade.width=64
	_fade.height=64
	_paint.set_shader_parameter("grain",_hall_grain())
	_hall()
	var visitor := _model("Visitor")
	if id==0 and feed_only:
		visitor.joint("Head",Vector3.ZERO)
	else:Figure.make(visitor,id,fake,variant)
	_body = visitor.root
	_start_y = _body.position.y
	_spine=_body.get_node_or_null("Upper")
	_head = _spine.get_node("Head") if _spine else _body.get_node("Head")
	_phone=_body.get_node_or_null("Phone")
	for i:int in 4:
		var extra:=_body.get_node_or_null("Extra"+str(i))
		if extra:_claws.append(extra)
	_mouth=_head.get_node_or_null("Jaw")
	_eyes=_head.get_node_or_null("Eyes")
	var view := TextureRect.new()
	_view=view
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.texture = _stage.get_texture()
	_lens.shader = Lens
	view.material = _lens
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feed.size = Vector2i(340,376) if mobile else Vector2i(510,564)
	_feed.world_3d = _stage.world_3d
	_feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_feed)
	var security := Camera3D.new()
	_feed.add_child(security)
	security.position = Vector3(1.24,2.04,-1.059) if variant==4 and id==2 and fake else Vector3(1.388,2.378,2.05)
	security.look_at(Vector3(0,1.127,.06))
	security.fov = 59. if not _bend else 63.
	security.far = 12.
	security.current = true
	_pic.texture = _feed.get_texture()
	_pic.position = Vector2(0,size.y-388.)
	_pic.size = Vector2(340,376)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.visible = false
	_pic.modulate = Color("ABF9D8")
	add_child(_pic)
	_pic.draw.connect(_scanlines)
	if feed_only:
		_stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_view.hide()
		set_taped(true)

func attach_zoom(printer:RefCounted)->void:
	if _feed_only:return
	_zoom=printer.hit(_pic,Rect2(Vector2.ZERO,_pic.size),"zoom","放大监控")
	_zoom.focus_mode=Control.FOCUS_NONE

func zoom()->void:
	if _feed_only or not _pic.visible:return
	enlarged=not enlarged
	_picture_size()

func set_taped(enabled:bool)->void:
	_taped=enabled
	_stage.render_target_update_mode=SubViewport.UPDATE_DISABLED if enabled or _feed_only else SubViewport.UPDATE_ALWAYS
	_lens.set_shader_parameter("taped",enabled)
	_picture_size()

func _picture_size()->void:
	var center:=_taped or enlarged
	if enlarged: _view.modulate=Color("797469")
	else: _view.modulate=Color.WHITE
	var side:=minf(606.,size.y*.554) if center else minf(364.,size.y*.31)
	_pic.size=size if _feed_only else Vector2(side,side*1.106)
	_pic.position=Vector2.ZERO if _feed_only else ((size-_pic.size)*.5+Vector2(0,3) if center else Vector2(size.x*.065,size.y*.354))
	if not _feed_only and not center and _visitor_id in [2,4]:_pic.position.x=size.x*.942-side
	if _zoom:
		_zoom.visible=not _taped
		_zoom.size=_pic.size
		_zoom.accessibility_name="缩小监控" if enlarged else "放大监控"
	_pic.queue_redraw()

func respond(line:int,duration:float)->void:
	_gesture=line
	_left=duration
	_act=0.

func _scanlines() -> void:
	var h:=_pic.size.y
	var w:=_pic.size.x
	if minf(w,h)<20.:return
	for i in range(0,int(h),5):
		_pic.draw_rect(Rect2(0,i,w,2),Color("0d342f4a"))
	_pic.draw_rect(Rect2(0,0,w,h).grow(6),Color("0b110f"),false,12.)
	_pic.draw_rect(Rect2(0,0,w,h).grow(10),Color("a8885d"),false,3.)
	_pic.draw_rect(Rect2(0,0,w,h*.117),Color("0C2B21CC"))
	_pic.draw_circle(Vector2(23,h*.06),8,Color("FF5149"))
	_pic.draw_string(Typeface,Vector2(45,h*.086),"03    四楼监控",HORIZONTAL_ALIGNMENT_LEFT,w-50,int(h*.07),Color("DDF7D4"))

	if not _feed_only and not _taped:
		var q:=Vector2(w-h*.063,h*.057)
		var r:=h*.021
		_pic.draw_arc(q,r,0.,TAU,25,Color("d9ecce"),h*.005,true)
		_pic.draw_line(q+Vector2.ONE*r*.73,q+Vector2.ONE*r*1.64,Color("d9ecce"),h*.009,true)
		_pic.draw_line(q-Vector2(r*.62,0.),q+Vector2(r*.62,0.),Color("d9ecce"),h*.004,true)
		if not enlarged:_pic.draw_line(q-Vector2(0.,r*.62),q+Vector2(0.,r*.62),Color("d9ecce"),h*.004,true)

func _model(title:String) -> Model:
	var m := Model.new(_hall_root,title,_paint,Typeface)
	m.root.set_meta("fade",_fade)
	return m

func _light(at: Vector3, tint: Color, energy: float, radius: float) -> void:
	var node := OmniLight3D.new()
	node.position = at
	node.light_color = tint
	node.light_energy = energy
	node.omni_range = radius
	node.omni_attenuation = .85
	_stage.add_child(node)

func _hall() -> void:
	var m := _model("Hall")
	m.b(0,-.055,-.8,3.5,.11,6.5,"9E9589",Model.FLOOR_TILE)
	m.b(0,3.28,-.8,3.5,.14,6.5,"B7BA9E",Model.PAINT)
	for h: int in 2:
		var tone := "6E8C7A" if h==0 else "E6DEC8"
		var dy := 1.2 if h==0 else 2.
		var y := .6 if h==0 else 2.2
		m.b(0,y,-3.6,3.5,dy,.1,tone,Model.PAINT)
		for sign_x: float in [-1.,1.]:
			m.b(sign_x*1.66,y,-.8,.13,dy,6.5,tone,Model.PAINT)
	for sign_x: float in [-1.,1.]:
		var x := sign_x*1.566
		m.b(x,.091,-1.,.087,.18,6.2,"4A433E")
		m.b(x,1.2,-1.,.052,.049,6.2,"455853")
		m.b(x,2.991,-1.,.07,.07,6.2,"4A433E",Model.STEEL)
		m.b(x,2.311,-1.311,.114,1.41,.075,"4A433E",Model.STEEL)
		m.b(x,1.533,-1.311,.167,.405,.3,"5E665C",Model.STEEL)
	for i in 7: m.b(.31,.113*i,-2.017-.206*i,1.46,.24,.233,"857F73",Model.FLOOR_TILE)
	m.b(0,2.838,-1.9,3.4,.35,.31,"918C72",Model.PAINT)
	m.b(-.1,3.151,-.618,.162,.091,1.346,"427964",Model.STEEL)
	m.b(-.1,3.094,-.618,.1,.061,1.279,"C3FBE3",Model.BULB)
	m.b(.29,1.901,-3.531,1.319,2.15,.117,"203B32",Model.STEEL)
	for j in 9:
		m.b(-.31+j*.149,1.951,-3.435,.042,2.02,.06,"617674",Model.STEEL)
	m.b(.29,2.18,-3.371,.584,.294,.021,"E6DEC8")
	m.label("403",.29,2.18,-3.347,.169,"6A3527",true)
	for j in 3:
		m.b(-.976+.074*sin(j),.218+j*.434,-2.081,.74,.432,.619,"AD7647",Model.WOOD)
		m.b(-.976+.074*sin(j),.218+j*.434,-1.77,.076,.432,.018,"CFAC6B")
	m.flush(false)

func update_frame(dt:float, monitor:bool, frost:float, jaw:float=-1.) -> void:
	_age+=dt
	_camera_interval-=dt
	_left=maxf(0.,_left-dt)
	_act+=dt
	var talking:=smoothstep(0.,.28,_left)
	var lean:=sin(minf(_act*3.,PI)) if _gesture==1 else 0.
	var back:=smoothstep(0.,.63,_act) if _gesture==2 else 0.
	var look_at_cam:=back*float({2:.105,4:.112,7:-.17,8:.58}.get(_visitor_id,.366))
	if _phone:
		_phone.rotation.z=.043+.084*sin(_age*2.17)+lean*.126
		_phone.rotation.y=.032*sin(_age*3.)+.13*lean
		_phone.position.z=.295+.048*lean+.018*sin(_age*3.4)
	for j:int in _claws.size():
		var claw:=_claws[j]
		claw.rotation.x=sin(_age*3.28+j*.87)*.184
		claw.rotation.z=.101*sin(_age*3.31+j*2.82)+back*.19*(1.-2.*(j%2))
	_body.position.z=lean*.053-back*.31
	_body.position.y=_start_y+.007*sin(_age*3.)+.022*sin(back*TAU)
	_body.rotation.y=look_at_cam+.032*sin(_age*1.6)
	_head.rotation.z=.029*sin(_age*2.)+lean*.15+.04*talking
	_head.rotation.x=.055+.039*talking*sin(_act*8.)+.02*sin(_age)
	if _spine:
		_spine.rotation.x=lerpf(_spine.rotation.x,.9 if monitor else .249,minf(dt*5.,1.))
		_head.rotation.x-=_spine.rotation.x*.61
		_cam.position.z=1.238+_spine.rotation.x*.53
	_head.rotation.y=.071*sin(_age*1.4)+look_at_cam+smoothstep(1.,1.67,_age)*PI*float(_twist and monitor)
	if _mouth:
		_mouth.position.y=.054-(.019*jaw if jaw>=0. else talking*(.008+.005*sin(_age*28.)+.003*sin(_age*14.)))
		_eyes.scale.y=clampf(28.*absf(fposmod(_age+1.7,3.9)-1.97),.04,1.)
	_cam.position.x=.012*sin(_age*1.4)
	_lens.set_shader_parameter("openness",smoothstep(0.,.21,_age))
	if _frost:
		_lens.set_shader_parameter("frost_amount",clampf(_age/3.,0.,1.)*.86 if frost<0. else frost)
	if monitor and (_camera_interval<0 or not _pic.visible):
		_camera_interval=.084
		_feed.render_target_update_mode=SubViewport.UPDATE_ONCE
		_pic.modulate=Color("4b6a67") if _frost and fmod(_age,.33)<.09 else Color("bafada")
	if not monitor and enlarged:
		enlarged=false
		_picture_size()
	_pic.visible=monitor

## A door breach uses the live portrait lens with its brass surround removed.
func close_up(aspect:float)->void:
	var height:int=480 if _mobile else 720
	_stage.size=Vector2i(roundi(aspect*height),height)
	_view.material=null
	_cam.position.z=1.22 if not _bend else 1.49
	_cam.fov=70.

func rush(t:float)->void:
	_cam.fov=72.-smoothstep(.18,.83,t)*27.+1.6*sin(t*12.)
	_cam.position.z=(1.21 if not _bend else 1.49)-smoothstep(.31,.96,t)*.24
	_cam.rotation.z=.043*sin(t*16.)*(1.-smoothstep(.4,1.8,t))

## Actual camera dolly. The simulation stopped at the click, including jaw and eye motion.
func interrupt(progress:float)->void:
	var q:=clampf(progress,0.,1.)
	if _taped:
		_pic.modulate=Color("af8f85").lerp(Color.BLACK,q)
	else:
		_pic.hide()
		if _cut_camera_y==0.:
			_cut_camera_y=_cam.position.y
			_cut_tilt=_head.rotation.z
		_cam.fov=101.-55.*smoothstep(.0,.8,q)
		_cam.position.y=_cut_camera_y+.148*smoothstep(0.,.81,q)
		_cam.rotation.z=-.048*sin(q*PI)
		_head.rotation.z=_cut_tilt+.19*q
	_lens.set_shader_parameter("rupture",q)
