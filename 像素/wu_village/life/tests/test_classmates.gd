extends SceneTree
## Test imported geometry, private pose state and placement through the stage API.

const SCRIPT := "res://wu_village/life/classmates/company.gd"
const GUESTS := {
	"G07": [1.44, 1.63, "Bottle"], "G08": [1.44, 1.65, "Ticket"],
	"G09": [0.65, 0.90, "Clapper"], "G33": [0.96, 1.30, "EarLeft"],
	"N01": [0.83, 1.05, "Valve"], "N03": [0.58, 0.78, "Slipper"],
	"N04": [0.62, 0.85, "Tail"], "N08": [0.46, 0.58, "Cap"],
	"N09": [0.77, 1.03, "Kerchief"], "N10": [0.84, 1.08, "Sign"],
}
const ACTIONS := ["idle", "walk", "work", "react", "sit"]
var _checks := 0
var _errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(ResourceLoader.exists(SCRIPT), "Company factory missing")
	for id: String in GUESTS:
		_check(ResourceLoader.exists("res://wu_village/life/classmates/models/%s.glb" % id.to_lower()),
			"%s missing" % id)
	if _errors == 0:
		var company := load(SCRIPT)
		var stage := Node3D.new()
		root.add_child(stage)
		_check(company.make(stage, "???", Vector3.ZERO) == null and not stage.get_child_count(),
			"unknown ID added a guest")
		for id: String in GUESTS:
			_test_guest(company, stage, id)
		stage.free()
	print("Classmates: %d/%d checks passed" % [_checks - _errors, _checks])
	quit(1 if _errors else 0)


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_errors += 1
		printerr(label)


func _test_guest(company: Script, stage: Node3D, id: String) -> void:
	var spec: Array = GUESTS[id]
	var at := Vector3(-4, 3, 12)
	var actor: Node3D = company.make(stage, id, at)
	_check(actor != null and actor.name == id and actor.get_meta("visitor_id") == id
		and actor.position == at and not actor.is_processing(), id + " identity and placement")
	actor.rotation.y = 0.56
	var placement := actor.transform
	var bounds := _bounds(actor, true)
	print(id, " box ", bounds)
	_check(bounds.size.y >= spec[0] and bounds.size.y <= spec[1], id + " height")
	_check(absf(bounds.position.y) < 0.002, id + " foot origin")
	if id == "N04":
		_check(bounds.size.x >= 0.8 and bounds.size.x <= 1.0, id + " carton width")
	var eyes := actor.find_child("Eyes", true, false) as MeshInstance3D
	_check(eyes != null and _local(actor, eyes).origin.z > 0.08, id + " eyes face +Z")
	var feature := actor.find_child(spec[2], true, false) as Node3D
	_check(feature != null and feature.find_child("*", true, false) != null, id + " moving part")
	var shadow := actor.get_node_or_null("ContactShadow") as MeshInstance3D
	_check(shadow != null and shadow.mesh and shadow.position.y < 0.02, id + " contact shadow")
	var second_stage := Node3D.new()
	stage.add_child(second_stage)
	var other: Node3D = company.make(second_stage, id, Vector3.ZERO)
	var original := _snapshot(other)
	var states := []
	var rest: Transform3D = feature.transform
	for action: String in ACTIONS:
		actor.pose(0.73, action)
		var state := _snapshot(actor)
		_check(not states.has(state), id + " distinct " + action)
		states.append(state)
		if action == "work":
			_check(not rest.is_equal_approx(feature.transform), id + " dedicated gesture")
		for frame in 16:
			actor.pose(frame * 0.19, action)
			_check(absf(_bounds(actor).position.y) < 0.003, id + " contact " + action)
		actor.pose(0.73, action)
		_check(state == _snapshot(actor), id + " frame-independent " + action)
		_check(placement == actor.transform, id + " parent retains transform")
	actor.pose(0.73,"idle")
	for action in ["work","sit","idle"]:
		actor.pose(0.73,action)
		_check(_snapshot(actor)==states[ACTIONS.find(action)],id + " reset after change to " + action)
	_check(original == _snapshot(other), id + " independent instances")
	actor.free()
	second_stage.free()


func _snapshot(actor: Node3D) -> Array:
	var result := []
	for part: Node3D in actor.find_children("*", "Node3D", true, false):
		result.append([part.transform, part.visible])
	return result


func _local(actor: Node3D, part: Node3D) -> Transform3D:
	return actor.global_transform.affine_inverse() * part.global_transform


func _bounds(actor: Node3D, inspect := false) -> AABB:
	var box := AABB()
	var first := true
	var palette := {}
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if part.name == "ContactShadow":
			continue
		var world_box := _local(actor, part) * part.get_aabb()
		box = world_box if first else box.merge(world_box)
		first = false
		if inspect:
			var mat := part.get_active_material(0) as BaseMaterial3D
			_check(mat and mat.vertex_color_use_as_albedo and mat.vertex_color_is_srgb,
				str(actor.name, " paint ", part.name))
			for color: Color in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				palette[color] = true
	if inspect:
		_check(palette.size() >= 24, str(actor.name, " painted geometry"))
	return box
