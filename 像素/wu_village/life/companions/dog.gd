extends Node3D
## Feed metre/second speed and the upcoming normalized turn. Props attach to Mouth.

const MODEL := preload("models/dog.glb")
const GAIT_ORDER := ["FrontLeft", "HindRight", "FrontRight", "HindLeft"]
const LEG_HEIGHT := 0.493
var head: Node3D
var mouth: Node3D
var ears: Array[Node3D]
var _eyes: Node3D
var _tail: Node3D
var _legs: Array[Node3D]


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
	var pace := clampf(speed / 8.0, 0.0, 1.0)
	var angle := clampf(turn, -1.0, 1.0)
	var cycle := now * lerpf(6.0, 14.5, pace)
	for i in _legs.size():
		var phase := cycle + (PI if i >= 2 else 0.0) + (0.31 if i % 2 else 0.0)
		_legs[i].rotation.x = 0.52 * pace * cos(phase)
		_legs[i].position.y = LEG_HEIGHT + maxf(0.0, sin(phase)) * 0.112 * pace
	head.rotation = Vector3(0.039 * sin(cycle) * pace, 0.21 * angle,
			(0.17 + 0.095 * sin(now * 2.32)) if waiting else -0.055 * angle)
	for i in 2:
		var side := float(i * 2 - 1)
		ears[i].rotation.x = -0.19 * pace + 0.13 * sin(cycle + side) * pace
		ears[i].rotation.z = side * (0.095 + 0.075 * pace) + 0.37 * angle
	_eyes.scale.y = 0.12 if fposmod(now + 0.41, 4.6) < 0.125 else 1.0
	_tail.rotation.y = sin(now * (6.2 + 4.6 * pace)) * (0.38 + 0.17 * pace)
	_tail.rotation.z = 0.085 * cos(cycle)
