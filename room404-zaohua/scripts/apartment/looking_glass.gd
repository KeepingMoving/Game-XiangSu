extends RefCounted
## Off-axis projection onto the actual silver plane. No copy of the 404 scene.
## Layer 19 holds the tenant (only the mirror can see them), 20 the reflecting surface.
const M:=preload("res://scripts/apartment/palette_model.gd")
const Tenant:=preload("res://scripts/apartment/tenant_model.gd")
const Props:=preload("res://scripts/apartment/item_models.gd")
const Metal:=preload("res://scripts/apartment/mirror_plate.gdshader")
const FontFile404:=preload("res://room404/assets/sans.ttf")
const PERSON:=1<<18
const PLATE:=1<<19
const HEIGHT:=1.334
const WIDTH:=.896
const NEAR_SIZE:=Vector2i(688,1024)
const FAR_SIZE:=Vector2i(344,512)
const LOW_SIZE:=Vector2i(162,240)
const CLIP_MARGIN:=.012

# Capture each prop's real box extents once, before MultiMesh upload. This
# also works on the headless renderer, where get_aabb() is unavailable.
class HeldModel:
	extends M
	var bounds:=AABB()

	func flush(shadow:bool=true)->void:
		for placement:Transform3D in transforms:
			var piece:=placement*AABB(Vector3.ONE*-.5,Vector3.ONE)
			bounds=bounds.merge(piece) if bounds.has_volume() else piece
		super.flush(shadow)

var glass:MeshInstance3D
var cam:Camera3D
var plate:ShaderMaterial
var feed:SubViewport
var fill:OmniLight3D
var person:Node3D
var head:Tenant.Head
var wrist:Tenant.Wrist
var _mat:ShaderMaterial
var _fade:GradientTexture2D
var _items:Dictionary[String,HeldModel]={}
var _held_bounds:=AABB()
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
	feed.size=FAR_SIZE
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

func _mask(branch:Node)->void:
	if branch is VisualInstance3D:branch.layers=PERSON
	if branch is GeometryInstance3D:branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child:Node in branch.get_children():_mask(child)

func _actor(parent:Node3D)->void:
	var actor:=Tenant.build(parent,_mat,_fade)
	person=actor.person
	head=actor.head
	wrist=actor.wrist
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
	if _key in _items:_items[_key].root.hide()
	_key=key
	if item.is_empty():
		_held_bounds=AABB()
		return
	if not _items.has(key):
		var prop:=HeldModel.new(wrist,"Item"+item,_mat,FontFile404)
		prop.root.set_meta("fade",_fade)
		if item=="tool":
			prop.b(0,.091,.099,.173,.166,.34,"275880",M.ENAMEL)
			prop.b(0,.112,.249,.147,.143,.133,"82cbdd",M.LED)
			prop.b(0,.112,.299,.105,.105,.082,"284249",M.STEEL)
			prop.b(0,.112,.346,.067,.067,.03,"bcf6f1",M.NEON)
			prop.b(0,-.025,.009,.09,.21,.11,"1e3048")
			prop.flush(false)
		else:
			Props.build(prop,item,units)
			match item:
				"thermos": prop.root.position=Vector3(-.18,-.254,0.)
				"mop": prop.root.position.y=-.817
				"noodles","hot","dumpling": prop.root.position.y=.046
				"incense","white","driver": prop.root.position.y=-.054
		_mask(prop.root)
		_items[key]=prop
	var current:=_items[key]
	_held_bounds=current.root.transform*current.bounds
	current.root.show()

func _hide()->void:
	if not _live:return
	_live=false
	glass.hide()
	person.hide()
	feed.render_target_update_mode=SubViewport.UPDATE_DISABLED

func frame(view:Camera3D,s:Dictionary,dt:float)->void:
	if not glass or not view:return
	view.cull_mask&=~PERSON
	if s.get("panel","")!="play" or s.get("hiding",false) or not glass.get_parent().is_visible_in_tree() or "mirror" in s.get("ghosts",{}):
		_hide()
		return
	if dt<=0. and _live:return
	_age+=dt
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
	_distance=offset.length()
	_low=s.get("low",false)
	# Reserve detailed silvering for close views. Keep a margin between the
	# two thresholds so a bobbing camera does not reallocate every step.
	var near_limit:=2.05 if feed.size==NEAR_SIZE else 1.85
	var size:=LOW_SIZE if _low else (NEAR_SIZE if _distance<near_limit else FAR_SIZE)
	if feed.size!=size:feed.size=size
	var changed:=eye.distance_squared_to(_last)>.000002
	_last=eye
	_cooldown=(1./15. if _low else .0) if changed and _distance<3.5 else (1./10. if _low else 1./20.)
	if _distance>3.5:_cooldown=maxf(_cooldown,1./9.)
	_live=true
	glass.show()
	var near_z:=depth+CLIP_MARGIN
	# View direction is fixed perpendicular to the mirror. Off-axis shift places
	# the edges at the same world points as the real glass for any head position.
	cam.position=Vector3(target.x+depth,eye.y,eye.z)
	var k:=near_z/depth
	cam.set_frustum(HEIGHT*k,Vector2(-offset.z,offset.y)*k,near_z,depth+11.)
	plate.set_shader_parameter("glow",1. if s.circuits.light else .14)
	fill.light_energy=1.65 if s.circuits.light else .075
	person.visible=true
	person.position=Vector3(eye.x,eye.y-1.594,eye.z)
	# With the glass within reach, square the shoulders to it instead of
	# forcing a carried dish through the hip. Keep the actual gaze unchanged.
	var gaze:=atan2(-view.global_basis.z.x,-view.global_basis.z.z)
	var shoulder_turn:=clampf(angle_difference(cam.rotation.y,gaze),-1.35,1.35)
	shoulder_turn*=1.-smoothstep(.46,.98,depth)
	person.rotation.y=gaze-shoulder_turn
	head.idle(_age,s.get("tenant_lips",0.))
	head.rotation.y=shoulder_turn
	head.rotation.x=-asin(clampf(-view.global_basis.z.y,-1.,1.))*.72+.018*sin(2.7*_age)
	var item:String=s.get("hand","")
	_grip(item,s.items.get(item,1))
	var toward_glass:=person.global_basis.transposed()*(-glass.global_basis.z)
	var roll:float=.016*sin(_age*3.)+.41*s.get("hold",0.)
	wrist.carry(not item.is_empty(),depth-CLIP_MARGIN,roll,toward_glass,_held_bounds)
	feed.render_target_update_mode=SubViewport.UPDATE_ONCE
