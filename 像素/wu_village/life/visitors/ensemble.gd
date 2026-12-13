extends Node3D
## A guest's visual pose is driven by its existing story or meal actor.

const MODELS := {
	"G03": preload("models/g03.glb"),
	"G05": preload("models/g05.glb"),
	"G06": preload("models/g06.glb"),
	"G11": preload("models/g11.glb"),
	"G13": preload("models/g13.glb"),
	"G17": preload("models/g17.glb"),
	"G21": preload("models/g21.glb"),
	"G22": preload("models/g22.glb"),
	"G24": preload("models/g24.glb"),
	"N05": preload("models/n05.glb"),
	"N06": preload("models/n06.glb"),
	"N07": preload("models/n07.glb"),
}
const SHADOW := preload("contact_shadow.tres")
const MOTION := {
	"G03": Vector3(0.12, 0.06, 0.05),
	"G05": Vector3(0.04, 0.20, 0.06),
	"G06": Vector3(0.06, 0.13, 0.01),
	"G11": Vector3(0.17, 0.06, 0.13),
	"G13": Vector3(0.20, 0.09, 0.06),
	"G17": Vector3(0.10, 0.11, 0.14),
	"G21": Vector3(0.12, 0.04, 0.05),
	"G22": Vector3(0.15, 0.06, 0.12),
	"G24": Vector3(0.22, 0.06, 0.06),
	"N05": Vector3(0.19, 0.12, 0.06),
	"N06": Vector3(0.10, 0.11, 0.20),
	"N07": Vector3(0.06, 0.03, 0.10),
}

static var _tentacle_vertices := PackedVector3Array()

var _model: Node3D
var _gesture: Node3D
var _eyes: Node3D
var _gesture_rest: Transform3D
var _motion: Vector3
var _phase: float
var _centered := false
var _tentacles: MeshInstance3D


static func make(parent: Node3D, id: String, at: Vector3) -> Node3D:
	if not MODELS.has(id):
		return null
	var actor = new()
	actor.name = id
	actor.set_meta("visitor_id", id)
	actor.position = at
	var resource: PackedScene = MODELS[id]
	actor._model = resource.instantiate()
	actor._model.name = "Model"
	actor.add_child(actor._model)
	actor._gesture = actor._model.find_child("Gesture", true, false)
	actor._eyes = actor._model.find_child("Eyes", true, false)
	actor._gesture_rest = actor._gesture.transform
	actor._motion = MOTION[id]
	actor._phase = float(id.hash() % 131) * 0.08
	actor._centered = id == "G05"
	if id == "G11":
		actor._tentacles = actor._gesture.get_node("GesturePaint")
		if _tentacle_vertices.is_empty():
			var vertices: PackedVector3Array = actor._tentacles.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var unique: Dictionary[Vector3, bool] = {}
			for vertex in vertices:
				if not unique.has(vertex):
					unique[vertex] = true
					_tentacle_vertices.append(vertex)
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	shadow.mesh = SHADOW
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spread := Vector2(0.86, 0.75)
	if id == "G05":
		spread = Vector2(1.90, 1.75)
		shadow.position.y = -0.26
	elif id == "G06":
		spread = Vector2(1.12, 0.86)
	shadow.scale = Vector3(spread.x, 1.0, spread.y)
	shadow.position.y += 0.013
	actor.add_child(shadow)
	parent.add_child(actor)
	return actor


func pose(seconds: float, action: String) -> void:
	var beat := seconds * 2.7 + _phase
	var amplitude := 1.0
	var travel := 0.0
	var crouch := 1.0
	match action:
		"walk":
			beat = seconds * 9.3 + _phase
			amplitude = 1.7
			travel = absf(sin(beat)) * 0.035
		"sit":
			amplitude = 0.43
			crouch = 0.90
		"work":
			beat = seconds * 5.2 + _phase
			amplitude = 1.7
		"react":
			beat = seconds * 7.6 + _phase
			amplitude = 2.4
	_model.scale.y = crouch + sin(beat) * 0.011
	_model.position.y = travel if not _centered else 0.045 + sin(beat) * 0.025
	_gesture.transform = _gesture_rest
	_gesture.rotate_object_local(Vector3.RIGHT, sin(beat) * _motion.x * amplitude)
	_gesture.rotate_object_local(Vector3.UP, sin(beat * 0.71) * _motion.y * amplitude)
	_gesture.rotate_object_local(Vector3.BACK, cos(beat * 0.83) * _motion.z * amplitude)
	if _tentacles != null:
		# Project the baked vertices onto local height so only the actual
		# lowest tip lifts the body. The contact shadow remains at the base.
		var transform_in_model := _gesture.transform * _tentacles.transform
		var up := Vector3(transform_in_model.basis.x.y, transform_in_model.basis.y.y,
			transform_in_model.basis.z.y)
		var lowest := 0.0
		for vertex in _tentacle_vertices:
			lowest = minf(lowest, up.dot(vertex) + transform_in_model.origin.y)
		_model.position.y = maxf(_model.position.y, -lowest * _model.scale.y)
	if _eyes != null:
		_eyes.visible = fposmod(seconds + _phase, 4.2) > 0.11
