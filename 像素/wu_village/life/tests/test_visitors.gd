extends SceneTree

const VISITORS := "res://wu_village/life/visitors/ensemble.gd"
const IDS := ["G03", "G05", "G06", "G11", "G13", "G17", "G21", "G22", "G24", "N05", "N06", "N07"]

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not ResourceLoader.exists(VISITORS):
		_check(false, "visitor ensemble script is unavailable")
		quit(1)
		return
	var ensemble: Script = load(VISITORS)
	var mount := Node3D.new()
	root.add_child(mount)
	mount.position = Vector3(7, 4, -9)
	mount.rotation.y = 0.7
	mount.scale = Vector3.ONE * 1.2
	var mount_transform := mount.global_transform
	var signatures: Dictionary = {}
	_check(ensemble.make(mount, "unknown", Vector3.ZERO) == null, "unknown guests have no model")
	for id: String in IDS:
		var at := Vector3(1, 2, 3)
		var actor: Node3D = ensemble.make(mount, id, at)
		if actor == null:
			_check(false, id + " could not be instantiated")
			continue
		_check(actor.get_parent() == mount and actor.position.is_equal_approx(at), id + " mount")
		_check(actor.get_meta("visitor_id", "") == id, id + " identity")
		var model := actor.get_node_or_null("Model") as Node3D
		var face := actor.find_child("Front", true, false) as Node3D
		var gesture := actor.find_child("Gesture", true, false) as Node3D
		if model == null or face == null or gesture == null:
			_check(false, id + " missing model, front or gesture")
			actor.free()
			continue
		var model_front := actor.to_local(face.global_position)
		_check(model_front.z > 0.1, id + " faces +Z after import")
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		_check(meshes.size() >= 2, id + " consists of imported surfaces and moving parts")
		var complete := AABB()
		for mesh: MeshInstance3D in meshes:
			var part_box := (actor.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			complete = part_box if not complete.has_volume() else complete.merge(part_box)
			var material := mesh.mesh.surface_get_material(0) as StandardMaterial3D
			if mesh.name != "Lamp":
				_check(material.vertex_color_use_as_albedo, id + " " + String(mesh.name) + " baked paint")
			else:
				_check(material.emission_enabled, id + " emissive enamel")
			if mesh.name == "Glass":
				_check(material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
					and material.albedo_color.a < 0.6, id + " transparent gel")
		if id == "G05":
			_check(absf(complete.size.x - 2.1) < 0.04 and complete.position.y < 0.0,
				id + " centred saucer width")
			_check(absf(complete.size.y - 0.95) < 0.09, id + " saucer height")
		else:
			_check(absf(complete.position.y) < 0.10, id + " model origin at the feet")
			var target_height := 1.85 if id == "G06" else 0.97
			var tolerance := 0.11 if id == "G06" else 0.30
			_check(absf(complete.size.y - target_height) <= tolerance, id + " seating height")
		if id in ["G05", "G06", "G13", "G24"]:
			_check(actor.find_child("Lamp", true, false) is MeshInstance3D, id + " enamel node")
		if id == "G11":
			_check(actor.find_child("Glass", true, false) is MeshInstance3D, id + " glass node")
		if id == "G05":
			var eyes := actor.find_child("Eyes", true, false) as MeshInstance3D
			var body := actor.find_child("Body", true, false) as MeshInstance3D
			_check(eyes != null and body != null
				and eyes.get_aabb().position.z > body.get_aabb().end.z,
				id + " front eyes clear the opaque rim")
		print("%s bounds %v %v" % [id, complete.position, complete.size])
		var bounds := (meshes[0] as MeshInstance3D).get_aabb()
		_check(!signatures.has(bounds), id + " has a distinct silhouette")
		signatures[bounds] = true
		_check(actor.has_node("ContactShadow"), id + " local contact shadow")
		_check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(), id + " visual actor")
		var actor_transform := actor.global_transform
		actor.pose(0.0, "idle")
		var initial := gesture.transform
		actor.pose(0.27, "idle")
		var idle := gesture.transform
		var idle_model := model.transform
		_check(!idle.is_equal_approx(initial), id + " idle gesture")
		for action: String in ["walk", "sit", "work", "react"]:
			actor.pose(0.27, action)
			_check(!gesture.transform.is_equal_approx(idle), id + " " + action + " gesture")
			if action == "sit":
				_check(model.scale.y < idle_model.basis.get_scale().y - 0.06, id + " lowers to sit")
			if action == "walk" and id not in ["G05", "G11"]:
				_check(model.position.y > idle_model.origin.y, id + " walks above rest")
			var expected_pose := gesture.transform
			var expected_body := model.transform
			actor.pose(0.77, "idle")
			actor.pose(0.27, action)
			_check(gesture.transform.is_equal_approx(expected_pose)
				and model.transform.is_equal_approx(expected_body), id + " repeated " + action)
		if id == "G11":
			_check_ground_clearance(actor, meshes)
		_check(actor.global_transform.is_equal_approx(actor_transform), id + " preserves actor transform")
		actor.free()
	_check(mount.global_transform.is_equal_approx(mount_transform), "preserves parent transform")
	mount.free()
	if failures == 0:
		print("visitors: 12/12 identity, geometry, axis and pose checks passed")
	quit(failures != 0)


func _check_ground_clearance(actor: Node3D, meshes: Array[Node]) -> void:
	var shadow := actor.get_node("ContactShadow") as Node3D
	var minimum := INF
	for action: String in ["idle", "walk", "sit", "work", "react"]:
		for step in 101:
			actor.pose(float(step) * 0.03, action)
			_check(absf(shadow.position.y - 0.013) < 0.001, "G11 shadow stays at the base")
			for part: MeshInstance3D in meshes:
				var to_actor := actor.global_transform.affine_inverse() * part.global_transform
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for vertex in vertices:
					minimum = minf(minimum, (to_actor * vertex).y)
	print("G11 minimum swept y=%.4fm over 505 poses" % minimum)
	_check(minimum >= -0.001, "G11 tips remain above the local ground plane")


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + reason)
