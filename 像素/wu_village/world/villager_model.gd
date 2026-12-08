extends Node3D

const Voxels = preload("res://wu_village/world/voxel_batch.gd")
const SKIN := Color("#bf805b")
const SKIN_LIGHT := Color("#d5986d")
const HAIR := Color("#322722")
const PANTS := Color("#413d36")
const SHOE := Color("#302d28")

var material: StandardMaterial3D
var carried: Node3D
var _water: MeshInstance3D
var _energy: MeshInstance3D
var _drinking := 0.0
var _limbs: Array[Node3D] = []
var _animation := 0.0


func bind_player_rig(parts: Array[Node3D]) -> void:
	assert(parts.size() == 7)
	_limbs.assign(parts.slice(0, 4))
	carried = parts[4]
	_water = parts[5] as MeshInstance3D
	_energy = parts[6] as MeshInstance3D
	assert(_water and _energy)


func build(role: StringName) -> void:
	material = Voxels.palette_material()
	var shirt := Color("#c0ac8d")
	var hair := Color("#c6bfb3") if role == &"ancestor" else HAIR
	var pants := Color("#3c3b3c") if role == &"ancestor" else PANTS
	match role:
		&"ancestor": shirt = Color("#525e72")
		&"farmer": shirt = Color("#948776")
		&"director": shirt = Color("#b1b5a4")
		&"shopkeeper": shirt = Color("#a99d83")
	var torso := Voxels.new()
	torso.box(Vector3(0, 1.08, 0), Vector3(0.43, 0.43, 0.28), shirt)
	torso.box(Vector3(0, 0.87, 0), Vector3(0.38, 0.14, 0.26), pants)
	torso.box(Vector3(0, 1.32, 0), Vector3(0.14, 0.11, 0.15), SKIN)
	torso.box(Vector3(0, 1.52, 0), Vector3(0.34, 0.32, 0.31), SKIN_LIGHT)
	torso.box(Vector3(0, 1.65, 0.035), Vector3(0.38, 0.13, 0.34), hair)
	torso.box(Vector3(-0.14, 1.56, 0.074), Vector3(0.10, 0.16, 0.28), hair)
	torso.box(Vector3(0.13, 1.57, 0.105), Vector3(0.10, 0.15, 0.20), hair)
	torso.box(Vector3(0, 1.54, 0.138), Vector3(0.31, 0.19, 0.08), hair)
	for side: float in [-1.0, 1.0]:
		torso.box(Vector3(0.168 * side, 1.49, -0.008), Vector3(0.045, 0.085, 0.07), SKIN)
		torso.box(Vector3(0.083 * side, 1.53, -0.158), Vector3(0.046, 0.039, 0.015), HAIR)
	torso.box(Vector3(0, 1.475, -0.165), Vector3(0.053, 0.062, 0.051), SKIN)
	torso.box(Vector3(0.014, 1.424, -0.157), Vector3(0.064, 0.016, 0.018), Color("#79493b"))
	match role:
		&"ancestor":
			torso.box(Vector3(0, 1.091, -0.155), Vector3(0.042, 0.34, 0.040), Color("#3e4756"))
			torso.box(Vector3(0, 1.26, -0.147), Vector3(0.19, 0.056, 0.043), Color("#717885"))
			torso.box(Vector3(0, 1.435, -0.168), Vector3(0.17, 0.027, 0.041), hair)
			torso.box(Vector3(0, 1.366, -0.15), Vector3(0.09, 0.10, 0.057), hair)
			for side: float in [-1.0, 1.0]:
				torso.box(Vector3(side * 0.086, 1.571, -0.163), Vector3(0.071, 0.021, 0.027), hair)
		&"player":
			var strap_color := Color("#56563b")
			torso.box(Vector3(0.01, 1.06, 0.153), Vector3(0.064, 0.50, 0.038), strap_color,
				Basis(Vector3.BACK, -0.65))
			torso.box(Vector3(0.01, 1.06, -0.153), Vector3(0.057, 0.485, 0.038), strap_color,
				Basis(Vector3.BACK, -0.65))
			torso.box(Vector3(-0.177, 0.87, 0.134), Vector3(0.29, 0.27, 0.23), Color("#666348"))
			torso.box(Vector3(-0.177, 0.965, 0.194), Vector3(0.28, 0.105, 0.16), Color("#817351"))
			torso.box(Vector3(-0.174, 0.885, 0.257), Vector3(0.039, 0.048, 0.018), Color("#b49c60"))
		&"farmer":
			torso.box(Vector3(0, 1.68, 0), Vector3(0.61, 0.072, 0.53), Color("#a7763e"))
			torso.box(Vector3(0, 1.738, 0.015), Vector3(0.43, 0.087, 0.36), Color("#c39453"))
			torso.box(Vector3(0, 1.799, 0.03), Vector3(0.32, 0.048, 0.27), Color("#d5a967"))
		&"director":
			torso.box(Vector3(0.10, 1.18, -0.153), Vector3(0.085, 0.05, 0.027), Color("#a14338"))
		&"shopkeeper":
			torso.box(Vector3(0, 1.01, -0.147), Vector3(0.35, 0.39, 0.052), Color("#8c4839"))
			torso.box(Vector3(0, 1.55, 0.205), Vector3(0.17, 0.16, 0.16), HAIR)
	torso.attach(self, material)
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(Vector3(side * 0.264, 1.24, 0.0))
		var arm_mesh := Voxels.new()
		arm_mesh.box(Vector3(0, -0.135, 0), Vector3(0.132, 0.29 if role == &"player" else 0.20, 0.15), shirt)
		arm_mesh.box(Vector3(0, -0.318, -0.007), Vector3(0.121, 0.15 if role == &"player" else 0.24, 0.132), SKIN)
		arm_mesh.attach(arm, material)
		var leg := _pivot(Vector3(side * 0.107, 0.83, 0.0))
		var leg_mesh := Voxels.new()
		leg_mesh.box(Vector3(0, -0.345, 0), Vector3(0.182, 0.69, 0.228), pants)
		leg_mesh.box(Vector3(0, -0.745, -0.044), Vector3(0.194, 0.16, 0.307), SHOE)
		leg_mesh.box(Vector3(0, -0.803, -0.044), Vector3(0.196, 0.052, 0.312), Color("#726657"))
		leg_mesh.attach(leg, material)
	if role == &"player":
		carried = Node3D.new()
		carried.position = Vector3(0.024, -0.34, -0.14)
		_limbs[2].add_child(carried)
		var cane := Voxels.new()
		cane.box(Vector3(0.025, -0.024, -0.18), Vector3(0.071, 0.071, 0.86), Color("#788348"),
			Basis(Vector3.RIGHT, -0.28))
		for index in 4:
			cane.box(Vector3(0.025, -0.02 + index * 0.056, -0.45 + index * 0.19),
				Vector3(0.075, 0.075, 0.027), Color("#b9aa63"))
		cane.attach(carried, material)
		carried.hide()
		_water = _bottle(Color("#96b5a9"), Color("#5f8290"))
		_energy = _bottle(Color("#d2a454"), Color("#8a563b"))


func _bottle(tint: Color, cap: Color) -> MeshInstance3D:
	var vox := Voxels.new()
	vox.box(Vector3(0.02, -0.35, -0.13), Vector3(0.064, 0.13, 0.066), tint)
	vox.box(Vector3(0.02, -0.425, -0.13), Vector3(0.050, 0.039, 0.055), cap)
	var mesh := vox.attach(_limbs[0], material)
	mesh.hide()
	return mesh


func play_drink(energy: bool) -> void:
	if _water:
		_drinking = 0.72
		_water.visible = not energy
		_energy.visible = energy


func _pivot(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	_limbs.append(pivot)
	return pivot


func animate(delta: float, speed: float, airborne := false) -> void:
	_animation += delta * (5.8 + speed * 0.95)
	_drinking = maxf(0.0, _drinking - delta)
	if _water and _drinking <= 0.0:
		_water.hide()
		_energy.hide()
	var swing := sin(_animation) * minf(speed * 0.105, 0.67)
	if airborne:
		_limbs[0].rotation.x = -0.21
		_limbs[1].rotation.x = 0.38
		_limbs[2].rotation.x = -0.32
		_limbs[3].rotation.x = -0.32
		return
	_limbs[0].rotation.x = swing * 0.85
	if _drinking > 0.0:
		var lift := minf(smoothstep(0.05, 0.22, _drinking), 1.0 - smoothstep(0.58, 0.72, _drinking))
		_limbs[0].rotation.x = lerpf(_limbs[0].rotation.x, 1.93, lift)
		_limbs[0].rotation.z = lift * 0.34
	else:
		_limbs[0].rotation.z = 0.0
	_limbs[1].rotation.x = -swing
	_limbs[2].rotation.x = -0.68 if carried and carried.visible else -swing * 0.85
	_limbs[3].rotation.x = swing
