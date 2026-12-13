extends RefCounted
## 小道具用同一顶点色材料。多块静物打成一份网格，运动件单独建轴。
const Part = preload("../../actors/voxel_part.gd")
const FontFace = preload("../../ui/village.ttf")

static func root(parent: Node3D,pos: Vector3,label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	parent.add_child(node)
	node.position = pos
	return node

static func blocks(parent: Node3D,pos: Vector3,label: String,parts: Array) -> Node3D:
	var frame := root(parent,pos,label)
	var m := Part.new(frame,"Paint")
	for b in parts:
		m.box(b[0],b[1],b[2],b[3],b[4],b[5],b[6])
	Part.finish(frame)
	return frame

static func material(color: String,glow:=0.0,alpha:=1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color,alpha)
	mat.roughness = 0.83
	mat.metallic_specular = 0.16
	if glow>0:
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = glow
	if alpha<0.999: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

static func primitive(parent: Node3D,p: Vector3,mesh: Mesh,color: String,glow:=0.0,alpha:=1.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material(color,glow,alpha)
	parent.add_child(piece)
	piece.position = p
	if glow>0.0 or alpha<1.0: piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

static func cube(parent: Node3D,p: Vector3,size: Vector3,color: String,glow:=0.0,alpha:=1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return primitive(parent,p,mesh,color,glow,alpha)

static func dish(parent: Node3D,p: Vector3,top: float,bottom: float,h: float,color: String,glow:=0.0,alpha:=1.0) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = h
	cylinder.radial_segments = 12
	cylinder.rings = 1
	return primitive(parent,p,cylinder,color,glow,alpha)

static func hoop(parent: Node3D,p: Vector3,r: float,width: float,color: String,glow:=0.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.002,r-width*0.5)
	mesh.outer_radius = r+width*0.5
	mesh.rings = 20
	mesh.ring_segments = 5
	return primitive(parent,p,mesh,color,glow)

static func span(parent: Node3D,a: Vector3,b: Vector3,width: float,color: String) -> MeshInstance3D:
	var plank := cube(parent,(a+b)*0.5,Vector3(width,width,maxf(0.001,a.distance_to(b))),color)
	beam(plank,a,b)
	return plank

static func beam(plank: MeshInstance3D,a: Vector3,b: Vector3) -> void:
	plank.position = (a+b)*0.5
	if a.distance_squared_to(b)<0.00001:
		plank.hide()
		return
	plank.show()
	plank.basis = Basis.looking_at(b-a,Vector3.RIGHT if absf((b-a).normalized().y)>0.99 else Vector3.UP)
	plank.scale.z = a.distance_to(b)/plank.mesh.size.z

static func signpost(parent: Node3D,p: Vector3,copy: String,width:=1.7,yaw:=0.0) -> Node3D:
	var node := root(parent,p,"Sign")
	node.rotation.y = yaw
	var board := blocks(node,Vector3.ZERO,"Board",[
		[0,65,0,10,130,12,"73452c"],[0,125,0,width*100,47,9,"733b24"],
		[0,125,5,width*100-5,40,3,"eabe79"],[-width*50+8,124,7,3,24,2,"b73e27"]
	])
	var text := label(board,Vector3(0.035,1.25,0.075),copy,"462820",width-0.26)
	text.outline_size = 0
	text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	return node

static func label(parent: Node3D,p: Vector3,copy: String,ink:="fff3c6",width:=1.5) -> Label3D:
	var note := Label3D.new()
	note.font = FontFace
	note.text = copy
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.font_size = 60
	note.modulate = Color(ink)
	note.pixel_size = minf(0.005,width/maxf(1,FontFace.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,60).x))
	note.outline_size = 10
	note.outline_modulate = Color("27332a")
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.visibility_range_begin = 1.73
	note.visibility_range_end = 21
	parent.add_child(note)
	note.position = p
	return note

static func shadow(parent: Node3D,w:=0.43,h:=0.36) -> Node3D:
	var patch := dish(parent,Vector3(0,0.018,0),1,1,0.004,"372215",0.0,0.28)
	patch.scale = Vector3(w,1.0,h)
	return patch

static func body(parent: Node3D,p: Vector3,size: Vector3,layer:=1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	b.add_child(collider)
	parent.add_child(b)
	b.position = p
	return b
