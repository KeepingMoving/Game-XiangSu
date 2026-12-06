extends Node3D
## One unit is a metre; the walkable turf is at y=0 and north is -Z.

const Batch := preload("res://pawn/world/voxel_batch.gd")
const Art := preload("res://pawn/world/pasture_art.gd")
const GIANT_FOOT := Vector3(5, 1.6, -22)
const GIANT_SCALE := 1.34
const STATIONS := {
	"stamp": Vector3(-9, 1.10, -1), "dock": Vector3(-7, 0.95, 10),
	"bell": Vector3(8, 1.25, -2), "contract": Vector3(6, 1.15, -12),
	"name": Vector3(-7, 1.35, -10), "upgrade": Vector3(5, 1.0, 6),
	"exit": Vector3(-10, 0.98, 12)
}

@export var world_seed: int = 1
var _rng := RandomNumberGenerator.new()
var _scenery := Batch.new()
var _solids := StaticBody3D.new()
var _items: Dictionary = {}
var _cells: Dictionary = {}
var _dock_light := Batch.new()
var _lamp_marks: Array[Node3D] = []
var _cube := BoxMesh.new()
var _stone := StandardMaterial3D.new()
var _chalk := StandardMaterial3D.new()


func _ready() -> void:
	_rng.seed = world_seed
	_scenery.name = "IslandArt"
	_solids.name = "GroundAndMasonry"
	add_child(_scenery)
	add_child(_solids)
	_atmosphere()
	_landscape()
	_build_landmarks()
	_build_interactives()
	_scenery.bake()


func spawn_position() -> Vector3:
	return to_global(Vector3(0, 0.16, 13))


func ram_spawn() -> Vector3:
	if posmod(world_seed, 2) == 0:
		return to_global(Vector3(-3, 0.12, -5))
	return to_global(Vector3(1, 0.12, -4))


func ticket_position(id: String) -> Vector3:
	var p: Vector3 = STATIONS.get(id, Vector3.ZERO)
	if id == "name" and posmod(world_seed, 2) == 1:
		p.x -= 1.0
	return to_global(p)


func giant_eye_position() -> Vector3:
	return to_global(GIANT_FOOT + Vector3(0, 9.28, 2.3) * GIANT_SCALE)


func cover_camera_position() -> Vector3:
	return to_global(Vector3(-19, 11.0, 24))


func cover_camera_target() -> Vector3:
	return to_global(Vector3(-9, 4.4, -6))


func break_at(world: Vector3) -> bool:
	var cell := Vector3i(to_local(world).floor())
	if not _cells.has(cell):
		return false
	var body: StaticBody3D = _cells[cell]
	_cells.erase(cell)
	body.hide()
	body.collision_layer = 0
	body.queue_free()
	return true


func place_at(world: Vector3) -> bool:
	var cell := Vector3i(to_local(world).floor())
	if cell.y < 0 or cell.y > 3 or absi(cell.x) > 12 or absi(cell.z) > 13 or _cells.has(cell):
		return false
	var center := Vector3(cell) + Vector3.ONE * 0.5
	for key in STATIONS:
		if to_local(ticket_position(key)).distance_squared_to(center) < 4.0:
			return false
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := BoxShape3D.new()
	probe.size = Vector3.ONE * 0.96
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, to_global(center))
	query.collision_mask = 7
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return false
	_make_cell(cell, true)
	return true


func lamp_changed(active: bool) -> void:
	for mark in _lamp_marks:
		if is_instance_valid(mark):
			mark.visible = active


func set_collected(id: String) -> void:
	var item: StaticBody3D = _items.get(id)
	if item != null:
		item.hide()
		item.collision_layer = 0


func set_dock_open() -> void:
	_dock_light.visible = true


func _add_collision(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = center
	body.add_child(collider)


func _masonry(p: Vector3, size: Vector3, color: Color) -> void:
	_scenery.box(p, size, color)
	_add_collision(_solids, p, size)


func _atmosphere() -> void:
	var sky_color := ProceduralSkyMaterial.new()
	sky_color.sky_top_color = Color("#647ca1")
	sky_color.sky_horizon_color = Color("#ffd6a1")
	sky_color.sky_curve = 0.19
	sky_color.ground_horizon_color = Color("#ebc195")
	sky_color.ground_bottom_color = Color("#99afac")
	sky_color.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_color
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d4d8e8")
	env.ambient_light_energy = 0.46
	env.fog_enabled = true
	env.fog_light_color = Color("#c9ab9b")
	env.fog_density = 0.0027
	env.fog_sky_affect = 0.05
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = env
	add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.name = "Sunset"
	sun.rotation_degrees = Vector3(-40,-40,0)
	sun.light_color = Color("#ffe2ad")
	sun.light_energy = 0.76
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 53
	add_child(sun)


func _has_tile(x: int, z: int) -> bool:
	var corner := maxi(0, absi(x) - 4) + maxi(0, absi(z) - 5)
	return absi(x) <= 7 and absi(z) <= 8 and corner <= 4


func _trail(p: Vector2) -> bool:
	var fork := Vector2(0,5)
	var west := Vector2(-8,-2)
	var east := Vector2(8,-3)
	var south := Vector2(0,14)
	var lines := [[south,fork],[fork,west],[fork,east],[west,Vector2(-7,-11)],
		[east,Vector2(6,-12)],[Vector2(-7,-11),Vector2(6,-12)],[south,Vector2(-10,11)]]
	for line in lines:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1])) < 1.95:
			return true
	return false


func _landscape() -> void:
	var turf := [Color("#576e46"), Color("#63764a"), Color("#708451"), Color("#637b50")]
	var paths := [Color("#b38b5d"), Color("#bf9163"), Color("#b58c62")]
	for z in range(-8,9):
		var first := 8
		var last := -8
		for x in range(-7,8):
			if not _has_tile(x,z):
				continue
			first = mini(first,x)
			last = maxi(last,x)
			var p := Vector3(x*2, 0, z*2)
			var path_tile := _trail(Vector2(p.x,p.z))
			var colors := paths if path_tile else turf
			_scenery.box(p + Vector3.DOWN * .13, Vector3(2,.26,2), colors[_rng.randi_range(0,colors.size()-1)])
			if _rng.randf() < .47:
				var d := Vector3(_rng.randf_range(-.75,.75),0,_rng.randf_range(-.75,.75))
				if path_tile:
					_scenery.box(p+d+Vector3.UP*.012,Vector3(.40,.024,.22),Art.SAND)
				else:
					_scenery.box(p+d+Vector3.UP*.10,Vector3(.09,.20,.07),Color("#636f43"))
					_scenery.box(p+d+Vector3(.07,.20,0),Vector3(.12,.10,.10),Color("#e3ad72"))
			if not (_has_tile(x-1,z) and _has_tile(x+1,z) and _has_tile(x,z-1) and _has_tile(x,z+1)):
				var depth := _rng.randf_range(2.5,4.0)
				_scenery.box(p+Vector3.DOWN*(depth/2+.24),Vector3(2,depth,2),Art.SHALE)
				_scenery.box(p+Vector3.DOWN*.49,Vector3(2.08,.34,2.08),Art.SAND)
				_scenery.box(p+Vector3.DOWN*1.8,Vector3(2.13,.31,2.13),Art.BASALT)
		_add_collision(_solids, Vector3(first+last,-.25,z*2),Vector3((last-first+1)*2,.50,2))
	_scenery.box(Vector3(0,-4.9,0), Vector3(230,1.2,230), Color("#245863"))
	for i in 150:
		var wx := _rng.randf_range(-65,65)
		var wz := _rng.randf_range(-60,43)
		if absf(wx)<16 and absf(wz)<18:
			continue
		_scenery.box(Vector3(wx,-4.28,wz), Vector3(_rng.randf_range(.6,3.4),.03,.13), Color("#648984"))
	_horizon()


func _horizon() -> void:
	# Stepped silhouettes render as actual voxel mesas from either camera.
	for i in range(-7,8):
		var x := i * 8.5
		var z := -45.0 - absf(cos(i*1.67))*10.0
		var height := 4.0 + absf(sin(i*1.7)) * 11.0
		for j in 4:
			var w := 14.0 - j*3.1
			_scenery.box(Vector3(x+j*.45,-4+j*height/4.0,z),Vector3(w,height/3.0,7-j), Color("#897c85").lerp(Color("#af918e"),j*.22))
	for i in 9:
		var x := -65.0+i*15.5
		var y := 14.0 + 4.0 * sin(i*2.3)
		var z := -58.0 - cos(i)*5.0
		_scenery.box(Vector3(x,y,z),Vector3(7.0,.44,1.2),Color("#fbdab7"))
		_scenery.box(Vector3(x+1.5,y+.55,z),Vector3(3.8,.67,1.1),Color("#ffeac9"))
	for i in 3:
		var width := 6.0 if i==1 else 4.1
		_scenery.box(Vector3(-24,17 + i*1.6,-59),Vector3(width,1.64,.6),Color("#ffdda0"))
	var shrine := Vector3(-23,2,-30)
	for step in 3:
		_scenery.box(shrine+Vector3(0,-2.5 + step*1.4,0),Vector3(10.4-step*1.35,1.7,7.4-step*.8),Art.SHALE)
	for i in 4:
		Art.pillar(_scenery,shrine+Vector3(-3.36+i*2.24,.92,0),3.4)
	for step in 3:
		_scenery.box(shrine+Vector3(0,5.04+step*.38,0),Vector3(9.1-step*2.6,.40,2.65),Art.SAND)
	for i in 6:
		var bird := Vector3(-13.0+i*1.9, 7.8+sin(i*.8)*.9, -21.0-i*.48)
		_scenery.box(bird,Vector3(.37,.11,.12),Art.BASALT)
		_scenery.box(bird+Vector3(.30,.11,0),Vector3(.27,.12,.11),Art.BASALT)
		_scenery.box(bird+Vector3(-.30,.11,0),Vector3(.27,.12,.11),Art.BASALT)


func _build_landmarks() -> void:
	# The cliff-giant and the sea lie beyond the traversable pasture.
	_scenery.box(GIANT_FOOT + Vector3.DOWN*2.9,Vector3(12,5.8,7),Art.SHALE)
	_scenery.box(GIANT_FOOT + Vector3.DOWN*.4,Vector3(10,.8,6.6),Color("#949467"))
	var shepherd := Batch.new()
	shepherd.name = "CyclopeanShepherd"
	shepherd.position = GIANT_FOOT
	shepherd.scale = Vector3.ONE * GIANT_SCALE
	add_child(shepherd)
	Art.cyclops(shepherd, Vector3.ZERO)
	shepherd.bake()
	for p in [Vector3(-9,0,-14), Vector3(-3,0,-14), Vector3(3,0,-15), Vector3(9,0,-14)]:
		Art.pillar(_scenery,p,5.1)
		_add_collision(_solids,p+Vector3.UP*2.55,Vector3(1.12,5.1,1.12))
	_scenery.box(Vector3(-6,5.8,-14),Vector3(8,.53,1.47),Art.IVORY)
	_scenery.box(Vector3(6,5.8,-14.5),Vector3(7.6,.53,1.48),Art.IVORY)
	for side in [-1.0,1.0]:
		var base := Vector3(6.0*side,5.80,-14.0 if side<0 else -14.5)
		_scenery.box(base+Vector3(0,.38,0), Vector3(8.34,.25,1.68), Art.SAND)
		for i in 7:
			_scenery.box(base+Vector3(-3.0+i,.0,.75), Vector3(.55,.23,.08), Art.TEAL)
	for p in [Vector3(-12,0,-6), Vector3(11,0,-5), Vector3(-4,0,3)]:
		Art.pillar(_scenery,p,2.6,true)
		_add_collision(_solids,p+Vector3.UP*1.3,Vector3(1.05,2.6,1.05))
	for p in [Vector3(-12,0,4),Vector3(-10,0,6),Vector3(-13,0,-1),Vector3(-12,0,-11),
			Vector3(12,0,-9),Vector3(12.8,0,3),Vector3(10.8,0,9),Vector3(8.2,0,12),Vector3(-2,0,-13.7)]:
		var size := _rng.randf_range(2.8,4.3)
		Art.cypress(_scenery,p,size)
		_add_collision(_solids,p+Vector3.UP*.87,Vector3(.52,1.74,.52))
	for p in [Vector3(11,0,-12), Vector3(10,0,-10), Vector3(-11,0,-12)]:
		Art.meadow_ram(_scenery,p,1.0)
	_stone_shed(Vector3(-9,0,-2.3))
	_port()
	_reliquary()
	_pasture_fences()
	for p in [Vector3(-8.7,0,7.5),Vector3(-5,0,7.5),Vector3(-6,0,-9.5),Vector3(5,0,-11.8)]:
		Art.brazier(_scenery,p)
	# Weathered flags and stepping stones visually connect both branches.
	for p in [Vector3(-3,0,5),Vector3(3,0,3),Vector3(8.5,0,-7)]:
		_scenery.box(p+Vector3.UP*1.5,Vector3(.17,3,.17),Art.WOOD)
		_scenery.box(p+Vector3(.51,2.52,0),Vector3(.95,.64,.08),Art.RED)
		_scenery.box(p+Vector3(.36,2.11,0),Vector3(.65,.23,.08),Art.RED)
	# Hand-painted fork sign: square seal to the west, suspended bell to the east.
	var sign_pos := Vector3(-1.7,0,8.2)
	_masonry(sign_pos+Vector3.UP*.88,Vector3(.17,1.76,.21),Art.WOOD)
	for row in 2:
		var s := -1.0 if row==0 else 1.0
		var sign_y := 1.74 - row*.53
		var board := sign_pos+Vector3(0,sign_y,0)
		_scenery.box(board,Vector3(1.78,.44,.19),Art.TEAL if row==0 else Art.RED)
		_scenery.box(board+Vector3(s*.94,0,0),Vector3(.17,.24,.19),Art.TEAL if row==0 else Art.RED)
		_scenery.box(board+Vector3(s*.43,0,.11),Vector3(.42,.07,.04),Art.IVORY)
		_scenery.box(board+Vector3(s*.58,0,.11),Vector3(.10,.19,.04),Art.IVORY)
		var icon := board+Vector3(-s*.22,-.05,.12)
		_scenery.box(icon,Vector3(.27,.10,.05),Art.GOLD)
		_scenery.box(icon+Vector3.UP*.09,Vector3(.11 if row==0 else .21,.11,.05),Art.GOLD)


func _stone_shed(p: Vector3) -> void:
	for x in [-1.75,1.75]:
		_masonry(p+Vector3(x,1.15,-.15),Vector3(.48,2.3,.50),Art.SAND)
	_masonry(p+Vector3(0,2.37,-.15),Vector3(4.55,.32,2.54),Art.IVORY)
	for i in 3:
		_masonry(p+Vector3(0,2.60+i*.19,-.15),Vector3(4.55,.25,2.5-i*.58),Art.RED.lightened(i*.045))
	_masonry(p+Vector3(0,1.05,-1.10),Vector3(3.15,2.1,.23),Art.TEAL)
	for i in 5:
		_scenery.box(p+Vector3(-1.78+i*.87,2.35,1.09),Vector3(.16,.19,.12),Art.COPPER)
	_masonry(p+Vector3(-2.40,.37,0),Vector3(.80,.74,.83),Art.WOOD)
	_scenery.box(p+Vector3(-2.40,.60,0),Vector3(.83,.08,.86),Art.COPPER)


func _reliquary() -> void:
	# A roof and two side walls make the lamp cache visible from its doorway only.
	var p := Vector3(8,0,-2)
	for side in [-1.0,1.0]:
		var s := float(side)
		for level in 3:
			_masonry(p+Vector3(s*2.61,.48+level*.94,.64),Vector3(.65,.93,4.12),Art.SHALE.lightened(level*.045))
		_scenery.box(p+Vector3(s*2.61,2.89,.54),Vector3(.86,.16,4.57),Art.COPPER)
		Art.pillar(_scenery,p+Vector3(s*2.60,0,-1.88),2.7)
		_add_collision(_solids,p+Vector3(s*2.6,1.30,-1.88),Vector3(.9,2.60,.9))
	_scenery.box(p+Vector3(0,3.09,.25),Vector3(6.02,.31,5.49),Art.SAND)
	_add_collision(_solids,p+Vector3(0,3.09,.25),Vector3(6.02,.31,5.49))
	_scenery.box(p+Vector3(0,3.31,.25),Vector3(5.66,.15,5.18),Art.TEAL)
	for i in 5:
		_scenery.box(p+Vector3(-2.20+i*1.10,3.55,.25),Vector3(.14,.40,5.04),Art.TEAL.darkened(.12))
	_scenery.box(p+Vector3(0,3.34,3.01),Vector3(6.08,.32,.29),Art.IVORY)
	for i in 7:
		_scenery.box(p+Vector3(-2.4+i*.8,3.35,3.19),Vector3(.3,.17,.08),Art.INK)


func _pasture_fences() -> void:
	# Short rails leave the central north-south trail and task approaches open.
	for corner in [Vector3(-11.9,0,-8.1),Vector3(9.4,0,-8.2)]:
		for i in 4:
			_scenery.box(corner+Vector3(i*1.03,.54,0),Vector3(.20,1.08,.22),Art.WOOD)
		for y in [.36,.74]:
			_scenery.box(corner+Vector3(1.55,y,0),Vector3(3.32,.14,.16),Art.COPPER)
		_add_collision(_solids,corner+Vector3(1.55,.5,0),Vector3(3.35,1,.25))
	for p in [Vector3(-8,0,-8),Vector3(-10,0,-9),Vector3(11,0,-7)]:
		_scenery.box(p+Vector3.UP*.35,Vector3(.93,.7,.68),Color("#b79c5f"))
		for x in [-.29,.29]:
			_scenery.box(p+Vector3(x,.36,0),Vector3(.09,.74,.71),Art.WOOD)


func _port() -> void:
	for i in 12:
		_scenery.box(Vector3(-7.7 + (i%4)*.66,.017,9.8+floori(i/4.0)*.69),Vector3(.642,.04,.667),Art.WOOD)
	for x in [-8.7,-5.1]:
		_masonry(Vector3(x,1.65,10), Vector3(.27,3.3,.28),Art.WOOD)
	_scenery.box(Vector3(-6.9,3.27,10),Vector3(4.2,.25,.55),Art.COPPER)
	for i in 6:
		var c := Art.TEAL if i%2 == 0 else Art.IVORY
		_scenery.box(Vector3(-8.63+i*.69,3.47,10.0),Vector3(.69,.19,1.85),c)
		_scenery.box(Vector3(-8.63+i*.69,3.27,10.87),Vector3(.69,.32,.13),c)
	# A moored shallow hull beyond the shore, its square sail visible from spawn.
	var boat := Vector3(-12.8,-1.2,14.5)
	_scenery.box(boat,Vector3(5.6,.7,2.05),Art.WOOD)
	_scenery.box(boat+Vector3.UP*.4,Vector3(6.6,.38,2.24),Art.COPPER)
	_scenery.box(boat+Vector3.UP*2.62,Vector3(.16,4.80,.16),Art.WOOD)
	for i in 4:
		_scenery.box(boat+Vector3(.15+i*.14,2.15+i*.63,0),Vector3(3.0-i*.54,.63,.11), Art.IVORY if i%2==0 else Art.RED)


func _build_interactives() -> void:
	_cube.size = Vector3.ONE * .986
	_stone.albedo_color = Color("#ad9c86")
	_chalk.albedo_color = Color("#c3ac86")
	# A ticket swaps the vault's intact entrance. Both seeds also offer a diggable shortcut.
	var south_wall := posmod(world_seed,2) == 1
	for x in range(5,11):
		for y in 3:
			if south_wall or x < 7 or x > 8:
				_make_cell(Vector3i(x,y,1),false)
			if not south_wall and x >= 6 and x <= 9:
				_make_cell(Vector3i(x,y,-5),false)
	for id: String in STATIONS:
		var p := to_local(ticket_position(id))
		_masonry(Vector3(p.x,.30,p.z),Vector3(1.12,.60,1.0),Art.BASALT)
		_scenery.box(Vector3(p.x,.67,p.z),Vector3(1.22,.15,1.1), Art.SAND)
		var body := StaticBody3D.new()
		body.name = id.capitalize()
		add_child(body)
		body.position = p
		_add_collision(body,Vector3.ZERO,Vector3(.63,.62,.54))
		var model := Batch.new()
		body.add_child(model)
		Art.item(model,id)
		model.bake()
		_items[id] = body
	add_child(_dock_light)
	for i in 4:
		_dock_light.box(Vector3(-8.1+i*.79,3.11,10.88),Vector3(.37,.23,.07),Color("#a5ffe3"))
	_dock_light.bake()
	_dock_light.hide()


func _make_cell(cell: Vector3i, placed: bool) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(cell) + Vector3.ONE * .5
	add_child(body)
	_add_collision(body,Vector3.ZERO,Vector3.ONE)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _cube
	mesh.material_override = _chalk if placed or posmod(cell.x+cell.y,4)==0 else _stone
	body.add_child(mesh)
	var cracks := Batch.new()
	body.add_child(cracks)
	for side in [-1.0,1.0]:
		cracks.box(Vector3(.12,.15,side * .497),Vector3(.05,.29,.01),Art.SHALE)
		cracks.box(Vector3(.045,.02,side * .497),Vector3(.19,.045,.01),Art.SHALE)
	cracks.bake()
	if not placed and cell.y == 1 and cell.x in [7,8]:
		var mark := Batch.new()
		body.add_child(mark)
		var side := 1.0 if cell.x == 7 else -1.0
		for z in [-.501,.501]:
			mark.box(Vector3(.28*side,.27,z),Vector3(.42,.065,.017),Art.GOLD)
			mark.box(Vector3(.28*side,-.27,z),Vector3(.42,.065,.017),Art.GOLD)
			mark.box(Vector3(.08*side,0,z),Vector3(.07,.59,.017),Art.GOLD)
		mark.bake(true)
		mark.hide()
		_lamp_marks.append(mark)
	_cells[cell] = body
