extends Node3D
## Steel platform. The hero stands on top of both rolls when Grandpa straightens up.
const Part := preload("../../actors/voxel_part.gd")
const Steel := preload("../../morning/workshop.gd")
var platform := Node3D.new()
var _shins: Array[Part] = []

func _init() -> void:
	var bench := Part.new(self,"Bench")
	bench.box(-38,39,0,437,14,106,"a96231")
	bench.box(-38,47,0,432,4,101,"edb25e")
	for side in [-1,1]:
		for z in [-39,39]:
			bench.box(side*178-36,19,z,15,38,16,"8f472b")
	bench.box(-88,72,0,192,47,74,"224a76")
	bench.box(-170,68,0,17,66,75,"225887")
	bench.box(-205,88,0,61,68,65,"f4ae71")
	bench.box(-234,90,0,16,72,76,"264973")
	bench.box(-223,123,0,38,5,70,"396188")
	bench.box(-192,85,32,22,11,12,"fff3d3")
	bench.box(-195,121,5,17,15,13,"f4935a")
	bench.box(-184,124,2,12,7,36,"fffbca")
	bench.box(-177,114,0,9,12,28,"593725")
	for side in [-1,1]:
		bench.box(-206,124,side*16,13,5,7,"1d253e")
		bench.box(-217,125,side*17,6,6,16,"fffdda")
		bench.box(-229,117,side*24,10,14,9,"ffe3b7")
	bench.box(-231,123,0,10,6,60,"193559")
	bench.box(-206,103,33,19,7,5,"ffffe8")
	bench.box(-206,94,34,11,7,4,"28182b")
	bench.box(-177,100,0,19,22,57,"f5e5c5")
	bench.box(-140,118,13,55,7,74,"ffeeca")
	for line in range(4): bench.box(-158+line*12,122,13,4,2,57,"52656a")
	for s in [-1,1]:
		bench.box(-119,91,s*41,86,23,21,"275a7e")
		bench.box(-117,107,s*39,19,21,18,"ffbc8c")
		var leg := Part.new(self,"Shin",Vector3(0.21*s,0.72,0))
		leg.box(0,45,0,25,104,36,"2b4264")
		leg.box(0,94,0,29,12,39,"41607d")
		leg.box(0,102,-4,35,8,53,"3c2e27")
		_shins.append(leg)
	Part.finish(self)
	platform.name = "Platform"
	add_child(platform)
	for side in [-1,1]:
		var coil := Steel.steel(platform,"ea6338")
		coil.rotation.y = PI/2
		coil.scale = Vector3(1.35,1.03,1.03)
		coil.position = Vector3(side*0.69,-0.69,0)
	raise_to(0)


func raise_to(height: float) -> void:
	platform.position.y = maxf(2.71,height)
	for side in [-1,1]:
		var leg := _shins[0 if side < 0 else 1]
		var rise := platform.position.y-1.38-leg.position.y
		leg.scale.y = sqrt(rise*rise+0.48*0.48)/1.06
		leg.rotation.z = -side*atan2(0.48,rise)


func top() -> float:
	return platform.position.y
