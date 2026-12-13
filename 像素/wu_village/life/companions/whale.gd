extends Node3D
## G04 faces -X. The enclosing scene owns the bowl, and its centre is this root.

const MODEL := preload("models/whale.glb")
var mouth: Node3D
var _tail: Node3D
var _fountain: Node3D
var _stars: Node3D
var _eyes: Array[Node3D]
var _fins: Array[Node3D]


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	mouth = model.find_child("Mouth", true, false)
	_tail = model.find_child("Tail", true, false)
	_fountain = model.find_child("Fountain", true, false)
	_stars = model.find_child("Stars", true, false)
	for side in ["Far", "Near"]:
		_eyes.append(model.find_child("Eye" + side, true, false))
		_fins.append(model.find_child("Flipper" + side, true, false))


func move(now: float, resting: bool) -> void:
	var pulse := now * (1.17 if resting else 2.56)
	var lift := 0.13 if resting else 0.28
	_tail.rotation.z = lift * sin(pulse)
	_tail.rotation.x = lift * 0.57 * cos(pulse)
	_tail.rotation.y = 0.10 * sin(pulse * 0.83)
	_fountain.scale.y = (0.40 if resting else 0.82) + 0.26 * sin(pulse * 1.91)
	_fountain.rotation.x = 0.15 * sin(pulse * 1.39)
	_fountain.rotation.z = 0.13 * cos(pulse)
	_stars.position.y = 0.055 * sin(pulse * 1.35)
	var blink := smoothstep(0.025, 0.105, absf(fposmod(now + 0.45, 4.9) - 0.105))
	for i in 2:
		var side := float(i * 2 - 1)
		_fins[i].rotation.x = side * (0.08 + lift * sin(pulse + i * 0.72))
		_fins[i].rotation.z = 0.10 * cos(pulse + i * 0.54)
		_eyes[i].scale.y = lerpf(0.11, 1.0 if not resting else 0.74, blink)
