extends SceneTree
## Verify geometry and explicit posing on the imported scenes.

const FACTORY := "res://wu_village/life/residents/keeps/keeps.gd"
const WIDTHS := {1: 0.55, 2: 1.72, 3: 0.99, 5: 0.46, 7: 1.05, 8: 0.64, 11: 1.20,
	15: 0.66, 16: 1.15, 17: 0.50, 19: 0.88, 21: 1.82}
const HEIGHTS := {1: 0.14, 2: 0.46, 3: 0.20, 4: 0.48, 6: 2.00, 14: 1.00, 20: 0.43, 21: 2.35}
const SIGNS := [6, 12, 19]

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ResourceLoader.exists(FACTORY):
		_check(false, "keeps model factory is unavailable")
		quit(1)
		return
	var factory: Script = load(FACTORY)
	var mount := Node3D.new()
	root.add_child(mount)
	mount.position = Vector3(5, 2, -4)
	mount.rotation.y = 0.61
	var at := Vector3(-2, 0.5, 3)
	var silhouettes: Dictionary[Vector3, bool] = {}
	_check(factory.make(mount, 0, at) == null and factory.make(mount, 22, at) == null,
		"out-of-range indices have no asset")
	for index in range(1, 22):
		var tag := "K%02d" % index
		var prop: Node3D = factory.make(mount, index, at)
		if prop == null:
			_check(false, tag + " instantiation")
			continue
		_check(prop.get_parent() == mount and prop.position.is_equal_approx(at), tag + " attachment")
		_check(prop.get_meta("keep_index", 0) == index, tag + " identity")
		_check(prop.find_children("*", "CollisionObject3D", true, false).is_empty(), tag + " visual only")
		_check(prop.find_children("*", "Timer", true, false).is_empty(), tag + " no timer")
		_check(prop.find_children("*", "Label3D", true, false).is_empty(), tag + " no baked UI")
		var front := prop.find_child("Front", true, false) as Node3D
		var pivot := prop.find_child("MotionA", true, false) as Node3D
		var sign := prop.find_child("SignAnchor", true, false) as Node3D
		_check(front != null and prop.to_local(front.global_position).z > 0.0, tag + " faces +Z")
		_check((sign != null) == SIGNS.has(index), tag + " sign mount")
		if sign != null:
			var outward := prop.global_basis.inverse() * sign.global_basis.z
			_check(outward.dot(Vector3.BACK) > 0.98, tag + " sign mount direction")
		var meshes := prop.find_children("*", "MeshInstance3D", true, false)
		_check(meshes.size() >= 2, tag + " editable surface groups")
		var envelope := AABB()
		var emits := false
		var vertices: Array[PackedVector3Array] = []
		for mesh_node: Node in meshes:
			var part := mesh_node as MeshInstance3D
			var local := prop.global_transform.affine_inverse() * part.global_transform
			var part_box := local * part.get_aabb()
			envelope = part_box if not envelope.has_volume() else envelope.merge(part_box)
			var part_vertices := PackedVector3Array()
			for surface in part.mesh.get_surface_count():
				var mat := part.mesh.surface_get_material(surface) as BaseMaterial3D
				_check(mat != null and (mat.vertex_color_use_as_albedo or mat.emission_enabled),
					tag + " imported paint on " + String(part.name))
				if mat != null and mat.emission_enabled:
					emits = true
				part_vertices.append_array(part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
			vertices.append(part_vertices)
		_check(!silhouettes.has(envelope.size.snapped(Vector3.ONE * 0.001)), tag + " distinct bounds")
		silhouettes[envelope.size.snapped(Vector3.ONE * 0.001)] = true
		_check(absf(envelope.position.y) < 0.015, tag + " origin on bottom")
		_check(absf(envelope.get_center().x) < 0.07 and absf(envelope.get_center().z) < 0.07,
			tag + " centred horizontally")
		if WIDTHS.has(index):
			_check(absf(envelope.size.x - float(WIDTHS[index])) <= 0.045, tag + " width")
		if HEIGHTS.has(index):
			_check(absf(envelope.size.y - float(HEIGHTS[index])) <= 0.035, tag + " height")
		if index == 3:
			_check(absf(envelope.size.z - 1.39) <= 0.045, tag + " quilt depth")
		if index == 10:
			_check(absf(envelope.size.z - 1.60) <= 0.08, tag + " boat length")
		if index not in [2, 3, 6, 7, 10, 11, 14, 16, 19, 21]:
			var longest := maxf(envelope.size.x, maxf(envelope.size.y, envelope.size.z))
			_check(longest <= 0.79, tag + " tabletop size")
		_check(emits == (index == 16), tag + " emissive stars only")
		if index == 21:
			_check_passage(prop, meshes)
		if index == 17:
			var open := _ray_hits(prop, meshes, Vector3(0.082, 0.1, 0), Vector3(0.082, -0.1, 0))
			var paper := _ray_hits(prop, meshes, Vector3(0.0, 0.1, 0), Vector3(0.0, -0.1, 0))
			_check(not open and paper, tag + " real crescent opening")
		_check(pivot != null, tag + " local pivot")
		if pivot != null:
			_check_poses(prop, pivot, meshes, vertices, tag)
		print("%s bounds %v %v" % [tag, envelope.position, envelope.size])
		prop.free()
	_check(mount.get_child_count() == 0, "every asset can be mounted and freed independently")
	mount.free()
	if failures == 0:
		print("keeps: 21/21 import, bounds, markers, geometry and pose checks passed")
	quit(failures != 0)


func _check_poses(
	prop: Node3D, pivot: Node3D, meshes: Array[Node], vertices: Array[PackedVector3Array], tag: String
) -> void:
	var mount_transform := prop.global_transform
	var rest := pivot.transform
	prop.pose(0.35, true)
	var frame := pivot.transform
	_check(!rest.is_equal_approx(frame), tag + " active pose")
	prop.pose(0.351, true)
	_check((frame.origin - pivot.position).length() < 0.005
		and (frame.basis.x - pivot.basis.x).length() < 0.02, tag + " continuous pose")
	prop.pose(8.0, false)
	_check(rest.is_equal_approx(pivot.transform), tag + " rest pose restored")
	prop.pose(0.35, true)
	_check(frame.is_equal_approx(pivot.transform), tag + " absolute time")
	var minimum := INF
	for step in 41:
		prop.pose(float(step) * 0.083, true)
		for i in meshes.size():
			var mesh := meshes[i] as Node3D
			var local := prop.global_transform.affine_inverse() * mesh.global_transform
			for vertex: Vector3 in vertices[i]:
				minimum = minf(minimum, (local * vertex).y)
	_check(minimum >= -0.002, "%s ground clearance (%.4fm)" % [tag, minimum])
	_check(prop.global_transform.is_equal_approx(mount_transform), tag + " root transform preserved")


func _check_passage(prop: Node3D, meshes: Array[Node]) -> void:
	# Check triangle bounds against a 1.25m by 1.95m empty opening.
	for mesh_node: Node in meshes:
		var part := mesh_node as MeshInstance3D
		var relative := prop.global_transform.affine_inverse() * part.global_transform
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := relative * faces[i]
			var b := relative * faces[i + 1]
			var c := relative * faces[i + 2]
			if minf(a.x, minf(b.x, c.x)) < 0.625 and maxf(a.x, maxf(b.x, c.x)) > -0.625:
				if minf(a.y, minf(b.y, c.y)) < 1.95:
					_check(false, "K21 doorway clearance at %v" % a)
					return


func _ray_hits(prop: Node3D, meshes: Array[Node], from: Vector3, to: Vector3) -> bool:
	for mesh_node: Node in meshes:
		var part := mesh_node as MeshInstance3D
		var relative := prop.global_transform.affine_inverse() * part.global_transform
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(
				from, to, relative * faces[i], relative * faces[i + 1], relative * faces[i + 2]
			) != null:
				return true
	return false


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + reason)
