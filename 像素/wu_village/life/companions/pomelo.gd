extends Node3D
## G01 front is +Z. Only visual pivots move. Mouth is the fixed serving socket.

const MODEL := preload("models/pomelo.glb")
var mouth: Node3D
var _face: Node3D
var _eyes: Node3D
var _expression: Node3D
var _closed_lids: Node3D
var _tail: Node3D
var _arms: Array[Node3D]
var _cheeks: Array[Node3D]
var _antennae: Array[Node3D]


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	mouth = model.find_child("Mouth", true, false)
	_face = model.find_child("Face", true, false)
	_eyes = model.find_child("Eyes", true, false)
	_expression = model.find_child("Expression", true, false)
	_closed_lids = model.find_child("ClosedLids", true, false)
	_closed_lids.hide()
	_tail = model.find_child("Tail", true, false)
	for side in ["Left", "Right"]:
		_arms.append(model.find_child("Arm" + side, true, false))
		_cheeks.append(model.find_child("Cheek" + side, true, false))
		_antennae.append(model.find_child("Antenna" + side, true, false))


func move(now: float, holding: bool, snooze: bool) -> void:
	var breathe := sin(now * (2.0 if snooze else 3.0))
	_face.scale = Vector3(1.0 + 0.012 * breathe, 1.0 + 0.020 * breathe, 1.0)
	var blink := smoothstep(0.018, 0.10, absf(fposmod(now + 0.32, 4.52) - 0.10))
	_eyes.scale.y = 0.095 if snooze else lerpf(0.095, 1.0, blink)
	_eyes.visible = not snooze
	_closed_lids.visible = snooze
	_expression.scale.y = 0.54 if snooze else (1.18 if holding else 1.0)
	_tail.rotation.y = (0.12 if snooze else 0.29) * sin(now * 3.1)
	for i in 2:
		var side := float(i * 2 - 1)
		var stretch := 1.17 + 0.085 * breathe if holding and not snooze else 1.0
		_cheeks[i].scale = Vector3(stretch, 1.0 + (stretch - 1.0) * 0.58, 1.0)
		var reaching := holding and not snooze
		_arms[i].position.y = 0.436 if reaching else 0.468
		_arms[i].position.z = 0.095 if reaching else 0.008
		_arms[i].scale.y = 1.46 if reaching else 1.0
		_arms[i].rotation.x = -0.93 + 0.085 * sin(now * 4.0 + side) if reaching else -0.04 * breathe
		_arms[i].rotation.z = side * (0.19 if holding and not snooze else 0.05)
		_antennae[i].rotation.z = side * (0.24 if snooze else 0.045) + 0.11 * sin(now * 3.8 + side)
		_antennae[i].rotation.x = (0.24 if snooze else 0.07) + 0.06 * cos(now * 4.6 + side)
