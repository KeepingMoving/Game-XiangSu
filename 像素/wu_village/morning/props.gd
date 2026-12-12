extends RefCounted
## Street props use local metre coordinates. Batch the fixed blocks of each moving part.
var _faces := SurfaceTool.new()
var _count := 0

func _init() -> void:
	_faces.begin(Mesh.PRIMITIVE_TRIANGLES)

func block(center: Vector3, size: Vector3, color: String, rot := Vector3.ZERO) -> void:
	var axes := Basis.from_euler(rot)
	var corners: Array[Vector3] = []
	for i in 8:
		var s := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
		corners.append(center + axes * (s * size * 0.5))
	for side in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:
		var a := corners[side[0]]
		var b := corners[side[1]]
		var c := corners[side[2]]
		var normal := (c-a).cross(b-a).normalized()
		for n in [0,1,2,0,2,3]:
			_faces.set_color(Color(color))
			_faces.set_normal(normal)
			_faces.add_vertex(corners[side[n]])
	_count += 1

func build(parent: Node3D, title := "Detail") -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	_faces.set_material(mat)
	_faces.index()
	part.mesh = _faces.commit()
	part.name = title
	parent.add_child(part)
	return part

static func obstacle(parent: Node3D, center: Vector3, size: Vector3, actions := [], layer := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.set_meta("allows", actions)
	parent.add_child(body)
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body

static func signboard(parent: Node3D, point: Vector3, title: String, ink: String, width: float, angle := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font = preload("res://wu_village/ui/village.ttf")
	label.pixel_size = width / (43 * title.length())
	label.font_size = 43
	label.outline_size = 0
	label.modulate = Color(ink)
	label.double_sided = false
	parent.add_child(label)
	label.position = point
	label.rotation.y = angle
	return label
