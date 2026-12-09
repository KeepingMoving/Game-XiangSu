extends SceneTree
## Rebuild with Godot --headless --path 像素 --script res://wu_village/first_day/fishing/models/build_pond_models.gd
## Original metre-scale voxel models. Static colour batches stay editable and load without runtime generation.

const Voxels := preload("res://wu_village/world/voxel_batch.gd")
const DIR := "res://wu_village/first_day/fishing/models/"
var _material := Voxels.palette_material()
var _failed := false


func _initialize() -> void:
	_pond()
	_equipment()
	_fisher()
	_moon()
	_ray()
	_tackle()
	quit(1 if _failed else 0)


func _save(batch: Voxels, label: String) -> void:
	var root_node := Node3D.new()
	var section := batch.attach(root_node, _material)
	var mesh := section.mesh as ArrayMesh
	mesh.resource_name = label
	mesh.surface_set_material(0, _material)
	var error := ResourceSaver.save(mesh, DIR + label + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("Could not write %s: %s" % [label, error_string(error)])
		_failed = true
	root_node.free()


func _twig(batch: Voxels, start: Vector3, finish: Vector3, thickness: float, color: Color) -> void:
	var span := finish - start
	var up := Vector3.RIGHT if absf(span.normalized().y) > 0.98 else Vector3.UP
	batch.box((start + finish) * 0.5, Vector3(thickness, thickness, span.length()),
		color, Basis.looking_at(span, up))


func _pond() -> void:
	var land := Voxels.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3402
	var water := [Color("#648e85"), Color("#508078"), Color("#457674"), Color("#3c686d")]
	var soil := [Color("#847c59"), Color("#9b8c68"), Color("#73724f"), Color("#908462")]
	var rock := [Color("#9e9983"), Color("#878671"), Color("#bab49d"), Color("#979d8e")]
	var widths := [1.92, 2.56, 2.92, 3.05, 2.96, 2.88, 2.74, 2.58, 2.18, 1.44]
	for row in widths.size():
		var half_width: float = widths[row]
		var z := -0.88 - row * 0.55
		land.box(Vector3(0, 0.037, z), Vector3(half_width * 2, 0.070, 0.56), water[mini(row, 3)])
		for side: float in [-1.0, 1.0]:
			var side_x := side * (half_width + 0.12)
			land.box(Vector3(side_x, 0.04, z), Vector3(0.34, 0.14, 0.60), soil[row % 4])
			land.box(Vector3(side_x, 0.126, z - 0.07), Vector3(0.28, 0.052, 0.37), rock[row % 4])
		for glint in 5:
			var x := rng.randf_range(-half_width + 0.28, half_width - 0.28)
			var tint: Color = water[mini(row, 3)]
			tint = tint.lightened(rng.randf_range(0.04, 0.18))
			land.box(Vector3(x, 0.077, z + rng.randf_range(-0.19, 0.19)),
				Vector3(rng.randf_range(0.12, 0.65), 0.010, 0.035), tint)
	for stone in 13:
		var x := (stone - 6) * 0.43
		var z := -0.59 + absf(x) * -0.06
		land.box(Vector3(x, 0.052, z), Vector3(0.48, 0.13, 0.43), rock[stone % 4],
			Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)))
	land.box(Vector3(1.85, 0.115, -0.55), Vector3(1.26, 0.23, 0.86), Color("#afb3a1"))
	land.box(Vector3(1.74, 0.239, -0.36), Vector3(0.67, 0.021, 0.063), Color("#d4ceb7"))
	for clump in 12:
		var center := Vector3(-1.86 - rng.randf() * 0.7, 0.07, -1.58 - rng.randf() * 2.5)
		for stem in 5:
			var foot := center + Vector3(rng.randf_range(-0.18, 0.18), 0, rng.randf_range(-0.16, 0.16))
			var tip := foot + Vector3(rng.randf_range(-0.14, 0.15), rng.randf_range(0.40, 0.95), 0.06)
			_twig(land, foot, tip, 0.025, Color("#929451"))
			_twig(land, foot.lerp(tip, 0.35), tip + Vector3(0.18, -0.16, 0.08),
				0.048, Color("#788747"))
			if stem % 3 == 0:
				land.box(tip, Vector3(0.055, 0.18, 0.055), Color("#805b38"))
	for lily in 10:
		var p := Vector3(rng.randf_range(-2.1, -0.28), 0.091, rng.randf_range(-5.1, -3.7))
		land.box(p, Vector3(0.24, 0.015, 0.12), Color("#82975e"))
		land.box(p + Vector3(0.048, 0, 0.08), Vector3(0.14, 0.015, 0.09), Color("#96a371"))
	_save(land, "pond_bank")


func _equipment() -> void:
	var kit := Voxels.new()
	# Blue enamel bait pail, wire handle, and the palm-sized crucian painted on its south face.
	var bucket := Vector3(-2.05, 0.0, 0.60)
	kit.box(bucket + Vector3.UP * 0.065, Vector3(0.43, 0.13, 0.40), Color("#497976"))
	for side: float in [-1.0, 1.0]:
		kit.box(bucket + Vector3(side * 0.23, 0.24, 0), Vector3(0.055, 0.40, 0.44), Color("#62958c"))
		kit.box(bucket + Vector3(0, 0.24, side * 0.20), Vector3(0.50, 0.40, 0.045), Color("#79a59a"))
		kit.box(bucket + Vector3(0, 0.448, side * 0.20), Vector3(0.52, 0.032, 0.05), Color("#c5c6a3"))
		_twig(kit, bucket + Vector3(side * 0.236, 0.37, 0),
			bucket + Vector3(side * 0.17, 0.63, 0), 0.024, Color("#55584d"))
	kit.box(bucket + Vector3.UP * 0.63, Vector3(0.35, 0.026, 0.027), Color("#625e50"))
	kit.box(bucket + Vector3(0.022, 0.24, 0.230), Vector3(0.205, 0.091, 0.014), Color("#e1d4a9"))
	kit.box(bucket + Vector3(-0.105, 0.24, 0.230), Vector3(0.056, 0.080, 0.015),
		Color("#dfcf9d"), Basis(Vector3.BACK, 0.65))
	kit.box(bucket + Vector3(0.076, 0.253, 0.239), Vector3(0.022, 0.021, 0.011), Color("#393f37"))
	var pan := Vector3(-1.67, 0.075, 1.13)
	kit.box(pan, Vector3(0.31, 0.044, 0.35), Color("#444541"))
	kit.box(pan + Vector3(0.23, 0.035, 0), Vector3(0.28, 0.055, 0.058), Color("#82684a"))
	for side: float in [-1.0, 1.0]:
		kit.box(pan + Vector3(side * 0.16, 0.038, 0), Vector3(0.032, 0.075, 0.29), Color("#5d5b50"))
		kit.box(pan + Vector3(0, 0.038, side * 0.16), Vector3(0.28, 0.078, 0.034), Color("#555650"))
	# Ash stool and a folded cotton cloth. The wooden peg beside the edge supports the spare net.
	for x: float in [-0.16, 0.16]:
		for z: float in [-0.12, 0.12]:
			kit.box(Vector3(-2.54 + x, 0.19, 0.16 + z), Vector3(0.067, 0.38, 0.068), Color("#856749"))
	kit.box(Vector3(-2.54, 0.40, 0.16), Vector3(0.43, 0.09, 0.35), Color("#ad895c"))
	kit.box(Vector3(-2.50, 0.461, 0.17), Vector3(0.28, 0.035, 0.22), Color("#728d90"))
	_save(kit, "fishing_kit")


func _fisher() -> void:
	var man := Voxels.new()
	var coat := Color("#526b6e")
	var skin := Color("#c89069")
	var hair := Color("#45423a")
	for side: float in [-1.0, 1.0]:
		man.box(Vector3(side * 0.116, 0.51, 0.03), Vector3(0.195, 0.72, 0.224), Color("#505449"))
		man.box(Vector3(side * 0.116, 0.158, 0), Vector3(0.208, 0.24, 0.25), Color("#5e6258"))
		man.box(Vector3(side * 0.116, 0.082, -0.046), Vector3(0.217, 0.15, 0.34), Color("#343c36"))
		man.box(Vector3(side * 0.116, 0.034, -0.05), Vector3(0.223, 0.059, 0.35), Color("#706a59"))
		man.box(Vector3(side * 0.28, 1.108, -0.02), Vector3(0.17, 0.30, 0.19), coat)
		man.box(Vector3(side * 0.27, 0.983, -0.034), Vector3(0.18, 0.094, 0.205), Color("#a9a599"))
		man.box(Vector3(side * 0.265, 0.91, -0.092), Vector3(0.134, 0.16, 0.16), skin)
	man.box(Vector3(0, 1.075, 0.022), Vector3(0.465, 0.47, 0.30), coat)
	man.box(Vector3(0, 0.862, 0), Vector3(0.43, 0.08, 0.30), Color("#415552"))
	man.box(Vector3(0, 1.19, -0.145), Vector3(0.106, 0.18, 0.028), Color("#b2ad91"))
	for row in 4:
		man.box(Vector3(0.016, 1.23 - row * 0.090, -0.154), Vector3(0.021, 0.020, 0.02), Color("#c0b496"))
	man.box(Vector3(-0.131, 1.148, -0.144), Vector3(0.107, 0.13, 0.037), Color("#687d79"))
	man.box(Vector3(0, 1.322, -0.01), Vector3(0.145, 0.13, 0.16), skin)
	man.box(Vector3(0, 1.514, 0), Vector3(0.336, 0.335, 0.31), skin)
	man.box(Vector3(0, 1.50, -0.166), Vector3(0.06, 0.067, 0.072), Color("#be805d"))
	man.box(Vector3(0.02, 1.434, -0.158), Vector3(0.072, 0.018, 0.018), Color("#965f4c"))
	for side: float in [-1.0, 1.0]:
		man.box(Vector3(side * 0.169, 1.49, 0.01), Vector3(0.053, 0.09, 0.073), skin)
		man.box(Vector3(side * 0.08, 1.553, -0.157), Vector3(0.055, 0.027, 0.021), hair)
		man.box(Vector3(side * 0.144, 1.56, 0.052), Vector3(0.057, 0.16, 0.20), Color("#73716a"))
	man.box(Vector3(0, 1.67, 0.01), Vector3(0.40, 0.135, 0.36), Color("#77847b"))
	man.box(Vector3(0, 1.634, -0.131), Vector3(0.45, 0.044, 0.255), Color("#667970"))
	man.box(Vector3(0.008, 1.744, 0.029), Vector3(0.31, 0.042, 0.27), Color("#91988b"))
	_save(man, "wu_jianguo")


func _moon() -> void:
	var reflection := Voxels.new()
	var widths := [0.35, 0.67, 0.99, 1.19, 1.32, 1.20, 1.0, 0.68, 0.39]
	for i in widths.size():
		var z := (i - 4) * 0.17
		var w: float = widths[i]
		reflection.box(Vector3(0, 0, z), Vector3(w, 0.028, 0.18), Color("#394d69"))
		reflection.box(Vector3(w * 0.44, 0.022, z), Vector3(w * 0.14 + 0.035, 0.025, 0.16),
			Color("#ebeac5") if i % 3 else Color("#cedecb"))
	for star in [Vector2(-0.32, 0.2), Vector2(0.08, -0.38), Vector2(-0.19, -0.16)]:
		reflection.box(Vector3(star.x, 0.022, star.y), Vector3(0.065, 0.026, 0.035), Color("#e4d4a7"))
	_save(reflection, "moon_reflection")


func _ray() -> void:
	var fin := Voxels.new()
	var widths := [0.32, 0.72, 1.20, 1.83, 2.30, 2.58, 2.22, 1.72, 1.16, 0.74, 0.40]
	for row in widths.size():
		var z := (row - 5) * 0.128
		var span: float = widths[row]
		fin.box(Vector3(0, 0.013, z), Vector3(span, 0.07, 0.129), Color("#a0b5ae"))
		fin.box(Vector3(0, 0.047, z), Vector3(span * 0.78, 0.067, 0.13), Color("#789a9a"))
		fin.box(Vector3(0, 0.086, z), Vector3(span * 0.28, 0.08, 0.131), Color("#607d82"))
		for side: float in [-1.0, 1.0]:
			if row in [3, 5, 7]:
				fin.box(Vector3(span * 0.31 * side, 0.093, z), Vector3(0.097, 0.018, 0.062), Color("#d5d8b9"))
	fin.box(Vector3(0, 0.051, 1.03), Vector3(0.115, 0.075, 0.86), Color("#607679"))
	for side: float in [-1.0, 1.0]:
		_twig(fin, Vector3(0, 0.055, 1.40), Vector3(side * 0.20, 0.082, 1.67),
			0.052, Color("#8ea59d"))
		fin.box(Vector3(side * 0.12, 0.102, -0.46), Vector3(0.066, 0.052, 0.09), Color("#314b50"))
	_save(fin, "shadow_ray")


func _tackle() -> void:
	var shoe := Voxels.new()
	shoe.box(Vector3(0, 0.045, 0), Vector3(0.20, 0.080, 0.39), Color("#373d3a"))
	shoe.box(Vector3(0, 0.092, 0), Vector3(0.182, 0.027, 0.35), Color("#62675e"))
	for side: float in [-1.0, 1.0]:
		shoe.box(Vector3(side * 0.084, 0.129, -0.065), Vector3(0.03, 0.084, 0.088), Color("#413f3b"))
	shoe.box(Vector3(0, 0.171, -0.065), Vector3(0.19, 0.030, 0.085), Color("#65665d"))
	_save(shoe, "rubber_sandal")
	var bobber := Voxels.new()
	bobber.box(Vector3(0, 0.082, 0), Vector3(0.083, 0.194, 0.083), Color("#eee2b8"))
	bobber.box(Vector3(0, 0.210, 0), Vector3(0.046, 0.154, 0.046), Color("#be5036"))
	bobber.box(Vector3(0, 0.269, 0), Vector3(0.049, 0.033, 0.049), Color("#fff1b6"))
	bobber.box(Vector3(0, 0.030, 0), Vector3(0.087, 0.046, 0.087), Color("#373d3e"))
	_save(bobber, "cork_float")
	var net := Voxels.new()
	_twig(net, Vector3(0, 0.39, 0.60), Vector3(0, 0.11, -0.06), 0.045, Color("#b48c54"))
	for step in 10:
		var angle := step * TAU / 10.0
		var next := (step + 1) * TAU / 10.0
		var a := Vector3(sin(angle) * 0.25, 0.10, -0.35 + cos(angle) * 0.28)
		var b := Vector3(sin(next) * 0.25, 0.10, -0.35 + cos(next) * 0.28)
		_twig(net, a, b, 0.025, Color("#ae9c74"))
		_twig(net, a, Vector3(0.029, -0.05, -0.35), 0.015, Color("#83988c"))
	_save(net, "landing_net")
