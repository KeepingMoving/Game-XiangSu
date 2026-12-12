extends Node3D
## Shared articulated rig. Foot contacts use two equal length leg segments.

const Part := preload("res://wu_village/actors/voxel_part.gd")
const SEGMENT := 0.25
var body: Part
var head: Part
var eyes: Part
var arms: Array[Part] = []
var forearms: Array[Part] = []
var _legs: Array[Part] = []
var _shins: Array[Part] = []
var _shoes: Array[Part] = []
var _clock := 0.0
var _phase := 0.0
var _stride := 0.0
var _speed := 0.0
var _action := ""
var _elapsed := 0.0


func _init(parent: Node3D, trousers: String, hem: String, leather: String, sole: String) -> void:
	name = "VisualRoot"
	parent.add_child(self)
	body = Part.new(self, "Chest")
	head = Part.new(body, "Head", Vector3(0, 0.60, -0.015))
	eyes = Part.new(head, "Eyes", Vector3(0, 0.218, 0))
	for side: int in [-1, 1]:
		var label := "Left" if side < 0 else "Right"
		var arm := Part.new(body, label + "Shoulder", Vector3(0.30 * side, 0.455, 0))
		arms.append(arm)
		forearms.append(Part.new(arm, "Elbow", Vector3(0, -0.255, 0)))
		var leg := Part.new(self, label + "Hip")
		var shin := Part.new(leg, "Knee", Vector3(0, -SEGMENT, 0))
		var shoe := Part.new(shin, "Shoe", Vector3(0, -SEGMENT, 0))
		_legs.append(leg)
		_shins.append(shin)
		_shoes.append(shoe)
		leg.box(0, -9, 0, 20, 30, 22, trousers)
		leg.box(10 * side, -7, 1, 1, 14, 15, hem)
		shin.box(0, -10, 0, 18, 27, 20, trousers)
		shin.box(0, -18, 0, 19, 6, 21, hem)
		shoe.box(0, -2, -3.5, 19, 10, 29, leather)
		shoe.box(0, -5, -17, 19, 5, 6, leather)
		shoe.box(0, -8.5, -4.5, 19.5, 3, 31, sole)
		shoe.box(0, 3.4, -11, 12, 1.2, 4, hem)


func set_motion(speed: float) -> void:
	_speed = clampf(speed, 0.0, 9.0)


func gesture(kind: String) -> void:
	_action = kind
	_elapsed = 0.0


func weight(kind: String, duration: float) -> float:
	if _action != kind or _elapsed >= duration:
		return 0
	var t := _elapsed / duration
	return smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.68, 1.0, t))


func pose(delta: float, squat: float = 0.0) -> void:
	_elapsed += delta
	_clock += delta
	_stride = move_toward(_stride, clampf(_speed / 5.5, 0, 1.32), delta * 8.0)
	_phase = fmod(_phase + delta * (6.8 + _speed * 1.25), TAU)
	var swing := sin(_phase) * _stride
	var hip_y := 0.598 - 0.085 * swing * swing - squat * 0.30
	var hip_z := squat * 0.12
	body.position = Vector3(0.025 * swing, hip_y + sin(3.3 * _clock) * 0.006, hip_z)
	body.rotation = Vector3(-0.09 * _stride - squat * 0.48, 0.12 * swing, -0.035 * swing)
	head.rotation = Vector3(0.05 * _stride + squat * 0.14, -0.11 * swing, 0)
	eyes.scale.y = 0.12 if fmod(_clock, 3.7) > 3.56 else 1.0
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		arms[i].rotation = Vector3(-0.60 * swing * side, 0, 0.095 * side)
		forearms[i].rotation.x = 0.12 + 0.36 * _stride
		_legs[i].position = Vector3(side * 0.113, hip_y, hip_z)
		var forward := 0.25 * swing * side + hip_z
		var lift := maxf(cos(_phase) * side, 0.0) * 0.13 * _stride
		var drop := hip_y - 0.10 - lift
		var bend := acos(clampf(Vector2(forward, drop).length() / (2.0 * SEGMENT), 0.0, 1.0))
		var angle := atan2(forward, drop)
		_legs[i].rotation.x = angle + bend
		_shins[i].rotation.x = -2.0 * bend
		_shoes[i].rotation.x = bend - angle - lift * 1.3
