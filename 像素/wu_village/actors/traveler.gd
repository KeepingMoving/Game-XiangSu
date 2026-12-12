extends Node3D

const Rig := preload("res://wu_village/actors/human_rig.gd")
const Part := preload("res://wu_village/actors/voxel_part.gd")
const SKIN := "f1ae79"
const IVORY := "f4e5be"
const HAIR := "382832"
var _rig: Rig
var _bag: Part
var _beat := 0.0


func _init() -> void:
	_rig = Rig.new(self, "344664", "506480", "8b4935", "e5c99c")
	_shirt()
	_hair_and_face()
	_satchel()
	Part.finish(self)
	_process(0.0)


func _shirt() -> void:
	var coat := _rig.body
	coat.box(0, 2, 0, 44, 12, 30, "364560")
	coat.box(0, 6, 0, 45, 6, 31, "764032")
	coat.box(0, 6, -16, 8, 5, 1, "e7b25b")
	coat.box(0, 30, 0, 45, 43, 31, IVORY)
	coat.box(0, 12, 0, 46, 5, 32, "dac69e")
	coat.box(0, 31, -16, 3, 40, 1, "d5b691")
	coat.box(0, 51, 0, 38, 5, 29, IVORY)
	coat.box(0, 57, 0, 19, 12, 18, "c87954")
	coat.box(0, 54, 0, 27, 6, 26, "af4930")
	coat.box(-8, 49, -15, 13, 9, 4, "d45b37")
	coat.box(9, 48, -15, 14, 10, 5, "cb472e")
	coat.box(3, 44, -17, 10, 9, 4, "b1372a")
	for y: int in [19, 28, 37]:
		coat.box(0, y, -17, 2.5, 2.5, 1, "8f7856")
	for i: int in 2:
		var upper := _rig.arms[i]
		var lower := _rig.forearms[i]
		upper.box(0, -6, 0, 17, 23, 24, IVORY)
		upper.box(0, -19, 0, 18, 6, 25, "caa77d")
		upper.box(0, -16, 0, 18.5, 3, 25.5, "ead3a4")
		upper.box(0, -23, 0, 14, 8, 17, "dc885a")
		lower.box(0, -9, 0, 14, 21, 16, SKIN)
		lower.box(0, -23, -1, 15, 11, 16, SKIN)
		lower.box(0, -21, -10, 8, 7, 4, "fbc693")
	_rig.forearms[0].box(0, -15, 0, 15, 4, 17, "614031")
	_rig.forearms[0].box(-8, -15, 0, 2, 6, 6, "dbad58")


func _hair_and_face() -> void:
	var head := _rig.head
	head.box(0, 24, 0, 47, 43, 43, SKIN)
	head.box(0, 15, 0, 47.4, 21, 44, "f5b47e")
	head.box(0, 16, -23, 6, 5, 4, "d68d5d")
	head.box(-1, 10, -22.8, 9, 2, 2, "8f4634")
	head.box(-5.5, 11, -22.8, 2, 2, 2, "8f4634")
	for side: int in [-1, 1]:
		head.box(side * 24, 19, 0, 5, 11, 9, "e09268")
		head.box(side * 16, 15, -22.5, 7, 3, 2, "e38966")
		head.box(side * 11, 30, -22, 11, 3, 2, HAIR)
		_rig.eyes.box(side * 11, 0, -22, 6, 8, 2, "35252a")
		_rig.eyes.box(side * 11 - 1.4, 2, -23.2, 2.5, 2.5, 1, "fff3d3")
		head.box(side * 22, 34, -6, 7, 20, 32.2, HAIR)
		head.box(side * 22, 22, -14, 6, 8, 9, "49303a")
	head.box(0, 44, 0, 53, 20, 49, HAIR)
	head.box(1, 54, 3, 43, 6, 38, "4d3438")
	head.box(-9, 56, 0, 15, 6, 18, "513837")
	head.box(-16, 39, -23, 16, 16, 7, HAIR)
	head.box(-4, 43, -23, 9, 13, 7, "493238")
	head.box(13, 42, -22, 16, 13, 7, HAIR)
	head.box(0, 31, 15, 52.8, 25, 18.8, HAIR)
	head.box(0, 15, 17, 45, 15, 13, "2e2531")
	for i: int in 5:
		head.box(-20 + 10 * i, 24, 24.5, 8, [17, 13, 22, 15, 18][i], 2.5, "332630")
	head.box(8, 43, 24.5, 16, 5, 2, "4f363c")
	head.box(18, 40, 24.5, 5, 4, 2, "4f363c")
	head.box(-14, 49, 24.5, 12, 3, 1.5, "62403c")


func _satchel() -> void:
	var coat := _rig.body
	for step: int in 10:
		var x := 16 - step * 3.5
		var y := 51 - step * 4.4
		coat.box(x, y, 16.6, 9, 6, 3, "665436")
		coat.box(x, y, -18, 9, 6, 3, "765c3c")
	coat.box(16, 53, 0, 9, 4, 35, "665436")
	coat.box(4, 36, 18.5, 8, 6, 2, "c49652")
	coat.box(4, 36, 19.7, 5, 3, 1, "624639")
	_bag = Part.new(coat, "CanvasBag", Vector3(-0.162, 0.23, 0.197))
	_bag.box(0, -13, 0, 32, 24, 15, "48492c")
	_bag.box(0, -12, 1, 30, 23, 16, "6e7337")
	_bag.box(0, -8, 6, 32, 14, 9, "989442")
	_bag.box(0, -8, 11, 31, 11, 2, "83883b")
	_bag.box(0, -16, 12, 6, 10, 2, "74412c")
	_bag.box(0, -14, 13, 7, 5, 2, "efb457")
	_bag.box(9, -7, 12, 7, 6, 1, "f2d8a3")
	_bag.box(9, -7, 13, 4, 3, 1, "bb4737")
	_bag.box(-15, -7, 3, 4, 10, 3, "ae3d24")
	_bag.box(-15, -14, 3, 4, 6, 3, "dc5736")


func set_motion(speed: float) -> void:
	_rig.set_motion(speed)


func gesture(kind: String) -> void:
	_rig.gesture(kind)
	_beat = 0.0


func _process(delta: float) -> void:
	_beat += delta
	var crouch := _rig.weight("crouch", 1.9)
	var wedge := _rig.weight("wedge", 0.95)
	var reach := _rig.weight("reach", 0.85)
	var turn := _rig.weight("turn", 0.75)
	var knock := _rig.weight("knock", 0.85)
	_rig.pose(delta, crouch + 0.83 * wedge)
	var left := _rig.arms[0]
	var right := _rig.arms[1]
	left.rotation.x += reach * 1.15 + crouch * 0.32 + wedge * 0.75
	right.rotation.x += reach * 1.40 + crouch * 0.12 + knock * 0.65 + turn * (1.12 + 0.5 * sin(_beat * 9.0))
	right.rotation.z += turn * cos(_beat * 9.0) * 0.6
	_rig.forearms[1].rotation.x += knock * (0.63 + 0.37 * sin(_beat * 16.0)) - wedge * 0.36
	_rig.body.rotation.x -= 0.20 * reach + 0.24 * wedge
	_rig.head.rotation.x -= 0.35 * wedge + crouch * 0.45
	_bag.rotation.z = -0.14 + _rig.arms[0].rotation.x * 0.11
