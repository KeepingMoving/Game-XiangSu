extends Node3D
## The same stool, newspaper, curtain and hollow coil are used before and after a visit.

const READING := preload("models/reading.glb")
var _model: Node3D
var _core: Node3D
var _paper: Node3D
var _page: Node3D
var _steel: Node3D
var _curtain: Node3D
var _centre: Vector3
var _anchors: Dictionary[String, Node3D] = {}
var foot := 0.0


func _init(vacant := false) -> void:
	name = "ReadingCorner"
	_model = READING.instantiate()
	add_child(_model)
	_model.get_node("Rack").visible = vacant
	_core = _model.get_node("Core")
	_centre = _core.position
	_paper = _model.get_node("Newspaper")
	_page = _paper.get_node("Page")
	_steel = _core.get_node("CoilSteel")
	_curtain = _core.get_node("Curtain")
	_anchors = {
		"seat": _model.get_node("Stool"), "coil": _core, "rim": _core.get_node("Rim"),
		"nest": _core.get_node("Nest"), "paper": _paper, "curtain": _curtain,
	}


func socket(key: String) -> Node3D:
	return _anchors.get(key)


func set_reading(roll_m: float, page: float, press: float) -> void:
	var offset := clampf(roll_m, -0.1, 0.1)
	_core.position.x = _centre.x + offset
	_steel.rotation.z = -offset / 1.20
	_page.rotation.y = PI * clampf(page, 0.0, 1.0)
	foot = clampf(press, 0.0, 1.0)


func set_curtain(pull: float) -> void:
	_curtain.rotation.z = -0.63 * clampf(pull, 0.0, 1.0)


static func stool() -> Node3D:
	var model := READING.instantiate()
	var bench := model.get_node("Stool") as Node3D
	model.remove_child(bench)
	model.free()
	return bench
