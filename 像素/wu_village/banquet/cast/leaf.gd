extends Node3D
const Supper := preload("../rules/supper.gd")
const Part := preload("../../actors/voxel_part.gd")
var pad: Part
var frog: Part
var mouth: Part
var _bounce := 0.0

func _init() -> void:
	pad = Part.new(self,"LeafDisc")
	for i in 15:
		var x := (i-7)*19.0
		var length := floorf(sqrt(Supper.LEAF_RADIUS*Supper.LEAF_RADIUS-x*x/10000.0)*10)*10
		var notch := maxf(0,3-absf(i-9))*27
		pad.box(x,4,-notch/2,19,8,2*length-notch,"38803a")
		pad.box(x,9,-notch/2,19,6,2*length-notch,"adcc39" if i%3 else "91ba3c")
		pad.box(x,13,-length+4,18,2,8,"e2eb65")
		pad.box(x,13,length-notch-4,18,2,8,"cce55e")
	for i in 12:
		var theta := i * TAU/12
		if i != 1:
			pad.box(sin(theta)*130,15,cos(theta)*130,14,3,14,"ffffc3")
	for x in [-1,1]:
		for i in 4:
			pad.box(x*(41+i*17),14,i*12-12,18,2,8,"699c3a")
	frog = Part.new(self,"LaughingFrog",Vector3(0,0.14,0))
	frog.box(0,23,0,63,46,49,"20865b")
	frog.box(0,19,24,45,32,10,"ffe294")
	frog.box(0,48,0,92,30,63,"469953")
	frog.box(0,55,0,88,24,65,"4fbc5d")
	mouth = Part.new(frog,"Laugh",Vector3(0,0.40,0.34))
	mouth.box(0,0,0,51,13,6,"512a36")
	mouth.box(0,-3,3,34,6,5,"ed7053")
	for s in [-1,1]:
		frog.box(27*s,67,4,29,26,39,"68d371")
		frog.box(27*s,71,19,25,22,15,"fff7cc")
		frog.box(27*s,71,28,13,18,6,"173733")
		frog.box(33*s,52,33,12,6,3,"ff9576")
		frog.box(43*s,14,-10,26,27,44,"1a6c41")
		frog.box(36*s,24,24,16,31,15,"56b572")
		frog.box(33*s,4,31,29,8,36,"ffc546")
	Part.finish(self)


func laugh() -> void:
	_bounce = 0.51


func move(now: float, delta: float) -> void:
	_bounce = maxf(0,_bounce-delta)
	var bounce := sin(_bounce/0.51*PI)
	pad.scale.y = 1.0 - 0.58*bounce
	frog.position.y = 0.14 + bounce*0.51
	frog.scale.y = 1.0+0.037*sin(now*6.1) - 0.23*sin(_bounce/0.51*TAU)
	mouth.scale.y = 0.55 + 1.8*bounce
