extends SceneTree

const AVATAR := "res://village/actors/avatar.gd"
const PROPS := "res://village/actors/props.gd"

var _failures: int = 0


func _initialize() -> void:
	for path: String in [AVATAR, PROPS]:
		_check(ResourceLoader.exists(path), "Missing model source: " + path)
	if _failures == 0:
		var avatar: Script = load(AVATAR)
		var props: Script = load(PROPS)
		if avatar.can_instantiate() and props.can_instantiate():
			_test_people(avatar)
			_test_props(props)
		else:
			_check(false, "Invalid model source")
	if _failures == 0:
		print("PASS morning_actor_art")
	quit(1 if _failures else 0)


func _test_people(source: Script) -> void:
	for elder: bool in [false, true]:
		var person: Node3D = source.new()
		person.call("setup", elder)
		var resting: AABB = _visible_bounds(person)
		_check(absf(resting.position.y) < 0.01, "Shoe sole must meet ground")
		_check(resting.end.y >= 1.70 and resting.end.y <= 1.95, "Human scale")
		_check(person.find_children("*", "CollisionObject3D", true, false).is_empty(), "Visuals must not block rays")
		if not elder:
			person.call("set_bag", true)
			_check(_visible_bounds(person).end.z > resting.end.z + 0.32, "Packed bag protrudes behind player")
			person.call("set_bag", false)
			_check(_visible_bounds(person).is_equal_approx(resting), "Unpacked bag leaves no visible parts")
		else:
			person.call("celebrate")
			person.call("_process", 0.35)
			_check(_visible_bounds(person).end.y > resting.end.y + 0.05, "Celebration raises hand above head")
		person.call("set_motion", 5.5, false)
		person.call("_process", 0.15)
		_check(not _visible_bounds(person).is_equal_approx(resting), "Visible stride")
		person.call("set_motion", 5.5, true)
		person.call("_process", 0.10)
		_check(person.transform == Transform3D.IDENTITY, "Motion cannot move gameplay root")
		person.free()


func _test_props(source: Script) -> void:
	for method: String in ["coil", "bin"]:
		var visual: Node3D = source.call(method)
		var extent: AABB = _visible_bounds(visual)
		_check(absf(extent.position.y) < 0.01, method + " must rest on ground")
		_check(visual.find_children("*", "CollisionObject3D", true, false).is_empty(), "Props must not own collision")
		if method == "coil":
			_check(extent.size.y > 1.95 and extent.size.y < 2.50, "Coil must be larger than player")
		else:
			_check(extent.size.y >= 0.90 and extent.size.y <= 1.10, "Bin cannot block the witness")
		visual.free()


func _visible_bounds(root_node: Node3D) -> AABB:
	var bounds: AABB = AABB()
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var placement: Transform3D = Transform3D.IDENTITY
		var pivot: Node3D = mesh
		var shown: bool = true
		while pivot != root_node:
			shown = shown and pivot.visible
			placement = pivot.transform * placement
			pivot = pivot.get_parent_node_3d()
		if shown:
			var box: AABB = placement * mesh.mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
	return bounds


func _check(success: bool, message: String) -> void:
	if not success:
		printerr("FAIL actor_art ", message)
		_failures += 1
