extends Node3D
## One articulated cheek on either side, mouth centre relative to the feet.
const Part := preload("../../actors/voxel_part.gd")
const MOUTH := Vector3(0,0.53,0.43)
const Supper := preload("../rules/supper.gd")
var _cheeks: Array[Part] = []
var _legs: Array[Part] = []
var _stalks: Array[Part] = []
var _blink: Part
var _release := 0.0
var _full := false

func _init() -> void:
	position = Supper.CAT
	var head := Part.new(self,"Pomelo")
	head.box(0,65,-7,77,81,72,"87c42e")
	head.box(0,74,0,85,54,74,"abd92a")
	head.box(0,59,9,77,41,62,"ddea42")
	head.box(0,39,15,53,26,51,"ffff96")
	head.box(0,107,-4,57,9,49,"dbf733")
	head.box(0,60,42,10,6,5,"463123")
	head.box(0,55,43,4,6,5,"4b281a")
	_blink = Part.new(head,"Blink",Vector3(0,0.76,0.39))
	for s: int in [-1,1]:
		head.box(7*s,51,42,14,5,5,"472311")
		head.box(13*s,55,42,4,6,5,"472311")
		head.box(34*s,102,-3,24,22,37,"93cb25")
		head.box(39*s,115,-3,14,11,25,"cee828")
		head.box(35*s,105,17,11,12,6,"f9a352")
		head.box(9*s,89,38,6,5,7,"6d9223")
		_blink.box(21*s,0,0,12,21,6,"263219")
		_blink.box(21*s-2,5,4,5,7,4,"ffffff")
		var stalk := Part.new(head,"Feelers",Vector3(0.12*s,1.08,0.03))
		stalk.box(0,17,0,5,40,5,"588920")
		stalk.box(0,40,0,17,19,19,"cdef22")
		stalk.box(0,40,0,22,11,15,"9bcc1a")
		stalk.box(-3,47,7,6,6,6,"fff49d")
		_stalks.append(stalk)
		var cheek := Part.new(head,"Cheek",Vector3(0.56*s,0.59,0.07))
		cheek.box(0,0,0,34,62,53,"9acf18")
		cheek.box(0,0,5,55,32,53,"ade115")
		cheek.box(0,1,14,47,46,46,"dfed39")
		cheek.box(0,4,36,36,31,11,"f6f87b")
		cheek.box(0,7,42,21,9,3,"ffa268")
		cheek.box(-6,23,22,12,6,11,"fcffae")
		_cheeks.append(cheek)
		var paw := Part.new(head,"Paw",Vector3(0.19*s,0.32,0.08))
		paw.box(0,-13,0,20,28,24,"6eb32c")
		paw.box(0,-25,4,25,14,29,"a0cd21")
		paw.box(0,-23,19,17,8,6,"f9e966")
		_legs.append(paw)
	Part.finish(self)


func follow(game, now: float, delta: float) -> void:
	var holding: bool = game.mode == "cat"
	if holding:
		# Keep puffed cheeks visible from a free camera without displacing the catch.
		var camera := get_viewport().get_camera_3d()
		rotation.y = 0
		if camera and camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
			var local_eye: Vector3 = get_parent_node_3d().to_local(camera.global_position)
			var facing: Vector3 = local_eye - game.ball
			rotation.y = atan2(facing.x,facing.z)
		scale = Vector3.ONE
		position = game.ball - basis * MOUTH
		_release = 0.0
	else:
		if _full: _release = 0.22
		# Return at home instead of flying through houses across the village.
		position = Supper.CAT + Vector3(0.14*sin(now*1.2),0.0,0.07*cos(now*1.2))
		_release = maxf(0.0,_release-delta)
		scale = Vector3.ONE * lerpf(1.0,0.16,smoothstep(0.0,0.22,_release))
		rotation.y = PI - 0.24 + 0.11*cos(now*1.2)
	_full = holding
	_blink.scale.y = 0.15 if fmod(now,3.7)>3.5 else 1.0
	for i in 2:
		var s := i*2-1
		var swell := (1.76 if holding else 1.0) + sin(now*9.0)*0.035
		_cheeks[i].scale = Vector3(swell,swell,1)
		_cheeks[i].position.x = (0.72 if holding else 0.56) * s
		_stalks[i].rotation.z = -s*0.44 + 0.22*sin(now*4.1)
		_legs[i].rotation.x = 0.44*s*sin(now*8.0)
