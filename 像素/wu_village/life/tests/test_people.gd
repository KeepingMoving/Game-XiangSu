extends SceneTree
## Exercise the shipped GLBs and their actual joints, sockets and surfaces.

const PERSON := "res://wu_village/life/people/person.gd"
const READING := {
	"seat": Vector3(0, 0.40, 0),
	"coil": Vector3(-0.46, 2.69, -0.10),
	"rim": Vector3(-0.46, 1.60, -0.68),
	"nest": Vector3(-0.46, 2.17, -0.24),
	"paper": Vector3(0.43, 0.93, -0.48),
}
const GEAR := {
	"fish": "Rod", "cook": "Ladle", "sweep": "Broom", "trade": "ScaleBeam",
	"repair": "Wrench", "wash": "Linen", "carry": "Parcel", "sit": "Stool",
	"tea": "Cup", "serve": "Tray", "write": "Chalk", "play": "Kite",
	"water": "Can", "rest": "Stool",
}
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL ", message)


func _visible_bounds(node: Node3D) -> AABB:
	var bounds := AABB()
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree():
			continue
		var box := part.global_transform * part.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
		var mat := part.get_active_material(0) as BaseMaterial3D
		_check(mat != null and mat.vertex_color_use_as_albedo, "missing paint on %s" % part.name)
	return bounds


func _run() -> void:
	_check(ResourceLoader.exists(PERSON), "missing traveller and villagers")
	if _failed:
		quit(1)
		return
	var factory: Script = load(PERSON)
	var actors: Array[Node3D] = []
	var portraits := {}
	var boxes: Array[AABB] = []
	for index in 22:
		var actor = factory.new()
		root.add_child(actor)
		actor.position.x = index * 1.5
		actor.setup(index)
		actor.pose("idle", 0.0, 0.0)
		actors.append(actor)
		var bounds := _visible_bounds(actor)
		_check(absf(bounds.position.y) < 0.012, "feet off the ground %d" % index)
		_check(bounds.size.y > 1.45 and bounds.size.y < 2.1, "wrong units %d" % index)
		for box in boxes:
			_check(not bounds.intersects(box), "stacked models %d" % index)
		boxes.append(bounds)
		var head := actor.socket("head") as MeshInstance3D
		_check(head != null and head.mesh != null, "missing head %d" % index)
		if head:
			portraits[head.mesh] = true
			var eyes := head.find_child("Eyes", true, false) as Node3D
			_check(eyes != null and eyes.global_position.z < -0.15, "face not towards -Z")
		for joint in ["ThighL", "KneeL", "FootL", "UpperArmR", "ElbowR", "HandR"]:
			_check(actor.find_child(joint, true, false) is MeshInstance3D, "missing %s" % joint)
		var hand: Node3D = actor.socket("hand_r")
		var foot := actor.find_child("FootL", true, false) as Node3D
		var previous := hand.global_position
		var heel := foot.global_position
		var initial: Transform3D = actor.transform
		for frame in 8:
			actor.pose("walk", 2.5, 1.0 / 60.0)
		_check(hand.global_position.distance_to(previous) > 0.05, "stiff arm %d" % index)
		_check(foot.global_position.distance_to(heel) > 0.05, "stiff leg %d" % index)
		_check(actor.transform == initial, "pose changed world position %d" % index)
	_check(portraits.size() == 22, "reused face")
	var shirt := actors[0].find_child("Chest", true, false) as MeshInstance3D
	var paint := shirt.get_active_material(0) as BaseMaterial3D
	var colours: PackedColorArray = shirt.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var grey_cotton := false
	for tint in colours:
		if absf(tint.r - 0.65) < 0.02 and absf(tint.g - 0.60) < 0.02 and absf(tint.b - 0.54) < 0.02:
			grey_cotton = true
	_check(paint.vertex_color_is_srgb and grey_cotton, "visitor shirt loses its midtones in Compatibility")
	_test_occupation(actors)
	_test_reading(actors[1], factory.empty_seat())
	_test_actions(actors[0])
	for actor in actors:
		actor.free()
	print("Village people: ", not _failed, "  portraits=", portraits.size())
	quit(int(_failed))


func _test_reading(actor, empty) -> void:
	root.add_child(empty)
	actor.pose("idle", 0.0, 0.0)
	var standing: float = actor.socket("head").global_position.y
	actor.pose("read", 0.0, 0.0)
	_check(actor.socket("head").global_position.y < standing - 0.19, "did not sit")
	for key in READING:
		var anchor: Node3D = actor.socket(key)
		_check(anchor.is_visible_in_tree(), "hidden reading socket %s" % key)
		_check(actor.to_local(anchor.global_position).distance_to(READING[key]) < 0.01, "bad %s" % key)
		_check(empty.socket(key).global_position.distance_to(READING[key]) < 0.01, "moved %s" % key)
	var palm: Vector3 = actor.to_local(actor.socket("hand_l").global_position)
	_check(palm.distance_to(Vector3(-0.46, 1.43, -0.10)) < 0.06, "palm misses steel")
	_check(actor.socket("hand_r").global_position.distance_to(actor.socket("paper").global_position) < 0.29, "paper out of reach")
	var grip: Vector3 = actor.to_local(actor.socket("hand_r").global_position)
	_check(grip.x > 0.62 and grip.x < 0.77, "hand pierces the printed column")
	var page := actor.find_child("Page", true, false) as Node3D
	var corner := actor.find_child("FootR", true, false) as Node3D
	var before := page.transform
	var heel := corner.global_position
	actor.set_reading(0.1, 0.5, 1.0)
	actor.pose("read", 0.0, 0.02)
	_check(page.transform != before and corner.global_position.y > heel.y + 0.04, "no page or foot response")
	_check(is_equal_approx(actor.to_local(actor.socket("coil").global_position).x, -0.36), "push reset by pose")
	actor.pose("walk", 1.4, 0.1)
	_check(not actor.socket("paper").is_visible_in_tree(), "paper follows walker")
	_check(not actor.socket("coil").is_visible_in_tree(), "coil follows walker")
	_check(empty.socket("coil").is_visible_in_tree(), "missing independent props")
	empty.free()


func _test_actions(actor) -> void:
	for action in GEAR:
		actor.pose(action, 0.0, 0.04)
		var tool := actor.find_child(GEAR[action], true, false) as MeshInstance3D
		_check(tool != null and tool.is_visible_in_tree(), "no prop for %s" % action)
		if action == "fish":
			_check(actor.socket("rod_tip").global_position.z < -1.0, "rod points backwards")
		actor.pose("idle", 0.0, 0.0)
		_check(tool == null or not tool.is_visible_in_tree(), "lingering %s" % action)
	for action in ["wave", "talk", "hold", "throw"]:
		actor.pose("idle", 0.0, 0.0)
		var previous: Vector3 = actor.socket("hand_r").global_position
		actor.pose(action, 0.0, 0.12)
		_check(actor.socket("hand_r").global_position.distance_to(previous) > 0.09, "stiff %s" % action)
	actor.setup(4)
	_check(actor.find_children("Head", "MeshInstance3D", true, false).size() == 1, "setup left a duplicate")


func _test_occupation(actors: Array[Node3D]) -> void:
	for row in [[1, "play", "SmallCoil"], [2, "carry", "Creel"], [3, "carry", "Quilt"],
		[8, "write", "Letter"], [11, "play", "Fan"], [13, "play", "Ball"],
		[14, "carry", "Bamboo"], [16, "play", "Lantern"], [17, "trade", "Ticket"],
		[20, "carry", "LowBench"], [21, "trade", "Ticket"]]:
		var actor = actors[row[0]]
		actor.pose(row[1], 0.0, 0.08)
		var prop := actor.find_child(row[2], true, false) as MeshInstance3D
		_check(prop != null and prop.is_visible_in_tree(), "occupation prop missing %s" % row[2])
		actor.pose("idle", 0.0, 0.0)
		_check(prop == null or not prop.is_visible_in_tree(), "left work prop %s" % row[2])
