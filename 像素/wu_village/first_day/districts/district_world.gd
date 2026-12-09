extends Node3D

const Layout := preload("res://wu_village/first_day/districts/district_layout.gd")
const Profile := preload("res://wu_village/profile/village_profile.gd")
const ART := {
	&"booth": preload("meshes/booth.res"), &"gate": preload("meshes/gate.res"),
	&"dye": preload("meshes/dye.res"), &"tea": preload("meshes/tea.res"),
	&"forge": preload("meshes/forge.res"), &"noodle": preload("meshes/noodle.res"),
	&"mill": preload("meshes/mill.res"), &"house": preload("meshes/house.res"),
	&"tree": preload("meshes/tree.res"),
}
const VERGES := [preload("meshes/roadside_0.res"),preload("meshes/roadside_1.res"),
		preload("meshes/roadside_2.res"),preload("meshes/roadside_3.res")]
@export var terrain_material: Material
@onready var ticket_at: Vector3 = $TicketCounter.global_position
var roads: Array[Rect2] = []
var roofs: Array[Rect2] = []
var _sign_wood := StandardMaterial3D.new()
var _sign_paint := StandardMaterial3D.new()
var _track_dust := StandardMaterial3D.new()


func gate_at(at: Vector3) -> StringName:
	var p := Vector2(at.x,at.z)
	if Layout.CORE.has_point(p):
		return &""
	if not Layout.EXTENSION.has_point(p):
		return &"outside"
	if Layout.WORKS.has_point(p):
		return &"works"
	return &"market" if p.y >= Layout.MARKET_START else &""


func minimap_bounds() -> Rect2:
	return Layout.CORE.merge(Layout.EXTENSION)


func _ready() -> void:
	_sign_wood.albedo_color = Color("#714e3a")
	_sign_paint.albedo_color = Color("#415d54")
	_track_dust.albedo_color = Color("#9c8973")
	roads.assign(Layout.ROADS)
	_floor_and_roads()
	_build_settlements()
	_signs()
	_orchards()


func _floor_and_roads() -> void:
	var area := Layout.EXTENSION
	var c := area.get_center()
	_solid("DistrictFloor", Vector3(c.x,-0.30,c.y),Vector3(area.size.x,0.60,area.size.y))
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = area.size
	floor_mesh.material = terrain_material
	_visual("VillageFields",floor_mesh,Transform3D(Basis.IDENTITY,Vector3(c.x,0.004,c.y))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in roads.size():
		var rect := roads[i]
		var center := rect.get_center()
		var surface := _board(Vector3(center.x,0.014+i*0.0005,center.y),Vector3(rect.size.x,0.01,rect.size.y),_track_dust)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in VERGES.size():
		_visual("Verge%d" % i,VERGES[i],Transform3D.IDENTITY).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_settlements() -> void:
	for entry: Array in Layout.SHOPS:
		var pose := Layout.at_shop(entry)
		var at := pose.origin
		_visual(entry[1],ART[entry[0]],pose)
		var height := 5.3 if entry[0] in [&"mill",&"tea"] else 3.38
		var size := (pose.basis*Vector3(9.1,height,7.46)).abs()
		_solid("ShopWalls",at+Vector3.UP*height/2.0,size)
		var footprint := Vector2(size.x,size.z)
		roofs.append(Rect2(entry[2]-footprint/2.0,footprint))
		var sign_at := pose*Vector3(0,2.95,3.78)
		if entry[0] == &"tea":
			sign_at = pose*Vector3(0,3.56,4.96)
		_sign(entry[1],sign_at,deg_to_rad(entry[3]),3.16,0.68)
	var cottages := Layout.cottage_centres()
	for i in cottages.size():
		var p := cottages[i]
		var at := Vector3(p.x,0,p.y)
		var yaw := PI if i%3 == 0 else 0.0
		_visual("Courtyard%d" % i,ART[&"house"],Transform3D(Basis(Vector3.UP,yaw),at))
		_solid("HouseWalls",at+Vector3.UP*1.7,Vector3(9.1,3.4,7.46))
		roofs.append(Rect2(p.x-4.55,p.y-3.73,9.1,7.46))
	_visual("MarketGate",ART[&"gate"],Transform3D(Basis.IDENTITY,Vector3(0,0,Layout.MARKET_START)))
	for side: float in [-1,1]:
		_solid("GatePost",Vector3(side*4.65,2.5,Layout.MARKET_START),Vector3(0.92,5,0.94))
	var booth_at := ticket_at+Vector3(1.7,0,0)
	_visual("TicketBooth",ART[&"booth"],Transform3D(Basis(Vector3.UP,PI),booth_at))
	_solid("BoothBase",booth_at+Vector3.UP*0.55, Vector3(1.75,1.1,1.17))
	_sign("村券售票",booth_at+Vector3(0,1.74,-0.42),PI,1.51,0.51)


func _signs() -> void:
	_sign("商 店 街",Vector3(0,4.08,Layout.MARKET_START-0.20),PI,3.49,0.83)
	_sign("商 店 街",Vector3(0,4.08,Layout.MARKET_START+0.20),0,3.49,0.83)
	_waypost("南门外　商店街\n村券售票处在前方",Vector3(-3.75,1.65,20.8),PI)
	_waypost("商店街 · %d 村券\n无票踏入　送回村口" % Profile.MARKET_FARE,Vector3(-3.45,1.65,42.3),PI)
	_waypost("北　村口　　南　磨坊\n西　染坊　　东　梨园",Vector3(5.22,1.72,73.3),-PI/2)
	_waypost("南圩磨坊\n顺田埂往南",Vector3(3.68,1.68,135.5),PI)
	_waypost("堤段施工\n暂未开放",Vector3(97,1.68,183),PI)
	_waypost("堤段施工\n暂未开放",Vector3(69.6,1.68,198.3),-PI/2)
	# Checker-painted posts define the entire unfinished embankment, including approaches off the path.
	for x in range(73,124,4):
		_warning_post(Vector3(x,0,Layout.WORKS.position.y))
	for z in range(187,248,4):
		_warning_post(Vector3(Layout.WORKS.position.x,0,z))
	for x in range(-121,124,6):
		if abs(x)>7:
			_board(Vector3(x,0.40,Layout.MARKET_START),Vector3(0.27,0.8,0.26),_sign_wood)


func _warning_post(at: Vector3) -> void:
	_board(at+Vector3.UP*0.62,Vector3(0.22,1.24,0.22),_sign_wood)
	_board(at+Vector3.UP*1.01,Vector3(0.25,0.22,0.25),_track_dust)


func _waypost(message: String, at: Vector3, yaw: float) -> void:
	_board(Vector3(at.x,at.y/2,at.z),Vector3(0.15,at.y,0.15),_sign_wood)
	_sign(message,at,yaw,2.84,1.04)


func _sign(message: String, at: Vector3, yaw: float, width: float, height: float) -> void:
	var basis := Basis(Vector3.UP,yaw)
	_board(at,Vector3(width,height,0.085),_sign_paint,basis)
	var label := Label3D.new()
	label.text = message
	label.font = Layout.FONT
	label.font_size = 72
	label.pixel_size = minf(width/(72.0*_longest_line(message)*1.08),height/(84.0*(message.count("\n")+1)))
	label.outline_size = 0
	label.modulate = Color("#fff1c8")
	label.visibility_range_end = 38
	label.transform = Transform3D(basis,at+basis*Vector3.BACK*0.052)
	add_child(label)


func _longest_line(text: String) -> int:
	var n := 1
	for line in text.split("\n"):
		n = maxi(n,line.length())
	return n


func _orchards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5408
	var transforms: Array[Transform3D] = []
	for patch: Vector2 in [Vector2(-100,28),Vector2(67,26),Vector2(-50,90),Vector2(31,100),
			Vector2(-98,162),Vector2(-39,160),Vector2(54,161),Vector2(100,163),
			Vector2(-119,218),Vector2(28,204)]:
		for row in 3:
			for col in 4:
				var p := patch + Vector2(col*6.3+rng.randf_range(-0.6,0.6),row*5+rng.randf_range(-0.5,0.5))
				if not _far_from_lane(p):
					continue
				var s := rng.randf_range(0.80,1.24)
				var b := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*s)
				transforms.append(Transform3D(b,Vector3(p.x,0,p.y)))
				_solid("Trunk",Vector3(p.x,s*1.2,p.y),Vector3(0.45,2.4,0.45)*s)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = ART[&"tree"]
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index,transforms[index])
	var trees := MultiMeshInstance3D.new()
	trees.name = "PearOrchards"
	trees.multimesh = batch
	add_child(trees)


func _far_from_lane(p: Vector2) -> bool:
	for road in roads:
		if road.grow(1.5).has_point(p):
			return false
	for house in roofs:
		if house.grow(2.8).has_point(p):
			return false
	return true


func _solid(label: String, at: Vector3, size: Vector3) -> void:
	var block := BoxShape3D.new()
	block.size = size
	var collider := CollisionShape3D.new()
	collider.shape = block
	var wall := StaticBody3D.new()
	wall.name = label
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.position = at
	wall.add_child(collider)
	add_child(wall)


func _board(at: Vector3, size: Vector3, material: Material, basis := Basis.IDENTITY) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	return _visual("Board",box,Transform3D(basis,at))


func _visual(label: String, mesh: Mesh, pose: Transform3D) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = mesh
	model.transform = pose
	add_child(model)
	return model
