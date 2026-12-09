extends SceneTree
## Bake with Godot --headless --path 像素 --script res://wu_village/first_day/fishing/models/build_river.gd
## Local origin is the angler's feet. The channel runs east–west, north of the village.

const Voxels := preload("res://wu_village/world/voxel_batch.gd")
const CURRENT := preload("res://wu_village/first_day/fishing/models/river_current.gdshader")
const DIRECTORY := "res://wu_village/first_day/fishing/models/"
const HALF_LENGTH := 112
const WATER_LEVEL := 0.105
const STONE := [Color("#a1977d"), Color("#8d8c78"), Color("#a69c84"), Color("#bab39a")]
const LEAF := [Color("#586d4b"), Color("#708351"), Color("#849055"), Color("#8f9a63")]
const WOOD := Color("#705742")

var earth := Voxels.new()
var random := RandomNumberGenerator.new()
var failed := false
var reflection_profile := Image.create_empty(1024, 96, false, Image.FORMAT_RGBA8)


func _initialize() -> void:
	random.seed = 68275
	_landscape()
	_bake_water()
	_bridge()
	_near_shore()
	_boat(Vector3(-4.55, WATER_LEVEL, -5.75), 0.18, true)
	_boat(Vector3(5.1, WATER_LEVEL, -17.8), -0.23, false)
	var root_node := Node3D.new()
	var material := Voxels.palette_material()
	var mesh := earth.attach(root_node, material).mesh as ArrayMesh
	mesh.surface_set_material(0, material)
	_save(mesh, "river_banks")
	root_node.free()
	quit(1 if failed else 0)


func _save(mesh: ArrayMesh, label: String) -> void:
	mesh.resource_name = label
	var error := ResourceSaver.save(mesh, DIRECTORY + label + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		failed = true
		push_error("Failed to bake %s: %s" % [label, error_string(error)])


func _near_z(x: float) -> float:
	# Behind the village the old fieldstone wall doubles as a straight flood embankment.
	var bend := smoothstep(15.0, 83.0, absf(x))
	return -1.56 + bend * (8.7 * sin(x * 0.055) - 5.0)


func _far_z(x: float) -> float:
	return _near_z(x) - 42.0 - 6.6 * sin(x * 0.073 + 0.22) - 3.3 * sin(x * 0.162)


func _bake_water() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-HALF_LENGTH, HALF_LENGTH, 2):
		for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1),
				Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			var along := x + 2.0 * corner.x
			var depth := lerpf(_near_z(along), _far_z(along), corner.y)
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(along, corner.y))
			surface.add_vertex(Vector3(along, WATER_LEVEL, depth))
	surface.index()
	var mesh := surface.commit()
	var material := ShaderMaterial.new()
	material.shader = CURRENT
	material.set_shader_parameter("bank_profile", ImageTexture.create_from_image(reflection_profile))
	mesh.surface_set_material(0, material)
	_save(mesh, "river_surface")


func _landscape() -> void:
	# Stepped far-bank alluvium backs onto ploughed strips, trees and low blue ridges.
	var soil := [Color("#a59b76"), Color("#b4a781"), Color("#999473")]
	var pasture := [Color("#849057"), Color("#91965c"), Color("#788851")]
	for x in range(-HALF_LENGTH, HALF_LENGTH, 2):
		var cx := x + 1.0
		var far := _far_z(cx)
		var sandbar := 0.7 + 2.9 * pow(maxf(0.0, sin(cx * 0.12 + 1.6)), 3)
		earth.box(Vector3(cx, 0.13, far + sandbar / 2.0 - 1.2), Vector3(2.01, 0.11, sandbar + 4.0), soil[(x + HALF_LENGTH) % 3])
		earth.box(Vector3(cx, 0.39, far - 3.95), Vector3(2.01, 0.76, 8.6), Color("#977f60"))
		earth.box(Vector3(cx, 0.83, far - 4.45), Vector3(2.01, 0.19, 8.5), pasture[(x + HALF_LENGTH) % 3])
		earth.box(Vector3(cx, 0.64, far - 16.3), Vector3(2.01, 1.29, 24.0), pasture[(x + HALF_LENGTH) % 3])
		if absi(x) > 16:
			var near := _near_z(cx)
			earth.box(Vector3(cx, 0.13, near + 7.9), Vector3(2.02, 0.22, 16.0), soil[(x + HALF_LENGTH) % 3])
			earth.box(Vector3(cx, 0.35, near + 11.3), Vector3(2.02, 0.39, 20.5), pasture[(x + HALF_LENGTH) % 3])
		if x % 4 == 0:
			var shade: Color = pasture[random.randi_range(0, 2)]
			earth.box(Vector3(cx, 1.33, far - 9.2), Vector3(3.94, 0.18, 8), shade)
			for furrow in 4:
				earth.box(Vector3(cx + furrow * 0.82 - 1.35, 1.44, far - 9.2),
					Vector3(0.38, 0.09, 6.4), shade.lightened(0.12))
		# Three silhouette depths. Each crest is made of wide, overlapping voxel shoulders.
		if x % 4 == 0:
			_ridge(cx, -128, 22.0 + 7.3*sin(cx*0.052) + 4.5*sin(cx*0.10 + 0.7), Color("#839795"))
			_ridge(cx, -99, 12.2 + 4.1*sin(cx*0.067 + 2.2) + 2.1*sin(cx*0.15), Color("#788b7e"))
			_ridge(cx, -81, 5.9 + 2.6*sin(cx*0.095 + 1.1), Color("#808b6e"))
	for tree in 64:
		var x := random.randf_range(-94.0, 94.0)
		var far := _far_z(x)
		var rear := tree % 3 != 0
		var position := Vector3(x, 1.3 if rear else 0.85, far - (random.randf_range(13.0, 22.0) if rear else 2.7))
		_tree(position, random.randf_range(0.74, 1.38), tree % 5 == 0)
	for x: float in [-52.0, -33.0, -28.0, -12.5, -7.1, 24.5, 30.4, 39.6, 71.0]:
		_farmhouse(Vector3(x, 1.31, _far_z(x) - 9.8), random.randf_range(0.72, 1.04))


func _ridge(x: float, depth: float, height: float, color: Color) -> void:
	var minimum := maxf(1.3, height)
	earth.box(Vector3(x, minimum * 0.5 - 0.42, depth),
		Vector3(4.1, minimum, 15), color)
	earth.box(Vector3(x + 0.7, minimum - 0.5, depth - 2.0),
		Vector3(4.45, 1.9, 11.8), color.lightened(0.025))


func _pole(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var d := b - a
	var up := Vector3.RIGHT if absf(d.normalized().y) > 0.98 else Vector3.UP
	earth.box((a + b) / 2.0, Vector3(width, width, d.length()), color, Basis.looking_at(d, up))


func _tree(at: Vector3, scale_factor: float, poplar: bool) -> void:
	var h := (6.7 if poplar else 4.8) * scale_factor
	var spread := (0.78 if poplar else 1.68) * scale_factor
	_pole(at, at + Vector3(0.11, h*0.8, 0.05), 0.28*scale_factor, WOOD)
	_paint_reflection(at + Vector3.UP*h*0.4, Vector3(0.28, h*0.8, 0)*scale_factor, WOOD)
	for branch in 8:
		var angle := float(branch) * 2.4
		var ring := sin(float(branch + 1) * PI / 10.0)
		var end := at + Vector3(cos(angle)*spread*ring, h*(0.48+branch*0.064), sin(angle)*spread*ring)
		_pole(at + Vector3.UP*h*0.31, end, 0.105*scale_factor, WOOD)
		var crown := spread * random.randf_range(0.82, 1.30)
		var tint: Color = LEAF[(branch + 1) % LEAF.size()]
		earth.box(end, Vector3(crown*1.4, crown*0.93, crown*1.2), tint)
		_paint_reflection(end, Vector3(crown*1.4, crown*0.93, 0), tint)
		earth.box(end + Vector3(crown*0.16, crown*0.41, -crown*0.1),
			Vector3(crown*0.96, crown*0.47, crown*0.92), tint.lightened(0.045))


func _farmhouse(at: Vector3, scale_factor: float) -> void:
	var brick := Color("#b29579")
	var roof := Color("#525651")
	earth.box(at + Vector3(0, 1.2, 0)*scale_factor, Vector3(4.6, 2.4, 3.2)*scale_factor, brick)
	_paint_reflection(at + Vector3.UP*1.2*scale_factor, Vector3(4.6, 2.4, 0)*scale_factor, brick)
	_paint_reflection(at + Vector3.UP*2.71*scale_factor, Vector3(5.1, 0.75, 0)*scale_factor, roof)
	for tier in 5:
		earth.box(at + Vector3(0, 2.45 + tier*0.16, 0)*scale_factor,
			Vector3(5.15, 0.19, 3.82 - tier*0.70)*scale_factor, roof.lightened(tier*0.017))
	for x: float in [-1.42, 1.35]:
		earth.box(at + Vector3(x, 1.32, 1.61)*scale_factor,
			Vector3(0.76, 0.95, 0.08)*scale_factor, Color("#525b58"))
		earth.box(at + Vector3(x, 0.85, 1.67)*scale_factor,
			Vector3(0.89, 0.10, 0.15)*scale_factor, Color("#a99f8e"))
		earth.box(at + Vector3(x, 1.32, 1.67)*scale_factor,
			Vector3(0.07, 0.88, 0.075)*scale_factor, Color("#aa9776"))
	earth.box(at + Vector3(-0.20, 0.83, 1.62)*scale_factor,
		Vector3(0.75, 1.66, 0.08)*scale_factor, Color("#71604f"))
	earth.box(at + Vector3(-0.20, 1.84, 1.76)*scale_factor,
		Vector3(1.22, 0.18, 0.58)*scale_factor, roof)


func _paint_reflection(center: Vector3, size: Vector3, tint: Color) -> void:
	# Flat cross-section of the actual opposite-bank crowns and rooflines. One small
	# texture lookup gives the water a view-dependent reflection on mobile.
	var scale_x := reflection_profile.get_width() / (2.0*HALF_LENGTH)
	var scale_y := reflection_profile.get_height() / 16.0
	var rect := Rect2i(floori((center.x - size.x*0.5 + HALF_LENGTH)*scale_x),
		floori((center.y - size.y*0.5)*scale_y), maxi(1, ceili(size.x*scale_x)), maxi(1, ceili(size.y*scale_y)))
	reflection_profile.fill_rect(rect, tint)


func _bridge() -> void:
	# An oblique three-arch stone crossing lets the river surface show beneath every span.
	var start := Vector3(24.5, 0, -1.0)
	var end := Vector3(12.8, 0, _far_z(12.8) - 1.6)
	var axis := (end - start).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	var basis := Basis.looking_at(axis, Vector3.UP)
	var span := start.distance_to(end)/3.0
	for arch in 3:
		for block in 20:
			var frac := (block + 0.5)/20.0
			var center := start + axis*span*(arch + frac)
			var soffit := 0.13 + 2.9*sin(frac*PI)
			var cap := 3.76 + 0.62*sin((arch + frac)*PI/3.0)
			earth.box(center + Vector3.UP*(cap + soffit)/2.0,
				Vector3(2.40, cap - soffit, span/20.0+0.02), STONE[(block/3 + arch) % 4], basis)
			earth.box(center + Vector3.UP*(cap + 0.07), Vector3(2.66, 0.15, span/20.0+0.035), STONE[3], basis)
			for bank_side: float in [-1.0, 1.0]:
				var facing := center + side * bank_side*1.25
				earth.box(facing + Vector3.UP*(soffit + 0.22), Vector3(0.16, 0.47, span/20.0-0.02), STONE[(block+2) % 4], basis)
				if block % 3 == 0:
					earth.box(facing + Vector3.UP*(cap+0.48), Vector3(0.19, 0.85, 0.21), STONE[3], basis)
				earth.box(facing + Vector3.UP*(cap+0.71), Vector3(0.16, 0.13, span/20.0+0.03), STONE[1], basis)
		var p := start + axis * span*arch
		earth.box(p + Vector3.UP*1.32, Vector3(3.25, 2.64, 1.43), STONE[1], basis)


func _near_shore() -> void:
	# Silt, wear marks and washed gravel soften the village side of the old flood wall.
	for patch in 225:
		var x := random.randf_range(-10.0, 14.0)
		var z := -1.17 + pow(random.randf(), 1.9)*2.97
		var width := random.randf_range(0.04, 0.34)
		var tint: Color = [Color("#47452d"), Color("#575038"), Color("#514e37"), Color("#685c3e")][patch%4]
		earth.box(Vector3(x, 0.012 + 0.002*(patch%5), z),
			Vector3(width, 0.019, width*random.randf_range(0.30, 0.72)), tint, Basis(Vector3.UP, random.randf_range(-0.52, 0.52)))
	for slab in 9:
		var left := -2.15 + slab*0.47
		var z := -0.88 + 0.12*sin(slab*2.2)
		earth.box(Vector3(left, 0.052, z), Vector3(0.43, 0.105, random.randf_range(0.58, 0.84)), STONE[slab%4],
			Basis(Vector3.UP, random.randf_range(-0.06, 0.06)))
	for i in 110:
		var x := random.randf_range(-30, 32)
		var z := _near_z(x)
		var step := random.randf_range(0.27, 0.88)
		earth.box(Vector3(x, 0.18, z-random.randf_range(0.04, 0.46)),
			Vector3(step, random.randf_range(0.14, 0.28), step*0.68), STONE[i%4], Basis(Vector3.UP, random.randf_range(-0.19, 0.19)))
	for x: float in [-19.0, -10.1, -4.8, 4.7, 6.0, 15.5, 19.5, 23.0]:
		for reed in 16:
			var foot := Vector3(x+random.randf_range(-0.74, 0.74), 0.11, _near_z(x)-random.randf_range(0.21, 1.44))
			var tip := foot + Vector3(random.randf_range(0.04, 0.24), random.randf_range(0.44, 1.30), random.randf_range(-0.13, 0.11))
			_pole(foot, tip, 0.031, Color("#9c9859"))
			_pole(foot.lerp(tip, 0.25), tip+Vector3(0.21, -0.16, 0.03), 0.049, LEAF[2])
			if reed % 3 == 0:
				earth.box(tip, Vector3(0.065, 0.19, 0.057), Color("#836344"))
	# Numberless depth gauge, mooring bollard and a boat hook at the working landing.
	var gauge := Vector3(3.87, 0.11, -2.74)
	earth.box(gauge+Vector3.UP*0.82, Vector3(0.12, 1.64, 0.10), Color("#dbcaab"))
	for mark in 8:
		earth.box(gauge+Vector3(-0.013, 0.17+mark*0.18, 0.055), Vector3(0.092, 0.065, 0.018),
			Color("#a1513f") if mark%2==0 else Color("#565e50"))
	for x: float in [-5.8, -3.66]:
		earth.box(Vector3(x, 0.52, -2.79), Vector3(0.21, 1.03, 0.22), WOOD)
		_pole(Vector3(x, 0.78, -2.79), Vector3(x+0.10, 0.46, -5.05), 0.029, Color("#a8966b"))
	earth.box(Vector3(1.86, 0.075, -0.50), Vector3(1.26, 0.15, 0.77), STONE[0], Basis(Vector3.UP, -0.09))
	earth.box(Vector3(1.84, 0.173, -0.54), Vector3(1.05, 0.12, 0.67), STONE[2], Basis(Vector3.UP, 0.06))
	earth.box(Vector3(1.66, 0.238, -0.49), Vector3(0.42, 0.014, 0.081), STONE[3], Basis(Vector3.UP, -0.11))


func _boat(at: Vector3, yaw: float, moored: bool) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var scale_factor := 0.91 if moored else 1.26
	var plank := Color("#795d44")
	for segment in 15:
		var x := (segment - 7)*0.30
		var end_amount := pow(absf(x)/2.1, 2.3)
		var half := 0.57 - 0.41 * end_amount
		var lift := 0.04 + 0.32 * end_amount
		var origin := at + basis*Vector3(x, lift, 0)*scale_factor
		earth.box(origin, Vector3(0.314, 0.14, 2.0*half)*scale_factor, plank, basis)
		for side: float in [-1.0, 1.0]:
			earth.box(origin + basis*Vector3(0, 0.17, side*half)*scale_factor,
				Vector3(0.32, 0.33, 0.085)*scale_factor, plank.lightened(0.12 if segment%3 else 0.06), basis)
			earth.box(origin + basis*Vector3(0, 0.31, side*half)*scale_factor,
				Vector3(0.32, 0.062, 0.11)*scale_factor, Color("#564e3c"), basis)
		if segment in [4, 8, 12]:
			earth.box(origin+Vector3.UP*0.25*scale_factor, Vector3(0.22, 0.09, 2.0*half)*scale_factor, Color("#a9865c"), basis)
	if moored:
		_pole(at+basis*Vector3(-1.35, 0.38, -0.22), at+basis*Vector3(1.90, 0.41, 0.36), 0.071, Color("#b29a78"))
	else:
		# The blue canvas awning and little red mooring pennant are visible from shore.
		for x: float in [-0.65, 0.72]:
			for z: float in [-0.48, 0.48]:
				_pole(at+basis*Vector3(x, 0.27, z), at+basis*Vector3(x, 1.41, z), 0.065, plank)
		for step in 5:
			var z := (step - 2)*0.31
			earth.box(at+basis*Vector3(0.03, 1.57-absf(z)*0.30, z), Vector3(1.91, 0.1, 0.33),
				Color("#567e84") if step%2 else Color("#62848b"), basis)
		_pole(at+basis*Vector3(-1.76, 0.23, 0.03), at+basis*Vector3(-1.76, 1.91, 0.03), 0.052, plank)
		earth.box(at+basis*Vector3(-1.53, 1.74, 0.03), Vector3(0.45, 0.23, 0.036), Color("#a34e3b"), basis)
		# A boatman watches his ferry line from the stern.
		earth.box(at+basis*Vector3(1.35, 0.63, 0.03), Vector3(0.36, 0.56, 0.30), Color("#566e68"), basis)
		earth.box(at+basis*Vector3(1.35, 1.02, 0.0), Vector3(0.24, 0.25, 0.23), Color("#af8a68"), basis)
		earth.box(at+basis*Vector3(1.35, 1.17, 0.0), Vector3(0.45, 0.06, 0.44), Color("#a89263"), basis)
		earth.box(at+basis*Vector3(1.35, 1.23, 0.0), Vector3(0.29, 0.10, 0.28), Color("#c2a56b"), basis)
		_pole(at+basis*Vector3(0.99, 1.16, 0.42), at+basis*Vector3(2.44, -0.03, 0.71), 0.07, plank)
