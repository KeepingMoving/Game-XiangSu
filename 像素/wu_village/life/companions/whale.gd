extends Node3D
## G04 faces -X. The enclosing scene owns the bowl, and its centre is this root.

const MODEL := preload("models/whale.glb")
const MAX_POSE_STEP_S := 0.1
const REST_TRANSITION_PER_S := 4.8
var mouth: Node3D
var _tail: Node3D
var _fountain: Node3D
var _stars: Node3D
var _eyes: Array[Node3D]
var _fins: Array[Node3D]
var _sample_time := -INF
var _rest_amount := 0.0
# Keep this phase unwrapped because spray and stars apply independent multipliers.
var _phase := 0.0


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
	var target_rest := 1.0 if resting else 0.0
	if is_inf(_sample_time):
		_rest_amount = target_rest
		_phase = now * 2.56
	else:
		var dt := clampf(now - _sample_time, 0.0, MAX_POSE_STEP_S)
		var next_rest := move_toward(_rest_amount, target_rest, REST_TRANSITION_PER_S * dt)
		_phase += dt * lerpf(2.56, 1.17, 0.5 * (_rest_amount + next_rest))
		_rest_amount = next_rest
	_sample_time = now
	var lift := lerpf(0.28, 0.13, _rest_amount)
	_tail.rotation.z = lift * sin(_phase)
	_tail.rotation.x = lift * 0.57 * cos(_phase)
	_tail.rotation.y = 0.10 * sin(_phase * 0.83)
	_fountain.scale.y = lerpf(0.82, 0.40, _rest_amount) + 0.26 * sin(_phase * 1.91)
	_fountain.rotation.x = 0.15 * sin(_phase * 1.39)
	_fountain.rotation.z = 0.13 * cos(_phase)
	_stars.position.y = 0.055 * sin(_phase * 1.35)
	var blink := smoothstep(0.025, 0.105, absf(fposmod(now + 0.45, 4.9) - 0.105))
	for i in 2:
		var side := float(i * 2 - 1)
		_fins[i].rotation.x = side * (0.08 + lift * sin(_phase + i * 0.72))
		_fins[i].rotation.z = 0.10 * cos(_phase + i * 0.54)
		_eyes[i].scale.y = lerpf(0.11, lerpf(1.0, 0.74, _rest_amount), blink)
