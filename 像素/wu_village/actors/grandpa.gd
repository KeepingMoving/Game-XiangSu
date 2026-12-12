extends Node3D
## Wu Youfu. The world owns the cargo. This actor only supplies its lifting pose.

const Rig := preload("res://wu_village/actors/human_rig.gd")
const Part := preload("res://wu_village/actors/voxel_part.gd")
const NAVY := "244868"
const DENIM := "346082"
const SKIN := "db8e59"
const SILVER := "f8e8c4"

var _rig: Rig
var _bowl: Part
var _mouth: Part
var _carry := true
var _time := 0.0


func _init() -> void:
	_rig = Rig.new(self, "252e4c", "444f69", "2b2330", "d4c7a4")
	_jacket()
	_expression()
	_enamel()
	Part.finish(self)
	_process(0.0)


func _jacket() -> void:
	var coat := _rig.body
	coat.box(0, 26, 0, 49, 52, 40, NAVY)
	coat.box(0, 22, -3, 50, 33, 39, "284e71")
	coat.box(0, 3, 0, 50, 6, 41, "203c5b")
	coat.box(0, 55, 0, 34, 7, 34, DENIM)
	coat.box(0, 59, 0, 22, 6, 19, SKIN)
	coat.box(-1, 26, -22, 4, 50, 4, DENIM)
	for y: int in [11, 23, 35, 47]:
		coat.box(-1, y, -24, 13, 2, 2, "88a5aa")
		coat.box(-3, y, -25.5, 4, 3.5, 2, "e2cba7")
	coat.box(-15, 37, -23, 12, 10, 2, "315777")
	coat.box(-15, 42, -24, 12, 2, 2, "80a4af")
	coat.box(-17, 45, -23, 3, 4, 2, "ce5535")
	for i: int in 2:
		var sleeve := _rig.arms[i]
		var hand := _rig.forearms[i]
		sleeve.box(0, -8, 0, 19, 29, 26, NAVY)
		sleeve.box(0, -22, 0, 18, 11, 24, "23415b")
		hand.box(0, -7, 0, 18, 18, 21, NAVY)
		hand.box(0, -13, 0, 19, 7, 22, DENIM)
		hand.box(0, -17, 0, 18, 4, 21, "e5d2a3")
		hand.box(0, -24, -2, 16, 14, 17, SKIN)
		if i == 0:
			hand.box(2, -31, 0, 18, 5, 18, "eea364")
		hand.box(0, -23, -11, 7, 9, 4, "f7af6f")


func _expression() -> void:
	var head := _rig.head
	head.position += Vector3(0.025, -0.025, 0)
	head.box(0, 25, 0, 50, 48, 43.5, SKIN)
	head.box(0, 16, -3, 51, 24, 40, "ec9e61")
	head.box(0, 21, -23, 7, 10, 5, "cf714a")
	head.box(0, 17, -26, 11, 6, 5, "ee9555")
	head.box(0, 7, -18, 19, 9, 12.4, SILVER)
	head.box(0, 3, -19, 11, 9, 10, "ffeccc")
	for side: int in [-1, 1]:
		head.box(25 * side, 20, -1, 8, 14, 11, "ca744d")
		head.box(25 * side, 35, 0, 5, 20, 39.5, "dfceb3")
		head.box(24 * side, 39, -12, 6, 11, 12, SILVER)
		head.box(20 * side, 41, -20, 9, 10, 8, "dfceb3")
		head.box(18 * side, 24, -23, 6, 2, 2, "b36645")
		head.box(17 * side, 17, -24, 8, 4, 2, "df774c")
		head.box(10 * side, 32, -24.2, 15, 4, 5, SILVER)
		head.box(6 * side, 34, -24.4, 7, 4, 5, SILVER)
		head.box(17 * side, 30, -24, 4, 4, 4, SILVER)
		_rig.eyes.box(11 * side, 3, -23, 9, 6, 3, "fff2cb")
		_rig.eyes.box(11 * side + 1.5, 2, -25, 5, 6, 2, "3a2a30")
		head.box(6 * side, 13, -25.25, 12, 5, 5, SILVER)
		head.box(11 * side, 11, -25, 5, 6, 5, "e6d9b9")
	_mouth = Part.new(head, "Mouth", Vector3(0, 0.092, -0.253))
	_mouth.box(0, 0, 0, 14, 2.4, 2, "773930")
	head.box(0, 30, 16, 53, 31, 17, "dfceb3")
	head.box(0, 22, 22, 45, 22, 8, SILVER)
	head.box(0, 48, 0, 57, 13, 52, "26374d")
	head.box(0, 55, 1, 54, 9, 47, "344960")
	head.box(0, 61, 3, 43, 5, 34, "40516b")
	head.box(0, 64, 4, 7, 3, 7, "24324a")
	head.box(0, 44, -26, 48, 4, 18, "1c2d44")
	head.box(0, 44, -35, 39, 4, 5, "29425f")
	head.box(-15, 46, -33, 11, 1, 8, "567faa")
	for i: int in 3:
		head.box(-19 + i * 4, 44, -37.6, 1.5, 4, 1, "95cddd")


func _enamel() -> void:
	_bowl = Part.new(_rig.forearms[1], "TofuPudding", Vector3(0.01, -0.266, -0.085))
	_bowl.box(0, 1, 0, 16, 3, 16, "2c616c")
	_bowl.box(0, 6, 0, 22, 8, 22, "fdf1d1")
	_bowl.box(0, 10, 0, 28, 6, 23, "fff8e0")
	_bowl.box(0, 10, 0, 23, 6, 28, "fff8e0")
	_bowl.box(0, 13, 0, 29, 2, 24, "b52a1d")
	_bowl.box(0, 13, 0, 24, 2, 29, "b52a1d")
	_bowl.box(0, 14, 0, 24, 1.5, 23, "e4a14b")
	for i: int in 5:
		_bowl.box((i % 3) * 6 - 6, 15, 4 - (i % 2) * 9, 6, 2, 6, "ffeec1")
	_bowl.box(-3, 16, -6, 3, 1, 2.5, "559c35")
	_bowl.box(5, 16, 1, 2, 1, 4, "558e2b")
	for side: int in [-1, 1]:
		_bowl.box(0, 9, 14 * side, 9, 3, 2, "db4533")
		_bowl.box(0, 9, 14 * side, 3, 7, 2, "db4533")
		_bowl.box(0, 9, 15 * side, 2, 2, 1, "ffbc4e")


func set_carrying(value: bool) -> void:
	_carry = value
	_process(0.0)


func hand_position(radius: float = 0.65) -> Vector3:
	return Vector3(-0.68, _rig.body.position.y + 0.93 + radius, -0.05)


func set_motion(speed: float) -> void:
	_rig.set_motion(speed)


func gesture(kind: String) -> void:
	_rig.gesture(kind)
	_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_rig.pose(delta)
	var speak := _rig.weight("speak", 1.5)
	var point := _rig.weight("point", 1.6)
	var knock := _rig.weight("knock", 0.82)
	var nod := 0.08 * sin(12.0 * _time) * speak
	var tilt := 1.0 if _carry else 0.12
	_rig.head.rotation = Vector3(-0.32 * tilt + nod, -0.35 * tilt + 0.30 * point, -0.08 * tilt)
	_mouth.scale.y = 1.0 + (1.0 + sin(19.0 * _time)) * speak
	var left := _rig.arms[0]
	var right := _rig.arms[1]
	if _carry:
		left.rotation = Vector3(0, 0, -2.18)
		_rig.forearms[0].rotation = Vector3(0.09, 0, -0.69)
	else:
		left.rotation.z -= point * 1.33
		left.rotation.x += point * 0.2 + speak * 0.35
		_rig.forearms[0].rotation.x += speak * 0.65
	right.rotation = Vector3(0.36 + speak * 0.19, 0, 0.04)
	_rig.forearms[1].rotation.x = PI / 2 - right.rotation.x + sin(16.0 * _time) * knock * 0.16
	_bowl.basis = (_rig.body.basis * right.basis * _rig.forearms[1].basis).inverse()
