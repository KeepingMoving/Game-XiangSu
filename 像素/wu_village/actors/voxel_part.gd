extends MeshInstance3D
## Each joint gets one indexed mesh. Model dimensions use centimetres.

const NORMALS := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]
const TRIANGLES := [0, 1, 2, 0, 2, 3]
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _indices := PackedInt32Array()


func _init(parent: Node3D, label: String, offset: Vector3 = Vector3.ZERO) -> void:
	name = label
	position = offset
	parent.add_child(self)


func box(x: float, y: float, z: float, width: float, height: float, depth: float, paint: String) -> void:
	var center := Vector3(x, y, z) * 0.01
	var half := Vector3(width, height, depth) * 0.005
	var shade := Color(paint)
	for n: Vector3 in NORMALS:
		var tangent := Vector3.RIGHT if n.x == 0 else Vector3.BACK
		var u := tangent * half
		var v := tangent.cross(n) * half
		var p := center + n * half
		var base := _vertices.size()
		_vertices.append_array(PackedVector3Array([p-u-v, p+u-v, p+u+v, p-u+v]))
		for i: int in 4:
			_normals.append(n)
			_colours.append(shade)
		for index: int in TRIANGLES:
			_indices.append(base + index)


func bake() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_INDEX] = _indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	_vertices.clear()
	_normals.clear()
	_colours.clear()
	_indices.clear()


static func finish(actor: Node3D) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	# Leave headroom for the bright sun on white shirts and the porcelain glaze.
	material.albedo_color = Color("c3c9ce")
	material.metallic_specular = 0.15
	material.roughness = 0.87
	for joint: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if joint.has_method("bake"):
			joint.call("bake")
			joint.material_override = material
