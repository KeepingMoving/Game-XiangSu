extends Node3D
## A ginger tabby. Position and movement belong to the encounter, not to this rig.

const Part := preload("res://wu_village/actors/voxel_part.gd")
const FUR := "f79630"
const STRIPE := "a94a1e"
const CREAM := "fff1ce"

var _body: Part
var _head: Part
var _eyes: Part
var _jaw: Part
var _paws: Array[Part] = []
var _tail: Array[Part] = []
var _time := 0.0
var _phase := 0.0
var _motion := 0.0
var _speed := 0.0
var _gesture := ""
var _elapsed := 0.0


func _init() -> void:
	_body = Part.new(self, "VisualRoot")
	_body.box(0, 2, 0, 23, 18, 43, FUR)
	_body.box(0, -3, 0, 21, 11, 44, CREAM)
	_body.box(0, 10, 2, 19, 5, 34, "ed8325")
	for i: int in 3:
		_body.box(0, 10, -7 + i * 9, 20, 6, 4, STRIPE)
		_body.box(0, 6.5, -7 + i * 9, 23.5, 6 + i, 4, "c46123")
	_body.box(0, 2, -19, 21, 20, 8, CREAM)
	_body.box(0, 4, -20, 23, 4, 10, "cc2d25")
	_body.box(0, 1, -26, 5, 5, 4, "ffbb28")
	_body.box(0, 0.5, -28, 1, 2, 1, "794525")
	for i: int in 4:
		var paw := Part.new(self, "Paw%d" % i)
		paw.box(0, -5.5, 0, 7, 14, 9, FUR)
		paw.box(0, -12.0, -1, 8, 6, 11, CREAM)
		paw.box(0, -14, -1.5, 5, 2.4, 6, "ff9971")
		_paws.append(paw)
	_face()
	_tail.append(Part.new(_body, "Tail", Vector3(0, 0.065, 0.18)))
	for i: int in 4:
		if i > 0:
			_tail.append(Part.new(_tail.back(), "Band%d" % i, Vector3(0, 0.072, 0)))
		_tail[i].box(0, 3.1, 0, 7, 9, 7, [FUR, STRIPE, FUR, CREAM][i])
	Part.finish(self)
	_process(0.0)


func _face() -> void:
	_head = Part.new(_body, "Head", Vector3(0, 0.052, -0.213))
	_head.box(0, 6, -4, 29, 21, 21, FUR)
	_head.box(0, 8, -4, 27, 20, 20.8, FUR)
	_head.box(0, 0, -11, 20, 9.2, 9.8, CREAM)
	_head.box(0, 4, -14, 5, 8, 3, CREAM)
	_head.box(0, 1.5, -16, 3, 2.3, 2, "bb553d")
	_head.box(0, 16, -11, 3, 5, 9, STRIPE)
	_jaw = Part.new(_head, "Jaw", Vector3(0, -0.026, -0.14))
	_jaw.box(0, 0, 0, 8, 3, 4, "853b2f")
	_jaw.box(0, -1.5, 0, 11, 3, 5, CREAM)
	_eyes = Part.new(_head, "Eyes", Vector3(0, 0.067, -0.153))
	for side: int in [-1, 1]:
		_head.box(5 * side, 16, -11, 3, 4, 9, "c25c24")
		_head.box(10.5 * side, 18, -3, 8.3, 10, 7, FUR)
		_head.box(12 * side, 23, -3, 5, 4, 7.2, STRIPE)
		_head.box(11 * side, 20, -7, 5, 6, 2, "f18968")
		_head.box(side * 13, 3, -8, 5, 2.5, 15, STRIPE)
		_head.box(side * 14, -1, -8, 3, 2, 12, "c35b21")
		_head.box(side * 12, 0, -16.2, 12, 0.72, 0.7, "6c3d25")
		_head.box(side * 13, -2, -16, 10, 0.65, 0.7, "9c6239")
		_eyes.box(7 * side, 0, 0, 5, 6, 2, "332322")
		_eyes.box(7 * side + 1, 1, -1, 2, 2, 1, "fffbe2")


func set_motion(speed: float) -> void:
	_speed = clampf(speed, 0.0, 8.5)


func gesture(kind: String) -> void:
	_gesture = kind
	_elapsed = 0.0


func _process(delta: float) -> void:
	_time += delta
	_elapsed += delta
	var weight := smoothstep(0.0, 0.13, _elapsed) * (1 - smoothstep(0.80, 1.20, _elapsed))
	var meow := weight if _gesture == "meow" else 0.0
	var rub := weight if _gesture == "rub" else 0.0
	var walking := weight if _gesture == "walk" else 0.0
	_motion = move_toward(_motion, maxf(walking, minf(1.0, _speed)), 6.0 * delta)
	_phase += delta * (10 + _speed * 2)
	_body.position = Vector3(0.045 * rub, 0.17 + 0.008 * sin(2 * _phase) * _motion, 0.0)
	_body.rotation.z = -0.16 * rub
	_head.rotation = Vector3(0.095 + 0.3 * meow, 0.21 * sin(2.3 * _time), 0.4 * rub)
	_eyes.scale.y = 0.1 if fmod(_time, 4.1) > 3.95 or rub > 0.6 else 1.0
	_jaw.position.y = -0.026 - 0.017 * meow
	_jaw.scale.y = 1 + meow
	for i: int in 4:
		var side := 1.0 if i % 2 else -1.0
		var front := -1.0 if i < 2 else 1.0
		var angle := _phase + (PI if side * front < 0 else 0.0)
		var extend := 0.0
		if i == 1:
			extend = (1.0 - _motion) * maxf(meow, maxf(0.0, cos(3.1 * _time)))
		var step := 0.06 * _motion * maxf(sin(angle), 0.0)
		_paws[i].position = Vector3(0.071 * side, 0.152 + step, front * 0.154 - 0.096 * extend)
		_paws[i].rotation.x = cos(angle) * 0.65 * _motion + 1.14 * extend
	_tail[0].rotation.x = 0.78 + 0.09 * sin(_time * 3.0)
	for i: int in _tail.size():
		_tail[i].rotation.z = 0.24 * sin(_time * 3.2 - i * 0.65)
		if i > 0:
			_tail[i].rotation.x = -0.17 - i * 0.12
