extends SceneTree
## Runs without world, save data, rules, or UI.

const BASE := "res://wu_village/life/companions/"
const NAMES := ["pomelo", "lotus", "whale", "dog", "trike"]
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		push_error(label)
		failures += 1


func _inside(value: float, low: float, high: float) -> bool:
	return value >= low and value <= high


func _points(node: Node3D, base: Node3D, output: PackedVector3Array) -> void:
	if node is MeshInstance3D:
		var relative := base.global_transform.affine_inverse() * node.global_transform
		var mesh: Mesh = node.mesh
		for surface in mesh.get_surface_count():
			for point: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				output.append(relative * point)
	for child in node.get_children():
		if child is Node3D:
			_points(child, base, output)


func _bounds(node: Node3D) -> AABB:
	var vertices := PackedVector3Array()
	_points(node, node, vertices)
	if vertices.is_empty():
		return AABB()
	var measured := AABB(vertices[0], Vector3.ZERO)
	for point in vertices:
		measured = measured.expand(point)
	return measured


func _run() -> void:
	for asset in NAMES:
		var script_path: String = BASE + asset + ".gd"
		var model_path: String = BASE + "models/" + asset + ".glb"
		_check(ResourceLoader.exists(script_path, "Script"), "Missing companion script " + asset)
		_check(ResourceLoader.exists(model_path, "PackedScene"), "Missing imported companion mesh " + asset)
		if not ResourceLoader.exists(script_path, "Script") or not ResourceLoader.exists(model_path, "PackedScene"):
			continue
		var actor: Node3D = load(script_path).new()
		actor.position = Vector3(3.0, 4.0, 5.0)
		actor.rotation.y = 0.3
		root.add_child(actor)
		var neutral := actor.transform
		_check(_bounds(actor).has_volume(), asset + " has no visible geometry")
		_check(actor.find_children("*", "CollisionObject3D", true, false).is_empty(), asset + " introduced a collider")
		_check_materials(actor)
		var extents := _bounds(actor)
		print("%s bounds %v %v" % [asset, extents.position, extents.size])
		call("_" + asset, actor)
		_check(actor.transform.is_equal_approx(neutral), asset + " changed the caller-owned transform")
		actor.free()
	print("Companion contracts: %d/%d checks passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _pomelo(actor) -> void:
	var measured := _bounds(actor)
	_check(_inside(measured.size.x, 1.4, 1.65) and _inside(measured.size.y, 1.47, 1.63), "Pomelo neutral proportions")
	_check(absf(measured.position.y) < 0.006, "Pomelo paws contact the ground")
	_check(actor.find_child("Claw", true, false) == null, "Pomelo conflicts with existing Claw")
	_check(actor.mouth.position.distance_to(Vector3(0, 0.56, 0.52)) < 0.02, "Pomelo mouth coordinate")
	var arm: Node3D = actor.find_child("ArmRight", true, false)
	var eyes: Node3D = actor.find_child("Eyes", true, false)
	var arm_rest := arm.transform
	var open_height := eyes.scale.y
	actor.move(1.4, true, false)
	_check(not arm.transform.is_equal_approx(arm_rest), "Pomelo extends an arm to hold")
	actor.move(2.4, false, true)
	_check(eyes.scale.y < open_height * 0.2, "Pomelo closes eyes when snoozing")


func _lotus(actor) -> void:
	_check(actor.frog.get_parent() == actor and actor.pad.get_parent() == actor, "Leaf and frog are independent children")
	_check(actor.frog.position.is_equal_approx(Vector3(0, 0.15, 0)), "Frog's neutral perch")
	var leaf: AABB = _bounds(actor.pad)
	var frog_body: AABB = _bounds(actor.frog)
	_check(_inside(leaf.size.x, 2.8, 2.97) and _inside(leaf.size.z, 2.8, 2.97), "Leaf real diameter")
	_check(_inside(leaf.size.y, 0.146, 0.19) and absf(leaf.position.y) < 0.004, "Leaf height and ground contact")
	_check(_inside(frog_body.size.x, 0.85, 1.00) and _inside(frog_body.size.y, 0.69, 0.79), "Frog neutral proportions")
	var vertices := PackedVector3Array()
	_points(actor.pad, actor.pad, vertices)
	var outer_radius := 0.0
	for point in vertices:
		outer_radius = maxf(outer_radius, Vector2(point.x, point.z).length())
	_check(_inside(outer_radius, 1.472, 1.482), "Leaf outer radius is 1.48 metres")
	var seam := Vector3(0.57, 0.0, 0.82)
	_check(not _ray_hits(actor.pad, seam + Vector3.UP, seam - Vector3.UP), "Leaf wedge is a through opening")
	_check(_ray_hits(actor.pad, Vector3(0, 1.0, 1.28), Vector3(0, -1.0, 1.28)), "Leaf keeps full surface outside the wedge")
	actor.frog.position = Vector3(-2.0, 0.28, 1.2)
	actor.laugh()
	actor.move(0.08, 0.08)
	_check(actor.frog.position.y < 0.28 and actor.pad.scale.y < 0.9, "Laugh starts with a grounded compression")
	actor.move(0.23, 0.15)
	_check(actor.frog.position.y > 0.4, "Frog rebounds after the compression")
	actor.move(0.73, 0.50)
	_check(actor.frog.position.is_equal_approx(Vector3(-2.0, 0.28, 1.2)), "Laugh restores only the added vertical offset")
	_check(is_equal_approx(actor.pad.scale.y, 1.0), "Leaf returns to normal after one beat")


func _whale(actor) -> void:
	var measured := _bounds(actor)
	var tail: Node3D = actor.find_child("Tail", true, false)
	var fountain: Node3D = actor.find_child("Fountain", true, false)
	var mouth_before: Vector3 = actor.to_local(actor.mouth.global_position)
	_check(mouth_before.distance_to(Vector3(1.04, -0.34, -1.30)) < 0.02, "Whale feeding marker")
	_check(_inside(measured.size.x, 3.8, 5.2) and _inside(measured.size.z, 1.55, 2.7), "Whale scale matches the bowl-centred guest")
	_check(measured.end.x > 4.0, "Whale tapers to its tail on +X")
	_check_whale_pleats(actor)
	var rest := tail.transform
	actor.move(0.62, false)
	_check(not tail.transform.is_equal_approx(rest) and fountain.scale.y > 0.1, "Whale tail and spray animate")
	actor.move(1.42, true)
	_check(actor.to_local(actor.mouth.global_position).is_equal_approx(mouth_before), "Whale motion keeps the feeding marker fixed")
	_check_whale_transitions(actor, tail, fountain)


func _dog(actor) -> void:
	var measured := _bounds(actor)
	_check(_inside(measured.size.x, 0.50, 0.64) and _inside(measured.size.y, 1.15, 1.33), "Dog neutral proportions")
	_check(absf(measured.position.y) < 0.006, "Dog neutral paws contact the ground")
	_check(actor.ears.size() == 2 and actor.mouth.get_parent() == actor.head, "Dog ears and mouth follow its head")
	_check(actor.to_local(actor.mouth.global_position).distance_to(Vector3(0.0, 0.68, -0.85)) < 0.02, "Dog prop pickup marker")
	actor.move(0.34, 0.0, 0.0, true)
	_check(absf(actor.head.rotation.z) > 0.09, "Waiting dog tilts its head")
	actor.move(0.34, 6.0, -1.0, false)
	var left_ear := (actor.ears[0] as Node3D).rotation
	actor.move(0.34, 6.0, 1.0, false)
	_check(not left_ear.is_equal_approx(actor.ears[0].rotation), "Ears anticipate the turn")
	for sample in 24:
		actor.move(sample / 32.0, 11.0, 0.0, false)
		_check(_bounds(actor).position.y >= -0.0201, "Dog running paws stay above the contact tolerance")
	_check_dog_speed_transition(actor)


func _trike(actor) -> void:
	var measured := _bounds(actor)
	_check(_inside(measured.size.x, 1.45, 1.65) and _inside(measured.size.z, 2.55, 2.76), "Trike neutral proportions")
	_check(actor.wheels.size() == 3, "Trike has three independent wheel pivots")
	for wheel: Node3D in actor.wheels:
		var bottom: float = actor.to_local(wheel.global_position).y + _bounds(wheel).position.y
		_check(absf(bottom) < 0.006, "Trike tyre touches the ground")
	var rig: Node3D = actor.find_child("Steering", true, false)
	var grip: Node3D = actor.find_child("Handlebars", true, false)
	var seat: Node3D = actor.find_child("Seat", true, false)
	var bed: Node3D = actor.find_child("Bed", true, false)
	var seat_center: Vector3 = actor.to_local(seat.global_position) + _bounds(seat).get_center()
	var bed_center: Vector3 = actor.to_local(bed.global_position) + _bounds(bed).get_center()
	_check(absf(seat_center.y - 0.81) < 0.02 and absf(seat_center.z + 0.34) < 0.03, "Trike seat coordinate")
	_check(_bounds(bed).size.x >= 1.08 and _bounds(bed).size.z >= 1.04, "Trike bed clear width and depth")
	_check(absf(bed_center.y + _bounds(bed).size.y * 0.5 - 0.59) < 0.005 and absf(bed_center.z - 0.53) < 0.02, "Trike bed coordinate")
	_check(_clear_cargo_volume(actor), "Trike reserves a clear 1.08 x 1.04 metre cargo space")
	actor.move(1.2, -0.8, false)
	_check(rig.rotation.y < -0.15 and grip.rotation.y < -0.1, "Trike fork and handlebars steer")
	_check(absf(actor.wheels[0].rotation.x) > 0.1, "Trike tyres roll from accumulated distance")
	actor.move(1.2, 0.8, true)
	_check(rig.rotation.y > 0.15 and actor.find_child("BoostLamp", true, false).visible, "Trike steering reverses and boosted lamp lights")


func _check_materials(actor: Node3D) -> void:
	var has_paint := false
	for mesh_node: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mesh_node.mesh
		for surface in mesh.get_surface_count():
			var mat := mesh.surface_get_material(surface) as BaseMaterial3D
			if mat and not mat.emission_enabled:
				var colours: PackedColorArray = mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
				_check(mat.vertex_color_use_as_albedo and mat.vertex_color_is_srgb and not colours.is_empty(),
						"%s compatibility paint on %s" % [actor.name, mesh_node.name])
				has_paint = true
	_check(has_paint, "Companion has a painted surface")


func _ray_hits(actor: Node3D, from: Vector3, to: Vector3) -> bool:
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		var relative := actor.global_transform.affine_inverse() * part.global_transform
		var triangles := part.mesh.get_faces()
		for i in range(0, triangles.size(), 3):
			if Geometry3D.segment_intersects_triangle(from, to, relative * triangles[i],
					relative * triangles[i + 1], relative * triangles[i + 2]) != null:
				return true
	return false


func _clear_cargo_volume(actor: Node3D) -> bool:
	var cargo := AABB(Vector3(-0.54, 0.591, 0.01), Vector3(1.08, 0.30, 1.04))
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		var relative := actor.global_transform.affine_inverse() * part.global_transform
		var triangles := part.mesh.get_faces()
		for i in range(0, triangles.size(), 3):
			var bounds := AABB(relative * triangles[i], Vector3.ZERO)
			bounds = bounds.expand(relative * triangles[i + 1]).expand(relative * triangles[i + 2])
			if cargo.intersects(bounds):
				return false
	return true

func _check_whale_pleats(actor: Node3D) -> void:
	var shell := actor.find_child("CarvedBody", true, false) as MeshInstance3D
	var folds := actor.find_child("ThroatPleats", true, false) as MeshInstance3D
	if folds == null:
		folds = actor.find_child("LipPleatsAndSpeckles", true, false) as MeshInstance3D
	for side in [-1.0, 1.0]:
		var visible_samples := 0
		for i in 6:
			var x := 1.30 + i * 0.122
			for point in [Vector2(x + 0.015, -0.415), Vector2(x + 0.080, -0.530)]:
				var shell_z := _nearest_surface_z(actor, shell, point, side)
				var fold_z := _nearest_surface_z(actor, folds, point, side)
				visible_samples += int(_inside((fold_z - shell_z) * side, 0.003, 0.023))
		_check(visible_samples == 12, "Whale throat pleats face %+.0f Z: %d/12 samples emerge from the shell" % [side, visible_samples])


func _nearest_surface_z(actor: Node3D, part: MeshInstance3D, point: Vector2, side: float) -> float:
	if part == null:
		return INF * -side
	var from := Vector3(point.x, point.y, -1.39 + 2.0 * side)
	var to := Vector3(point.x, point.y, -1.39)
	var relative := actor.global_transform.affine_inverse() * part.global_transform
	var hits := part.mesh.get_faces()
	var closest := INF * -side
	for i in range(0, hits.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(from, to,
				relative * hits[i], relative * hits[i + 1], relative * hits[i + 2])
		if hit != null and hit.z * side > closest * side:
			closest = hit.z
	return closest


func _check_whale_transitions(actor: Node3D, tail: Node3D, fountain: Node3D) -> void:
	var fin := actor.find_child("FlipperNear", true, false) as Node3D
	for sample in range(30, -1, -1):
		actor.call("move", 120.0 - sample / 60.0, false)
	var tail_before := tail.rotation
	var fin_before := fin.rotation
	var spray_before := fountain.scale.y
	actor.call("move", 120.0 + 1.0 / 60.0, true)
	var tail_step := tail.rotation.distance_to(tail_before)
	var fin_step := fin.rotation.distance_to(fin_before)
	var spray_step := absf(fountain.scale.y - spray_before)
	print("Whale late-clock steps: tail %.3f rad, flipper %.3f rad, spray %.3f" % [tail_step, fin_step, spray_step])
	_check(tail_step < 0.06, "Whale late-clock rest transition: tail step %.3f rad" % tail_step)
	_check(fin_step < 0.06, "Whale late-clock rest transition: flipper step %.3f rad" % fin_step)
	_check(spray_step < 0.09, "Whale late-clock rest transition: spray step %.3f" % spray_step)
	for sample in range(2, 31):
		actor.call("move", 120.0 + sample / 60.0, true)
	_check(_inside(fountain.scale.y, 0.13, 0.67), "Whale spray settles into its resting range")


func _check_dog_speed_transition(actor: Node3D) -> void:
	var lead := actor.find_child("LegFrontLeft", true, false) as Node3D
	var tail := actor.find_child("DogTail", true, false) as Node3D
	for sample in range(30, -1, -1):
		actor.call("move", 120.0 - sample / 60.0, 4.0, 0.0, false)
	var leg_before := lead.rotation.x
	var tail_before := tail.rotation.y
	actor.call("move", 120.0 + 1.0 / 60.0, 4.03, 0.0, false)
	var leg_step := absf(lead.rotation.x - leg_before)
	var tail_step := absf(tail.rotation.y - tail_before)
	print("Dog late-clock steps: lead %.3f rad, tail %.3f rad" % [leg_step, tail_step])
	_check(leg_step < 0.075, "Dog late-clock speed change: lead step %.3f rad" % leg_step)
	_check(tail_step < 0.12, "Dog late-clock speed change: tail step %.3f rad" % tail_step)
	var first := lead.rotation.x
	for sample in range(2, 14):
		actor.call("move", 120.0 + sample / 60.0, 4.03, 0.0, false)
	_check(absf(lead.rotation.x - first) > 0.03, "Dog keeps striding at the new velocity")
