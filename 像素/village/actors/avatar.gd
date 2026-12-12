extends Node3D
## Local -Z faces forward. The gameplay owner moves and turns the root.
## All motion below VisualRoot is cosmetic and can be replaced independently.

const Parts := preload("res://village/actors/avatar_parts.gd")
const CHEER_SECONDS := 1.35

var _waist: Node3D
var _head: Node3D
var _eyes: MeshInstance3D
var _bag: MeshInstance3D
var _scarf: MeshInstance3D
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []

var _elder: bool = false
var _age: float = 0.0
var _step: float = 0.0
var _speed: float = 0.0
var _gait: float = 0.0
var _airborne: bool = false
var _lift: float = 0.0
var _cheer: float = CHEER_SECONDS


func setup(elder: bool) -> void:
	if _waist != null:
		return
	_elder = elder
	var visual: Node3D = _joint(self, "VisualRoot", Vector3.ZERO)
	_waist = _joint(visual, "Waist", Vector3(0, 0.64, 0))
	_head = _joint(_waist, "Head", Vector3(0, 0.57, -0.016))
	Parts.body(_waist, elder)
	_eyes = Parts.face(_head, elder)
	if not elder:
		_scarf = Parts.scarf(_waist)
		_scarf.position = Vector3(-0.19, 0.47, 0.194)
		_bag = Parts.bag(_waist)
		_bag.position = Vector3(0, 0.285, 0.392)
		_bag.hide()
	for side: int in [-1, 1]:
		var suffix: String = "Right" if side < 0 else "Left"
		var arm_x: float = 0.346 if elder else 0.316
		var shoulder: Node3D = _joint(_waist, "Shoulder" + suffix, Vector3(side * arm_x, 0.46, 0))
		var elbow: Node3D = _joint(shoulder, "Elbow", Vector3(0, -0.267, 0))
		Parts.arm(shoulder, elbow, elder)
		_shoulders.append(shoulder)
		_elbows.append(elbow)
		var hip: Node3D = _joint(visual, "Hip" + suffix, Vector3(side * 0.119, 0.64, 0))
		var knee: Node3D = _joint(hip, "Knee", Vector3(0, -0.28, 0))
		Parts.leg(hip, knee, elder)
		_hips.append(hip)
		_knees.append(knee)


func set_motion(speed: float, airborne: bool) -> void:
	_speed = maxf(0, speed)
	_airborne = airborne


func set_bag(visible_bag: bool) -> void:
	if _bag != null:
		_bag.visible = visible_bag
		_scarf.visible = not visible_bag


func celebrate() -> void:
	_cheer = 0.0


func _joint(parent: Node3D, joint_name: StringName, offset: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = joint_name
	node.position = offset
	parent.add_child(node)
	return node


func _process(delta: float) -> void:
	if _waist == null:
		return
	_age += delta
	_cheer = minf(_cheer + delta, CHEER_SECONDS)
	var cheer: float = smoothstep(0.0, 0.25, _cheer) * (1.0 - smoothstep(0.96, CHEER_SECONDS, _cheer))
	var breath: float = sin(_age * 2.65)
	var sprint: float = smoothstep(5.4, 8.5, _speed)
	_gait = move_toward(_gait, clampf(_speed / 3.4, 0, 1), delta * 9.0)
	_lift = move_toward(_lift, 1.0 if _airborne else 0.0, delta * 7.5)
	var walk: float = _gait * (1.0 - _lift)
	_step = fposmod(_step + delta * walk * (6.0 + _speed * 1.41), TAU)
	var swing: float = sin(_step) * walk
	var bounce: float = (0.029 + 0.018 * sprint) * absf(cos(_step)) * walk
	var packed: bool = _bag != null and _bag.visible
	_waist.position.y = 0.64 + breath * 0.008 + bounce + 0.023 * cheer
	_waist.rotation.x = -walk * (0.092 + sprint * 0.126) - (0.1 if packed else 0.0)
	_waist.rotation.y = -swing * 0.146
	_waist.rotation.z = 0.035 * swing
	_head.rotation.x = -_waist.rotation.x * 0.66 + 0.016 * breath + 0.095 * cheer
	_head.rotation.y = 0.086 * sin(_age * 1.11) * (1.0 - walk) + 0.108 * swing
	_head.rotation.z = breath * 0.02
	var blink: float = fposmod(_age + (0.63 if _elder else 0.0), 3.42)
	_eyes.scale.y = 0.14 if blink > 3.275 else 1.0
	if _bag != null:
		_bag.rotation.z = 0.064 * swing
		_bag.position.y = 0.292 - 0.018 * walk * cos(_step * 2.0)
		_scarf.rotation.x = -0.17 - 0.042 * breath - _gait * (0.41 + sprint * 0.48)
		_scarf.rotation.z = -0.19 - 0.09 * sin(3.0 * _step) * walk
	for i: int in range(2):
		var side: float = -1.0 if i == 0 else 1.0
		# Lift only the recovering knee. Opposing shoulders balance the stride.
		var fold: float = maxf(0, side * cos(_step)) * walk * (0.78 + sprint * 0.37)
		_hips[i].rotation.x = side * swing * (0.57 + sprint * 0.22) + 0.52 * fold + _lift * (0.32 + side * 0.45)
		_knees[i].rotation.x = -fold - 0.66 * _lift
		var raised: float = cheer if i == 1 else 0.0
		_shoulders[i].position.y = 0.46 + raised * 0.175
		var arm: float = -side * swing * (0.54 + sprint * 0.19) - 0.10
		_shoulders[i].rotation.x = lerpf(arm, 2.92, raised)
		_shoulders[i].rotation.z = side * (0.075 + 0.024 * breath + _lift * 0.85)
		_elbows[i].rotation.x = lerpf(0.23 + 0.53 * walk, 0.17, raised)
