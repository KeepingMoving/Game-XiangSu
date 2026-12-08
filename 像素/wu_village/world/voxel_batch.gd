extends RefCounted

const FACES := [[4, 7, 6, 5], [0, 1, 2, 3], [0, 3, 7, 4], [1, 5, 6, 2], [3, 2, 6, 7], [0, 4, 5, 1]]
const NORMALS := [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]
const CORNERS := [
	Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
	Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1),
]
const TRIANGLES := [0, 1, 2, 0, 2, 3]
const SHADE := [1.0, 0.91, 0.94, 0.97, 1.045, 0.78]

var _surface := SurfaceTool.new()
var _count := 0


func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func box(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var half := size * 0.5
	for face: int in FACES.size():
		var normal: Vector3 = basis * NORMALS[face]
		var shade: float = SHADE[face]
		var tint := Color(color.r * shade, color.g * shade, color.b * shade)
		for vertex: int in TRIANGLES:
			_surface.set_normal(normal)
			_surface.set_color(tint)
			_surface.add_vertex(center + basis * (half * CORNERS[FACES[face][vertex]]))
	_count += 1


func attach(parent: Node3D, material: Material) -> MeshInstance3D:
	assert(_count > 0)
	var mesh := MeshInstance3D.new()
	_surface.index()
	mesh.mesh = _surface.commit()
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


static func palette_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.92
	return material
