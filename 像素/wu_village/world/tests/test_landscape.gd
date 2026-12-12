extends SceneTree

const STREET := "res://wu_village/world/street.tscn"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not ResourceLoader.exists(STREET):
		printerr("Missing M1 street")
		quit(1)
		return
	var scene: PackedScene = load(STREET)
	var street: Node3D = scene.instantiate()
	root.add_child(street)
	await physics_frame
	await physics_frame
	var errors: Array[String] = []
	var space := street.get_world_3d().direct_space_state
	for xz: Vector2 in [Vector2.ZERO, Vector2(6,4), Vector2(7,5), Vector2(8,3), Vector2(14,10), Vector2(12,8), Vector2(0,-3)]:
		var start := Vector3(xz.x, 2, xz.y)
		var ray := PhysicsRayQueryParameters3D.create(start, start - Vector3.UP * 3, 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or absf(hit.position.y) > 0.01:
			errors.append("Missing flat ground or obstructed at %s" % xz)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-3,2,-2), Vector3(7,1,5), 1)).is_empty():
		errors.append("Opening sight line blocked")
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1,-3),Vector3(0,1,-6),1)).is_empty():
		errors.append("Missing tree collider")
	var pouch := street.get_node("RedPouch") as Node3D
	if not pouch.position.is_equal_approx(Vector3(0,1.35,-3.85)):
		errors.append("Pouch and interaction target disagree")
	street.call("set_claimed", true)
	if pouch.visible:
		errors.append("Claimed pouch is still visible")
	street.call("set_claimed", false)
	if not pouch.visible:
		errors.append("New game did not restore pouch")
	# The northbound gate must give the coach room before sealing the road.
	if not street.has_node("NorthGate"):
		errors.append("Missing departure gate")
	else:
		var gate := street.get_node("NorthGate") as Node3D
		if gate.position.x < 3.0 or gate.position.z != -112.0:
			errors.append("Coach leaves through a closed gate")
		for i in 450:
			if not street.is_physics_processing():
				break
			street.call("_physics_process", 1.0 / 60.0)
		if street.get_node("Coach").visible or street.is_physics_processing():
			errors.append("Bus never cleared northern boundary")
		if gate.position.x != 0.0:
			errors.append("Gate stays open after coach has cleared it")
		if not street.has_method("restart_departure"):
			errors.append("Resumed slot at north gate can leave street")
		else:
			var coach := street.get_node("Coach") as Node3D
			street.call("restart_departure",true)
			if gate.position.x < 3.0 or coach.position.z != -7.0 or not coach.visible:
				errors.append("New slot did not restart departure")
			street.call("restart_departure",false)
			if gate.position.x != 0.0 or coach.visible or street.is_physics_processing():
				errors.append("Resuming slot reopened northern boundary")
	street.free()
	if not errors.is_empty():
		printerr(errors)
	else:
		print("PASS M1 ground, sight line, locust, pouch and coach gate")
	quit(int(not errors.is_empty()))
