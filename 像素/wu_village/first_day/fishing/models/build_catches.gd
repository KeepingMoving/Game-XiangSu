extends SceneTree
## Godot --headless --path 像素 --script res://wu_village/first_day/fishing/models/build_catches.gd
## Original metre-scale voxel silhouettes, baked once for the two production targets.

const Voxels := preload("res://wu_village/world/voxel_batch.gd")
const DIR := "res://wu_village/first_day/fishing/models/"
var material := Voxels.palette_material()
var failed := false


func _initialize() -> void:
	_fish(false)
	_fish(true)
	_jelly()
	_snail()
	_crab()
	_creel()
	quit(1 if failed else 0)


func _save(batch: Voxels, label: String) -> void:
	var root_node := Node3D.new()
	var section := batch.attach(root_node, material)
	var mesh := section.mesh as ArrayMesh
	mesh.resource_name = label
	mesh.surface_set_material(0, material)
	var err := ResourceSaver.save(mesh, DIR + label + ".res", ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		failed = true
		push_error("Cannot bake %s: %s" % [label, error_string(err)])
	root_node.free()


func _rod(batch: Voxels, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var axis := b - a
	var up := Vector3.RIGHT if absf(axis.normalized().y) > 0.98 else Vector3.UP
	batch.box(a.lerp(b, 0.5), Vector3(width, width, axis.length()), tint, Basis.looking_at(axis, up))


func _fish(cat: bool) -> void:
	var batch := Voxels.new()
	var back := Color("#42574c") if cat else Color("#767f57")
	var flank := Color("#798775") if cat else Color("#c3ad78")
	var belly := Color("#c4c7aa") if cat else Color("#e6d9ad")
	var fin := Color("#556653") if cat else Color("#ad7850")
	var step_x := 0.069 if cat else 0.054
	for i in range(-7, 8):
		var x := i * step_x
		var radius := sqrt(maxf(0.04, 1.0 - pow(i / 7.9, 2)))
		var head := smoothstep(0.0, 1.0, i / 7.0)
		var depth := (0.115 + head * 0.13 if cat else 0.135) * radius
		var height := (0.12 if cat else 0.206) * radius
		for row in range(-2, 3):
			var width := 2.0 * depth * sqrt(1.0 - pow(row / 2.55, 2))
			var tint := belly if row < -1 else (back if row > 0 else flank)
			batch.box(Vector3(x, row * height * 0.40, 0), Vector3(step_x * 1.02, height * 0.42, width), tint)
			if not cat and absi(i) < 5 and absi(row) < 2 and (i + row) % 2 == 0:
				for side: float in [-1, 1]:
					batch.box(Vector3(x, row * height * 0.4, side * width * 0.5),
							Vector3(step_x * 0.57, 0.021, 0.008), belly)
	for side: float in [-1, 1]:
		var eye := Vector3(5.25 * step_x, 0.039, side * (0.135 if cat else 0.102))
		batch.box(eye, Vector3(0.065, 0.064, 0.028), Color("#e4dbb3"))
		batch.box(eye + Vector3(0.005, 0.001, side * 0.015), Vector3(0.036, 0.039, 0.015), Color("#262d28"))
		_rod(batch, Vector3(0.08, -0.035, side * 0.095), Vector3(-0.02, -0.102, side * 0.23), 0.045, fin)
		for feather in 4:
			var y := side * (0.024 + 0.027 * feather)
			_rod(batch, Vector3(-7.1 * step_x, 0, 0), Vector3(-9.6 * step_x, y, 0.007), 0.031, fin)
		if cat:
			for w in 3:
				var root_at := Vector3(6.5 * step_x, -0.009 - w * 0.021, side * (0.09 - w * 0.012))
				var mid := root_at + Vector3(0.082, -0.015, side * (0.085 + w * 0.018))
				_rod(batch, root_at, mid, 0.016, belly)
				_rod(batch, mid, mid + Vector3(-0.14 + w * 0.055, -0.10 - w * 0.02, side * 0.085), 0.014, belly)
	for i in range(-3, 3):
		batch.box(Vector3(i * step_x, 0.135 if cat else 0.205, 0),
				Vector3(step_x, 0.05 + i * 0.009, 0.026), fin)
	_save(batch, "river_catfish" if cat else "river_crucian")


func _jelly() -> void:
	var batch := Voxels.new()
	var shades := [Color("#cf5348"), Color("#f78648"), Color("#ffb64d"), Color("#ffdf82")]
	for layer in 6:
		var radius := 0.33 * sqrt(1.0 - pow(layer / 5.8, 2))
		for row in range(-4, 5):
			var width := radius * sqrt(1.0 - pow(row / 4.65, 2))
			batch.box(Vector3(0, 0.025 + layer * 0.054, row * radius * 0.217),
					Vector3(width * 2.0, 0.055, radius * 0.224), shades[mini(3, layer / 2 + absi(row) % 2)])
	for i in 9:
		var theta := TAU * i / 9
		var toe := Vector3(cos(theta), 0, sin(theta)) * 0.27
		var bend := toe * 0.84 + Vector3(0.04, -0.16, 0)
		var tail := bend + Vector3(-0.054, -0.16 - (i % 3) * 0.048, 0)
		_rod(batch, toe, bend, 0.05, shades[0])
		_rod(batch, bend, tail, 0.032, shades[1])
		batch.box(tail, Vector3(0.052, 0.068, 0.052), shades[3])
	_save(batch, "lantern_jelly")


func _snail() -> void:
	var batch := Voxels.new()
	batch.box(Vector3(0.04, -0.17, 0.02), Vector3(0.75, 0.13, 0.29), Color("#71928a"))
	batch.box(Vector3(0.34, -0.10, 0.03), Vector3(0.18, 0.17, 0.25), Color("#a1b7a5"))
	for i in 64:
		var t := i / 63.0
		var theta := -0.9 + t * TAU * 2.15
		var radius := lerpf(0.025, 0.27, t)
		var at := Vector3(-0.02 + cos(theta) * radius, 0.09 + sin(theta) * radius, 0.055 - t * 0.04)
		var tint := Color("#67a9ac").lerp(Color("#345b70"), t)
		batch.box(at, Vector3(0.08, 0.085, 0.31 - t * 0.1), tint)
		batch.box(at + Vector3(0, 0, 0.16 - t * 0.05), Vector3(0.045, 0.033, 0.017),
				Color("#c5bd81") if i % 8 < 2 else Color("#87cfc0"))
	for side: float in [-1, 1]:
		var tip := Vector3(0.49, 0.064, side * 0.115)
		_rod(batch, Vector3(0.37, -0.045, side * 0.064), tip, 0.029, Color("#94b4a1"))
		batch.box(tip, Vector3.ONE * 0.048, Color("#344b43"))
	_save(batch, "echo_snail")


func _crab() -> void:
	var body := Voxels.new()
	body.box(Vector3.ZERO, Vector3(0.39, 0.14, 0.31), Color("#9c4935"))
	for side: float in [-1, 1]:
		for leg in 4:
			var z := (leg - 1.5) * 0.078
			var knee := Vector3(side * (0.32 + sin(leg) * 0.035), -0.045, z * 1.65)
			_rod(body, Vector3(0.15 * side, 0.01, z), knee, 0.042, Color("#c86c45"))
			_rod(body, knee, knee + Vector3(0.075 * side, -0.12, 0.025), 0.031, Color("#9c4935"))
		var pincer := Vector3(side * 0.29, 0.07, 0.23)
		_rod(body, Vector3(side * 0.15, 0.012, 0.10), pincer, 0.061, Color("#bb6341"))
		body.box(pincer, Vector3(0.12, 0.077, 0.11), Color("#de8458"))
		body.box(pincer + Vector3(0.036 * side, 0.012, 0.064), Vector3(0.034, 0.043, 0.095), Color("#eed097"))
		body.box(Vector3(side * 0.12, 0.096, 0.13), Vector3.ONE * 0.06, Color("#292d28"))
	_save(body, "parasol_crab")
	var top := Voxels.new()
	for x in range(-4, 5):
		for z in range(-4, 5):
			var dist := Vector2(x, z).length()
			if dist > 4.65:
				continue
			var y := 0.23 - dist * 0.033
			var strip := Color("#db905c") if (absi(x) == absi(z) or x == 0 or z == 0) else Color("#dfb470")
			top.box(Vector3(x * 0.086, y, z * 0.086), Vector3(0.089, 0.032, 0.089), strip)
	top.box(Vector3(0, 0.058, 0), Vector3(0.034, 0.41, 0.034), Color("#7b563b"))
	top.box(Vector3(0, 0.263, 0), Vector3(0.061, 0.043, 0.061), Color("#955143"))
	_save(top, "crab_parasol")


func _creel() -> void:
	var batch := Voxels.new()
	for wall in 8:
		var theta := TAU * wall / 8.0
		var basis := Basis(Vector3.UP, -theta)
		var radial := Vector3(cos(theta), 0, sin(theta))
		for row in 5:
			var rad := 0.33 + sin(PI * row / 4.0) * 0.039
			var shade := Color("#b48c56") if (row + wall) % 2 == 0 else Color("#805f3f")
			batch.box(radial * rad + Vector3.UP * (0.07 + row * 0.075),
					Vector3(0.051, 0.086, rad * 0.85), shade, basis)
		batch.box(radial * 0.385 + Vector3.UP * 0.24, Vector3(0.031, 0.41, 0.037), Color("#dbc18e"), basis)
	batch.box(Vector3.UP * 0.27, Vector3(0.49, 0.04, 0.49), Color("#517972"))
	_save(batch, "river_creel")
