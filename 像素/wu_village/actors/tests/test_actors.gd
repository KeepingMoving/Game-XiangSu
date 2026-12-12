extends SceneTree

const ACTORS := {
	"traveler": ["reach", "crouch", "turn", "wedge", "knock"],
	"grandpa": ["point", "speak", "knock"],
	"cat": ["meow", "rub", "walk"]
}

var failures: int = 0


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", reason)


func _bounds(actor: Node3D) -> AABB:
	var result := AABB()
	var initial := true
	for node: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		_check(node.mesh != null, node.name + " has no geometry")
		if node.mesh != null:
			var box: AABB = actor.global_transform.affine_inverse() * node.global_transform * node.get_aabb()
			result = box if initial else result.merge(box)
			initial = false
	return result


func _matches_pose(a: Node3D, b: Node3D) -> bool:
	var joints: Array[Node] = a.find_children("*", "MeshInstance3D", true, false)
	for part: MeshInstance3D in joints:
		var rest: Node3D = b.get_node(a.get_path_to(part))
		if not part.transform.is_equal_approx(rest.transform):
			return false
	return true


func _test() -> void:
	for role: String in ACTORS:
		var path: String = "res://wu_village/actors/%s.gd" % role
		if not ResourceLoader.exists(path):
			_check(false, path + " is missing")
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			_check(false, path + " could not load")
			continue
		var actor: Node3D = script.new()
		root.add_child(actor)
		var idle: Node3D = script.new()
		root.add_child(idle)
		idle.set_process(false)
		actor.set_process(false)
		actor.call("_process", 0.0)
		var bounds := _bounds(actor)
		var height: float = {"traveler": 1.78, "grandpa": 1.85, "cat": 0.45}[role]
		print(role, " bounds=", bounds, " parts=", actor.find_children("*", "MeshInstance3D", true, false).size())
		_check(absf(bounds.end.y - height) <= 0.11, role + " outside height target")
		_check(absf(bounds.position.y) < 0.02, role + " sole is not on the ground")
		_check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(), role + " owns collision")
		if role == "grandpa":
			var coil: Vector3 = actor.call("hand_position")
			_check(coil.y > height and coil.x < -0.4, "steel roll not held high on the left")
			var palm: MeshInstance3D = actor.get_node("VisualRoot/Chest/LeftShoulder/Elbow")
			var palm_box: AABB = palm.global_transform * palm.get_aabb()
			_check(palm_box.end.y >= coil.y - 0.65, "hand does not touch the bottom of the roll")
			actor.call("set_carrying", false)
			idle.call("set_carrying", false)
		for action: String in ACTORS[role]:
			actor.call("gesture", action)
			for i: int in 150:
				actor.call("_process", 1.0 / 60)
				idle.call("_process", 1.0 / 60)
				_check(actor.transform == Transform3D.IDENTITY, role + " changed world motion")
				if i == 17:
					_check(not _matches_pose(actor, idle), role + " did not play " + action)
			_check(_matches_pose(actor, idle), role + " did not finish " + action)
		actor.call("set_motion", 8.5)
		for i: int in 30:
			actor.call("_process", 1.0 / 60)
			_check(_bounds(actor).position.y >= -0.04, role + " sinks during stride")
		actor.call("set_motion", 0.0)
		actor.free()
		idle.free()
	print("Actor rig failures: ", failures)
	quit(1 if failures else 0)
