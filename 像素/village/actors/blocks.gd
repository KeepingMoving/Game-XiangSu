extends RefCounted
## One indexed surface per rigid part. Positions in metres, colours in sRGB.

var _points: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()


func block(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> void:
	var center := Vector3(x, y, z)
	var side := Vector3(w * 0.5, 0, 0)
	var up := Vector3(0, h * 0.5, 0)
	var back := Vector3(0, 0, d * 0.5)
	_face(center + up, back, side, tint)
	_face(center - up, side, back, tint.darkened(0.14))
	_face(center + side, up, back, tint)
	_face(center - side, back, up, tint)
	_face(center + back, side, up, tint)
	_face(center - back, up, side, tint)


func _face(p: Vector3, u: Vector3, v: Vector3, color: Color) -> void:
	quad(p - u - v, p + u - v, p + u + v, p - u + v, color)


## Supply the corners in positive cross-product order for the outward normal.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var i: int = _points.size()
	var normal: Vector3 = (b - a).cross(d - a).normalized()
	for point: Vector3 in [a, b, c, d]:
		_points.append(point)
		_normals.append(normal)
		_colors.append(color)
	_indices.append_array(PackedInt32Array([i, i + 2, i + 1, i, i + 3, i + 2]))


func build(parent: Node3D, part: StringName, metallic: bool = false) -> MeshInstance3D:
	var surface := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.32 if metallic else 0.88
	material.metallic = 0.37 if metallic else 0.0
	surface.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.name = part
	instance.mesh = surface
	parent.add_child(instance)
	return instance
