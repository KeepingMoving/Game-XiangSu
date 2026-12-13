extends Node3D
## Feed metre/second speed and the upcoming normalized turn. Props attach to Mouth.

const MODEL := preload("models/dog.glb")
const GAIT_ORDER := ["FrontLeft", "HindRight", "FrontRight", "HindLeft"]
const LEG_HEIGHT := 0.493
const MAX_POSE_STEP_S := 0.1
const PACE_CHANGE_PER_S := 4.2
var head: Node3D
var mouth: Node3D
var ears: Array[Node3D]
var _eyes: Node3D
var _tail: Node3D
var _legs: Array[Node3D]
var _sample_time := -INF
var _pace := 0.0
var _stride_phase := 0.0
var _tail_phase := 0.0


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	head = model.find_child("Head", true, false)
	mouth = head.find_child("Mouth", true, false)
	_eyes = head.find_child("DogEyes", true, false)
	_tail = model.find_child("DogTail", true, false)
	for side in ["Left", "Right"]:
		ears.append(head.find_child("Ear" + side, true, false))
	for leg in GAIT_ORDER:
		_legs.append(model.find_child("Leg" + leg, true, false))


func move(now: float, speed: float, turn: float, waiting: bool) -> void:
	var target_pace := clampf(speed / 8.0, 0.0, 1.0)
	if is_inf(_sample_time):
		_pace = target_pace
		_stride_phase = fposmod(now * 6.0, TAU)
		_tail_phase = fposmod(now * 6.2, TAU)
	else:
		var dt := clampf(now - _sample_time, 0.0, MAX_POSE_STEP_S)
		var next_pace := move_toward(_pace, target_pace, PACE_CHANGE_PER_S * dt)
		var mean_pace := 0.5 * (_pace + next_pace)
		_stride_phase = fposmod(_stride_phase + dt * lerpf(6.0, 14.5, mean_pace), TAU)
		_tail_phase = fposmod(_tail_phase + dt * lerpf(6.2, 10.8, mean_pace), TAU)
		_pace = next_pace
	_sample_time = now
	var angle := clampf(turn, -1.0, 1.0)
	for i in _legs.size():
		var phase := _stride_phase + (PI if i >= 2 else 0.0) + (0.31 if i % 2 else 0.0)
		_legs[i].rotation.x = 0.52 * _pace * cos(phase)
		_legs[i].position.y = LEG_HEIGHT + maxf(0.0, sin(phase)) * 0.112 * _pace
	head.rotation = Vector3(0.039 * sin(_stride_phase) * _pace, 0.21 * angle,
			(0.17 + 0.095 * sin(now * 2.32)) if waiting else -0.055 * angle)
	for i in 2:
		var side := float(i * 2 - 1)
		ears[i].rotation.x = -0.19 * _pace + 0.13 * sin(_stride_phase + side) * _pace
		ears[i].rotation.z = side * (0.095 + 0.075 * _pace) + 0.37 * angle
	_eyes.scale.y = 0.12 if fposmod(now + 0.41, 4.6) < 0.125 else 1.0
	_tail.rotation.y = sin(_tail_phase) * (0.38 + 0.17 * _pace)
	_tail.rotation.z = 0.085 * cos(_stride_phase)
