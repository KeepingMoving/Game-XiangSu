extends Node3D
## G02 and the pad are sibling visuals; the caller owns position and play rules.

const MODEL := preload("models/lotus.glb")
const LAUGH_LENGTH := 0.5
const PRESS_LENGTH := 0.12
var frog: Node3D
var pad: Node3D
var _face: Node3D
var _arms: Array[Node3D]
var _cheeks: Array[Node3D]
var _age := LAUGH_LENGTH
var _base_y := 0.15
var _posed_y := 0.15


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	frog = model.find_child("Frog", true, false)
	pad = model.find_child("Pad", true, false)
	frog.owner = null
	pad.owner = null
	frog.reparent(self, false)
	pad.reparent(self, false)
	model.free()
	_face = frog.find_child("FrogFace", true, false)
	for side in ["Left", "Right"]:
		_arms.append(frog.find_child("FrogArm" + side, true, false))
		_cheeks.append(frog.find_child("FrogCheek" + side, true, false))


func laugh() -> void:
	_age = 0.0


func move(now: float, delta: float) -> void:
	if not is_equal_approx(frog.position.y, _posed_y):
		_base_y = frog.position.y
	_age = minf(_age + maxf(delta, 0.0), LAUGH_LENGTH)
	var press := 0.0
	var hop := 0.0
	if _age <= PRESS_LENGTH:
		press = sin(PI * _age / PRESS_LENGTH)
	elif _age < LAUGH_LENGTH:
		hop = sin(PI * (_age - PRESS_LENGTH) / (LAUGH_LENGTH - PRESS_LENGTH))
	pad.scale.y = 1.0 - 0.29 * press + 0.06 * hop
	_posed_y = _base_y - minf(0.042, maxf(0.0, _base_y)) * press + 0.23 * hop
	frog.position.y = _posed_y

	_face.rotation.x = 0.115 * press - 0.10 * hop + 0.031 * sin(now * 3.6)
	for i in 2:
		var side := float(i * 2 - 1)
		_arms[i].rotation.x = -0.26 * press + 0.17 * hop
		_arms[i].rotation.z = side * (0.26 * press - 0.16 * hop)
		_cheeks[i].scale = Vector3.ONE * (1.0 + 0.24 * press + 0.08 * hop)
