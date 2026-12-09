extends "res://wu_village/art_review/street_map.gd"

const COTTAGE := preload("res://wu_village/art_review/models/env_cottage.glb")
const DISTANT_HILLS := preload("res://wu_village/art_review/models/env_ridge.glb")
const CANE_STOOL := preload("res://wu_village/production/models/env_rural_cane.glb")
const RIPE_CANE := preload("res://wu_village/production/models/env_rural_ripe.glb")
const PEAR := preload("res://wu_village/production/models/env_rural_pear.glb")
const MAIZE_RACK := preload("res://wu_village/production/models/env_rural_maize.glb")
const WASH_BENCH := preload("res://wu_village/production/models/env_rural_wash.glb")
const FIELD_SOIL := preload("res://wu_village/production/rural_ground.tres")

@export_group("乡居与田间美术")
@export_range(5, 12, 1) var cane_stools_per_row := 9
@export var country_ground_material: Material = FIELD_SOIL
@export var country_cottage: PackedScene = COTTAGE
var _south_gate_wall: MeshInstance3D
var _south_gate_body: StaticBody3D


func set_south_gate_open(open: bool) -> void:
	_south_gate_wall.visible = not open
	_south_gate_body.collision_layer = 0 if open else 1


func _building(origin: Vector3, width: float, depth: float, height: float, _brick: Color, _awning := false) -> void:
	var east_facing := origin.x < -18.0 or (origin.z < -22.0 and origin.x < -10.0)
	var grain_house := origin.x < -10.0
	var facing := PI / 2.0 if east_facing else 0.0
	var shell := country_cottage.instantiate() as Node3D
	shell.name = "DryingCornCourtyard" if grain_house else "LaundryCourtyard"
	shell.position = origin
	shell.rotation.y = facing
	shell.scale = Vector3((depth if east_facing else width) / 6.4, height / 3.20,
		(width if east_facing else depth) / 5.4)
	_geometry.add_child(shell, true)
	var dressing := (MAIZE_RACK if grain_house else WASH_BENCH).instantiate() as Node3D
	dressing.name = "MaizeBraids" if grain_house else "LinenAndWashStone"
	dressing.position = Vector3(-1.71, 0.02, 3.04)
	shell.add_child(dressing)
	minimap_buildings.append(Rect2(origin.x-width/2.0, origin.z-depth/2.0, width, depth))
	_collision(origin + Vector3.UP*height/2.0, Vector3(width,height,depth))


func _terrain() -> void:
	var soil := MeshInstance3D.new()
	soil.name = "VillageAndFieldSoil"
	var plane := PlaneMesh.new()
	plane.size = Vector2(142, 156)
	soil.mesh = plane
	soil.position = Vector3(0, -0.006, -8)
	soil.material_override = country_ground_material
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geometry.add_child(soil)
	_collision(Vector3(0, -0.30, -8), Vector3(46, 0.60, 52))
	for road: Rect2 in [Rect2(-2.7,-34,5.4,52),Rect2(-17.25,-25.5,2.9,35),Rect2(4.3,-17.35,5.2,29)]:
		minimap_roads.append(road)
	for z: float in [-19.2,0.0,10.4]:
		minimap_roads.append(Rect2(-16.1,z-1.9,22,3.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77261
	for side: float in [-1.0, 1.0]:
		_collision(Vector3(23.3*side,1.8,-8),Vector3(0.6,3.6,52))
		_fieldstone_edge(Vector3(23.0*side,0,-34.0),Vector3.BACK,52,rng)
		if side < 0.0:
			_collision(Vector3(0,1.8,-34.3),Vector3(46,3.6,0.6))
			_fieldstone_edge(Vector3(-23,0,-33.8),Vector3.RIGHT,46,rng)
		else:
			for x: float in [-13.5, 13.5]:
				_collision(Vector3(x,1.8,18.3),Vector3(19,3.6,0.6))
				_fieldstone_edge(Vector3(x-9.5,0,17.8),Vector3.RIGHT,19,rng)
			_south_gate_body = _collision(Vector3(0,1.8,18.3),Vector3(8,3.6,0.6))
			var terrain_batch := _mesh
			_mesh = Voxels.new()
			_fieldstone_edge(Vector3(-4,0,17.8),Vector3.RIGHT,8,rng)
			_south_gate_wall = _mesh.attach(_geometry, _material)
			_south_gate_wall.name = "SouthGateStonework"
			_mesh = terrain_batch
	var hills := DISTANT_HILLS.instantiate() as Node3D
	hills.name = "WesternEscarpment"
	hills.position = Vector3(-54,-1.1,-15)
	hills.rotation.y = PI / 2.0
	add_child(hills)
	var distant: Array[Transform3D] = []
	for row in 2:
		for crown in 6:
			var x := -26.7 - row*6.2 + rng.randf_range(-1.3,1.3)
			var z := -32.9 + crown*7.4 + row*2.1 + rng.randf_range(-1.1,1.1)
			var size := rng.randf_range(0.68,1.12) * (1.0 + row*0.19)
			distant.append(Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size),Vector3(x,0,z)))
	_rural_instances(PEAR, distant, "WestOrchard", false)
	_rural_verges(rng)
	_kitchen_gardens(rng)


func _fieldstone_edge(start_at: Vector3, along: Vector3, length_metres: float, rng: RandomNumberGenerator) -> void:
	var along_x := absf(along.x) > 0.5
	var palette := [Color("#8e836f"),Color("#a5967f"),Color("#948976"),Color("#a3947c"),Color("#a69782")]
	for course in 3:
		var travelled := 0.0
		while travelled < length_metres - 0.01:
			var span := minf(length_metres-travelled,rng.randf_range(0.59,1.38))
			var depth := rng.randf_range(0.41,0.54) - course*0.037
			var h := 0.18 + 0.023*sin(travelled*.63)
			var center := start_at + along*(travelled+span/2.0) + Vector3.UP*(course*0.18+h/2.0)
			var size := Vector3(span,h,depth) if along_x else Vector3(depth,h,span)
			_box(center,size,palette[rng.randi_range(0,palette.size()-1)])
			travelled += span


func _rural_verges(rng: RandomNumberGenerator) -> void:
	var grass := [Color("#889148"),Color("#a29b57"),Color("#738147"),Color("#a99b66")]
	for tuft in 230:
		var north := tuft % 3 != 0
		var z := rng.randf_range(-25.0,10.5)
		var x := rng.randf_range(-16.1,4.0)
		var signum := 1.0 if tuft % 2 == 0 else -1.0
		if north:
			var lane_x := -15.8 if tuft%4 < 2 else 0.0
			x = lane_x + signum*((1.71 if lane_x < 0 else 2.86)+rng.randf_range(0.0,0.87)) + 0.16*sin(z)
			if absf(z)<2.1 or absf(z+19.2)<2.2 or absf(z-10.4)<2.1:
				continue
		else:
			var lane_z: float = [-19.2,0.0,10.4][floori(tuft / 3.0) % 3]
			z = lane_z + signum*rng.randf_range(2.12,2.60)
			if absf(x)<2.6 or absf(x+15.8)<1.7:
				continue
		var center := Vector3(x,0.0,z)
		for blade_index in 3:
			var h := rng.randf_range(0.065,0.195)
			var angle := rng.randf_range(-PI,PI)
			var tilt := Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, rng.randf_range(-0.6,0.6))
			_box(center+Vector3(rng.randf_range(-.086,.086),h/2.0,rng.randf_range(-.07,.07)),
				Vector3(0.027,h,0.025),grass[rng.randi_range(0,3)],tilt)
		if tuft%4 == 0:
			_box(center+Vector3(0.15,0.008,0.07),Vector3(0.127,0.038,0.094),Color("#a59780"))


func _kitchen_gardens(rng: RandomNumberGenerator) -> void:
	var cabbages := [Color("#637c55"),Color("#738b58"),Color("#829264"),Color("#94a16e")]
	# Narrow vegetable ridges beside two homes, continuing into the fields
	# beyond the dry stone wall. Their open ends face the farm lane.
	for plot: Vector3 in [Vector3(-21.5,0,1.42),Vector3(-19.8,0,-20.5),Vector3(-29.8,0,-8.5),Vector3(-28,0,-19.0)]:
		for row in 3:
			var at := plot+Vector3(row*0.77,0,0)
			for bed in 5:
				var center := at + Vector3(rng.randf_range(-0.039,0.039),0.018,-bed*0.70)
				_box(center,Vector3(0.45,.082,.71),Color("#806d50"),Basis(Vector3.UP,rng.randf_range(-.043,.043)))
				var spin := rng.randf_range(-PI,PI)
				for leaf in 6:
					var angle := spin+leaf*TAU/6.0
					var offset := Vector3(sin(angle),0,cos(angle))
					var tip := center+offset*0.104+Vector3.UP*rng.randf_range(.115,.149)
					_box(tip,Vector3(.079,.155,.10),cabbages[leaf%4],
						Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.82))
				_box(center+Vector3.UP*.175,Vector3(.094,.086,.093),Color("#a2a579"),Basis(Vector3.UP,spin))
	# Five staggered stakes carry split bamboo rails. Fine runners grow alongside.
	var left := Vector3(-19.32,0,-23.58)
	for stake in 5:
		var foot := left + Vector3(stake*.41,0,0)
		for side: float in [-1.0,1.0]:
			var base := foot+Vector3(0,0,side*.35)
			var top := foot+Vector3(.09,1.43,-side*.045)
			_rural_pole(base,top,.036,Color("#a48b62"))
			for sprout in 4:
				var vine := base.lerp(top,.20+sprout*.18)
				_box(vine+Vector3(side*.049,0.0,.02),Vector3(.115,.064,.066),
					cabbages[(sprout+stake)%4],Basis(Vector3.FORWARD,side*.58))
	_rural_pole(left+Vector3(-.20,1.37,0),left+Vector3(1.90,1.37,0),.045,Color("#937a53"))


func _rural_pole(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b-a
	_box((a+b)*0.5,Vector3(width,width,axis.length()),color,Basis.looking_at(axis,Vector3.UP))


func _cane_plot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 97135
	var stools: Array[Transform3D] = []
	var earth := [Color("#987853"),Color("#826749"),Color("#997b57"),Color("#8a6b4c")]
	for row in 6:
		var x := -13.3 + row * 0.96
		for clod in 12:
			var z := -19.33 + clod*0.694
			_box(Vector3(x+0.04*sin(clod*0.80+row),0.013,z),Vector3(rng.randf_range(0.54,0.72),0.088,rng.randf_range(.63,.74)),
				earth[rng.randi_range(0,3)],Basis(Vector3.UP,rng.randf_range(-0.048,0.048)))
		for plant in cane_stools_per_row:
			var fraction := (plant + 0.5)/float(cane_stools_per_row)
			var center := Vector3(x+rng.randf_range(-0.13,0.13),0.043,-19.47+fraction*8.19+rng.randf_range(-.18,.18))
			var size := rng.randf_range(.74,1.10)
			var pose := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(size,size*rng.randf_range(.95,1.08),size))
			stools.append(Transform3D(pose,center))
	_rural_instances(CANE_STOOL, stools, "CaneRows", true)
	# An intact straw-covered field edge alongside the original interaction range.
	for clod in 15:
		var z := -19.5+clod*.59
		_box(Vector3(-7.82,0.025,z),Vector3(.24,.085,.60),earth[clod%4],Basis(Vector3.UP,0.045*sin(clod)))
	_plate(cane_at+Vector3(1.36,1.59,0.18),"偷甘蔗一根\n罚款 200 元",2.72,0.86,
		Color("#e0c798"),Color("#873d34"),true,0.28)
	cane_prop = RIPE_CANE.instantiate() as Node3D
	cane_prop.name = "HarvestableGoldenCane"
	# Keep the gold stalk clear of the player's shoulder at the warning sign.
	# The interaction anchor remains in the open lane beside its roots.
	cane_prop.position = cane_at + Vector3(-1.06,0.025,0.26)
	add_child(cane_prop)


func _tree(at: Vector3, scale_factor: float, trunk_collision: bool) -> void:
	if at.is_equal_approx(Vector3(15.0,0,-7.0)):
		super._tree(at, scale_factor, trunk_collision)
		return
	var tree := PEAR.instantiate() as Node3D
	tree.name = "VillagePear"
	tree.position = at
	tree.scale = Vector3.ONE*scale_factor
	tree.rotation.y = fposmod(at.x*0.357+at.z*0.152,TAU)
	_geometry.add_child(tree, true)
	if trunk_collision:
		_collision(at+Vector3.UP*1.30,Vector3(0.56,2.6,0.52)*scale_factor)


func _rural_instances(scene: PackedScene, transforms: Array[Transform3D], label: StringName, shadows: bool) -> void:
	var source := scene.instantiate()
	var models := source.find_children("*","MeshInstance3D",true,false)
	if source is MeshInstance3D:
		models.append(source)
	assert(models.size() == 1, "Rural GLB must contain one batched mesh.")
	var model := models[0] as MeshInstance3D
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model.mesh
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index,transforms[index]*model.transform)
	var render := MultiMeshInstance3D.new()
	render.name = label
	render.multimesh = batch
	if not shadows:
		render.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geometry.add_child(render)
	source.free()
