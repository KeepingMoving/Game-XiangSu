extends Node3D
## PDF rows 1–21 in order. Game code owns visibility, orientation and activation.
## Front and SignAnchor are GLB-local transforms. Only 6, 12 and 19 have SignAnchor.

const SCENES: Array[PackedScene] = [
	preload("models/k01.glb"),
	preload("models/k02.glb"),
	preload("models/k03.glb"),
	preload("models/k04.glb"),
	preload("models/k05.glb"),
	preload("models/k06.glb"),
	preload("models/k07.glb"),
	preload("models/k08.glb"),
	preload("models/k09.glb"),
	preload("models/k10.glb"),
	preload("models/k11.glb"),
	preload("models/k12.glb"),
	preload("models/k13.glb"),
	preload("models/k14.glb"),
	preload("models/k15.glb"),
	preload("models/k16.glb"),
	preload("models/k17.glb"),
	preload("models/k18.glb"),
	preload("models/k19.glb"),
	preload("models/k20.glb"),
	preload("models/k21.glb"),
]

# XYZ angular amplitudes in radians, W is the angular frequency.
const MOTION_A: Array[Vector4] = [
	Vector4(0.00, 0.13, 0.00, 3.1), # pencil
	Vector4(0.13, 0.00, 0.12, 5.2), # left side of the water bench
	Vector4(0.12, 0.00, 0.10, 2.2), # quilt hem
	Vector4(0.00, 0.00, 0.032, 3.5), # the stool settles
	Vector4(0.03, 0.00, 0.05, 4.4), # bun pleats lift
	Vector4(0.025, 0.04, 0.032, 2.5), # locust blossoms
	Vector4(0.0, 0.41, 0.0, 4.1), # left kite ribbon
	Vector4(0.03, 0.03, -0.45, 8.8), # left dove wing
	Vector4(0.07, 0.00, 0.03, 6.9), # microphone horn
	Vector4(0.14, 0.13, 0.13, 3.4), # hanging ladle
	Vector4(0.05, 0.31, 0.14, 4.8), # opera puppet
	Vector4(0.17, 0.09, 0.13, 3.0), # osmanthus
	Vector4(0.00, 0.00, 0.052, 3.1), # blue soymilk cup
	Vector4(0.19, 0.08, 0.07, 3.6), # paper boat
	Vector4(0.04, 0.06, 0.028, 2.7), # silhouette and seat stub
	Vector4(0.00, 0.035, 0.00, 2.8), # reflected stars
	Vector4(0.22, 0.02, 0.10, 2.7), # ticket corner
	Vector4(0.26, 0.00, 0.09, 3.8), # paper window curtain
	Vector4(0.03, 0.00, -0.08, 5.4), # falling chalk rain
	Vector4(0.08, 0.00, 0.36, 7.9), # schoolbell clapper
	Vector4(0.06, 0.10, 0.12, 4.5), # enamel mug
]
const MOTION_B := {
	2: Vector4(-0.13, 0.00, -0.10, 4.6),
	7: Vector4(-0.23, -0.19, -0.13, 3.9),
	8: Vector4(0.03, -0.03, 0.45, 8.8),
	13: Vector4(0.00, 0.00, -0.052, 3.5),
	16: Vector4(0.00, -0.049, 0.00, 2.5),
	20: Vector4(0.20, 0.09, -0.18, 6.4),
}
const TRAVEL_A := {
	2: Vector3(0.0, -0.014, 0.0),
	4: Vector3(0.0, 0.010, 0.0),
	5: Vector3(0.0, 0.022, 0.0),
	7: Vector3(0.0, 0.049, 0.0),
	11: Vector3(0.035, 0.023, 0.0),
	13: Vector3(0.0, 0.028, 0.0),
	16: Vector3(0.0, 0.013, 0.0),
	19: Vector3(0.033, -0.040, 0.017),
}
const TRAVEL_B := {
	2: Vector3(0.0, -0.017, 0.0),
	7: Vector3(0.0, 0.025, 0.0),
	13: Vector3(0.0, 0.021, 0.0),
}

var _index: int
var _first: Node3D
var _second: Node3D
var _first_rest: Transform3D
var _second_rest: Transform3D


static func make(parent: Node3D, index: int, at: Vector3) -> Node3D:
	if not is_instance_valid(parent) or index < 1 or index > SCENES.size():
		return null
	var keep = new()
	var model := SCENES[index - 1].instantiate() as Node3D
	model.name = "Model"
	keep.name = "Keep%02d" % index
	keep.set_meta("keep_index", index)
	keep._index = index
	keep.position = at
	keep.add_child(model)
	keep._first = model.find_child("MotionA", true, false) as Node3D
	keep._first_rest = keep._first.transform
	keep._second = model.find_child("MotionB", true, false) as Node3D
	if keep._second != null:
		keep._second_rest = keep._second.transform
	parent.add_child(keep)
	return keep


func pose(seconds: float, active: bool) -> void:
	_first.transform = _first_rest
	if _second != null:
		_second.transform = _second_rest
	if not active:
		return
	_move(_first, MOTION_A[_index - 1], TRAVEL_A.get(_index, Vector3.ZERO), seconds)
	if _second != null:
		_move(_second, MOTION_B[_index], TRAVEL_B.get(_index, Vector3.ZERO), seconds)


func _move(part: Node3D, motion: Vector4, travel: Vector3, seconds: float) -> void:
	var beat := seconds * motion.w
	part.rotation += Vector3(sin(beat) * motion.x, sin(beat * 0.72) * motion.y, sin(beat) * motion.z)
	part.position += travel * (0.5 - 0.5 * cos(beat))
