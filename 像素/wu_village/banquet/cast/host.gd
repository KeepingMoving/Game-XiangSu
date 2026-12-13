extends Node3D
## Villagers share the same articulated visitor proportions.
const Part := preload("../../actors/voxel_part.gd")
const Rig := preload("../../actors/human_rig.gd")
const CREAM := "fff0c9"
const HAIR := "362230"
const SKIN := "efa66d"
enum Role { COOK, UNCLE, GUEST }
var role: Role
var rig: Rig
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoes: Array[Node3D] = []


func _init(kind: Role) -> void:
	role = kind
	var shirt: String = ["d92e1a","245376","19817b"][kind]
	rig = Rig.new(self,"304054","547997","392129","dbb887")
	var coat := rig.body
	coat.box(0,28,0,52,56,39,shirt)
	coat.box(0,54,0,27,14,22,SKIN)
	coat.box(0,47,-21,28,8,7,CREAM)
	coat.box(0,6,0,53,10,41,"752626" if role == Role.COOK else "282c43")
	var head := rig.head
	head.box(0,25,0,54,49,49,SKIN)
	head.box(0,44,2,60,19,55,HAIR)
	head.box(0,28,20,57,38,17,HAIR)
	head.box(0,10,-25,16,5,4,"97352a")
	head.box(0,18,-26,8,8,6,"d46549")
	for i in 2:
		var s := i*2-1
		var hair := "f5edce" if role == Role.GUEST else HAIR
		head.box(s*26,34,-4,7,29,43,hair)
		head.box(s*18,40,-24,13,16,6,hair)
		head.box(s*18,19,-25,9,6,4,"fb784f")
		head.box(s*13,33,-26,14,4,4,hair)
		rig.eyes.box(s*12,2,-26,7,12,6,"2b1e2a")
		rig.eyes.box(s*12-1,6,-29,3,5,3,"fff1ca")
		rig.arms[i].box(0,-11,0,18,28,24,shirt)
		rig.forearms[i].box(0,-10,0,19,24,23,shirt)
		rig.forearms[i].box(0,-19,0,20,7,24,CREAM)
		rig.forearms[i].box(0,-26,-2,16,14,18,SKIN)
	match role:
		Role.COOK:
			coat.box(0,17,-22,34,46,7,"fff8df")
			coat.box(0,10,-26,23,15,3,"efab64")
			head.box(0,49,1,61,7,56,"cf291f")
			head.box(0,59,18,29,27,29,HAIR)
			head.box(0,70,19,17,9,18,"fa7431")
			var spoon := rig.forearms[1]
			spoon.box(6,-26,-22,6,6,59,"648b9b")
			spoon.box(6,-26,-54,27,14,25,"9dccd8")
			spoon.box(6,-26,-65,26,15,4,"ffe4a1")
		Role.UNCLE:
			head.box(0,15,-26,32,7,7,HAIR)
			head.box(0,51,0,92,9,81,"cd752b")
			head.box(0,57,0,78,9,68,"edab40")
			head.box(0,63,0,56,9,48,"ffc94f")
			head.box(0,69,0,34,9,28,"ffdf69")
			coat.box(0,45,-24,23,15,6,"f9cc58")
			var pole := rig.forearms[0]
			pole.box(0,-26,-52,5,5,142,"a96a27")
			pole.box(0,-26,-130,3,3,35,"f7dea0")
		Role.GUEST:
			# The seat is inset from the trim. Support each thigh on its lower face.
			rig.position = Vector3(0,-0.488,-0.13)
			for side in ["LeftHip","RightHip"]:
				var hip := rig.get_node(side)
				_hips.append(hip)
				_knees.append(hip.get_node("Knee"))
				_shoes.append(hip.get_node("Knee/Shoe"))
			head.box(0,50,1,61,20,56,CREAM)
			head.box(0,60,7,29,7,20,"e3b47b")
			head.box(0,70,6,25,19,25,CREAM)
			head.box(0,67,8,57,5,6,"414867")
			coat.box(0,33,-22,8,34,7,CREAM)
			coat.box(18,4,-24,8,26,8,"f0b742")
	Part.finish(self)


func pose(now: float, delta: float, focus: Vector3) -> void:
	rig.pose(delta)
	var local := to_local(focus)
	rig.head.rotation.y = clampf(atan2(-local.x,-local.z),-0.55,0.55)
	rig.head.rotation.x = 0.35+0.1*sin(now*2.3)
	if role == Role.COOK:
		rig.arms[1].rotation.x = 0.44
		rig.forearms[1].rotation.x = 1.20 + 0.19*sin(now*3.2)
	if role == Role.GUEST:
		rig.body.rotation.x = -0.08
		rig.head.rotation.x = -0.32 + 0.06*sin(now*2.3)
		for i in 2:
			var side := i*2-1
			var swing := 0.27 + side*0.16*sin(now*2.9)
			_hips[i].rotation.x = PI/2.0
			_knees[i].rotation.x = swing-PI/2.0
			_shoes[i].rotation.x = -0.64*swing
			rig.arms[i].rotation = Vector3(0.27,0,-0.18*side)
			rig.forearms[i].rotation = Vector3(1.14,0,-0.27*side)
	if role == Role.UNCLE:
		rig.arms[0].rotation.x = 0.88
		rig.forearms[0].rotation.x = 0.15+0.13*sin(now*3.1)
