extends Node3D
## Collects colored cuboids into one browser-friendly instanced draw.

var _transforms: Array[Transform3D] = []
var _colors: Array[Color] = []


func box(center: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw).scaled_local(size)
	_transforms.append(Transform3D(basis, center))
	_colors.append(color)


func bake(unshaded: bool = false) -> void:
	if _transforms.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.94
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = cube
	multimesh.instance_count = _transforms.size()
	for i in _transforms.size():
		multimesh.set_instance_transform(i, _transforms[i])
		multimesh.set_instance_color(i, _colors[i])
	var renderer := MultiMeshInstance3D.new()
	renderer.multimesh = multimesh
	add_child(renderer)
	_transforms.clear()
	_colors.clear()
