extends RefCounted

## Shared unit-cube geometry for the moving actors' articulated parts.
static var _cube: BoxMesh


static func paint(tint: String, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = 0.92
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = Color(tint)
		material.emission_energy_multiplier = glow
	return material


static func box(parent: Node3D, at: Vector3, size: Vector3, coat: Material) -> MeshInstance3D:
	if _cube == null:
		_cube = BoxMesh.new()
	var part := MeshInstance3D.new()
	part.mesh = _cube
	part.material_override = coat
	part.position = at
	part.scale = size
	parent.add_child(part)
	return part


static func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot
