extends Node3D
## The root is the moving bowl centre. The sky guest carries it ahead of its snout.
const Part := preload("../../actors/voxel_part.gd")
var tail: Part
var fin: Part
var fountain: Part
var eye: Part

func _init() -> void:
	var body := Part.new(self,"CloudWhale",Vector3(1.96,0.1,-1.39))
	body.box(29,4,0,229,144,150,"2398aa")
	body.box(18,3,0,192,155,158,"58bccc")
	body.box(10,-29,0,207,94,157,"237f96")
	body.box(7,-63,0,179,51,168,"fff0b8")
	body.box(21,-79,0,126,31,138,"ffe0aa")
	body.box(147,4,0,92,114,120,"2989a8")
	body.box(201,5,0,59,79,78,"2998ae")
	body.box(240,9,0,35,52,55,"3aa6bd")
	body.box(35,81,0,113,13,123,"72d2d1")
	# Dark dorsal speckles and warm throat pleats are visible in side view.
	for i in 4:
		body.box(-83,3,(-1.5+i)*25,8,11,13,"82d8d6")
		body.box(-54+i*35,-88,0,5,6,81,"cda56e")
	body.box(89,98,-36,36,40,26,"16869c")
	body.box(107,119,-36,24,12,20,"4ec1c6")
	body.box(-88,-13,0,34,51,127,"48b3bf")
	body.box(-81,-44,0,51,16,122,"233644")
	body.box(-76,-58,0,69,18,129,"ffefca")
	eye = Part.new(body,"Eyes",Vector3(-0.38,0.14,0))
	for side in [-1,1]:
		eye.box(0,0,side*82,28,29,8,"123045")
		eye.box(-4,6,side*87,8,8,3,"ffffff")
		body.box(-66,-8,side*82,23,9,4,"ffad8d")
		body.box(-48,-33,side*86,51,7,3,"193f5b")
		body.box(-21,-27,side*86,6,14,4,"193f5b")
		body.box(16,34,side*80,24,10,4,"b3eeea")
		body.box(28,47,side*80,13,16,4,"b3eeea")
		body.box(55,48,side*80,18,8,4,"b3eeea")
		body.box(141,17,side*62,13,16,4,"a4eee3")
		body.box(159,32,side*62,10,8,4,"a4eee3")
		for i in 3:
			body.box(-47+21*i,-68,side*85,6,27,3,"ebc697")
	fin = Part.new(body,"Flipper",Vector3(0.50,-0.17,0.73))
	fin.box(23,0,17,72,26,48,"176380")
	fin.box(56,0,34,55,20,40,"2385a8")
	fin.box(89,0,57,29,15,20,"65ccd6")
	tail = Part.new(body,"Tail",Vector3(2.45,0.05,0))
	tail.box(18,6,0,48,32,39,"2c95ab")
	for side in [-1,1]:
		tail.box(39,11,side*35,56,22,56,"1c8aa4")
		tail.box(60,18,side*67,53,17,34,"39b0c3")
		tail.box(79,22,side*85,27,13,18,"72d7d8")
	fountain = Part.new(body,"Spout",Vector3(0.1,0.9,0))
	fountain.box(0,15,0,11,36,11,"86eceb")
	for side in [-1,1]:
		fountain.box(side*12,31,0,11,21,11,"b5ffef")
		fountain.box(side*24,40,0,15,9,11,"e9fffa")
		fountain.box(side*39,31,0,8,12,9,"8beaff")
		fountain.box(side*47,17,0,6,6,9,"f5ffff")
	# Two short cords support the tray.
	for i in 12:
		body.box(-83-i*8,-51+i*1.7,33+i*7,12,8,12,"db9b49")
	Part.finish(self)


func move(now: float, resting: bool) -> void:
	tail.rotation.z = 0.26 + 0.49*sin(now*3.8)
	tail.rotation.x = 0.27*cos(now*3.8)
	fin.rotation.z = -0.33 + 0.27*cos(now*2.8)
	fountain.scale.y = (1.18 if resting else 0.68) * (1.0+0.16*cos(now*7.0))
	eye.scale.y = 0.16 if fmod(now+0.7,4.8)<0.18 else 1.0
