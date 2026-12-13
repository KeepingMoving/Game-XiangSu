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
		print("%s bounds %v %v" % [id, complete.position, complete.size])
		var bounds := (meshes[0] as MeshInstance3D).get_aabb()
		_check(!signatures.has(bounds), id + " has a distinct silhouette")
		signatures[bounds] = true
		_check(actor.has_node("ContactShadow"), id + " local contact shadow")
		_check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(), id + " visual actor")
		var actor_transform := actor.global_transform
		actor.pose(0.0, "idle")
		var idle := gesture.transform
		actor.pose(0.27, "idle")
		_check(!gesture.transform.is_equal_approx(idle), id + " idle gesture")
		for action: String in ["walk", "sit", "work", "react"]:
			actor.pose(0.27, action)
			_check(!gesture.transform.is_equal_approx(idle), id + " " + action + " gesture")
		_check(actor.global_transform.is_equal_approx(actor_transform), id + " preserves actor transform")
		actor.free()
	_check(mount.global_transform.is_equal_approx(mount_transform), "preserves parent transform")
	mount.free()
	if failures == 0:
		print("visitors: 12/12 identity, geometry, axis and pose checks passed")
	quit(failures != 0)


func _check(condition: bool, reason: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + reason)
