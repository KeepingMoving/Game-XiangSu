extends Node3D
## Local y=0 is the receiving plane. Scaling in x,z follows the live scoring radius.
const Part := preload("../../actors/voxel_part.gd")
var rim: Part
var food: Part
var hoop: Part
var _pop := 0.0

func _init() -> void:
	rim = Part.new(self,"LacquerDish")
	hoop = Part.new(rim,"Bamboo")
	food = Part.new(rim,"Served")
	for row: Array in [[-34,11,52,"993426"],[-25,10,68,"e74b22"],[-16,10,84,"ff8e42"],
			[-9,5,96,"98342a"],[-5,8,104,"cc381b"],[-2,4,91,"ffdf82"],[0,2,78,"ffda81"]]:
		_plate(rim,row[0],row[1],row[2],row[3])
	# Rings and a stepped plum blossom read even from below the flying bowl.
	_plate(rim,-36,6,45,"f8c761")
	_plate(rim,-38,4,39,"ad3921")
	for s in [-1,1]:
		rim.box(s*15,-40,0,12,2,14,"ffd889")
		rim.box(0,-40,s*15,14,2,12,"ffd889")
		rim.box(s*12,-40,s*12,9,2,9,"fff0ba")
		rim.box(s*12,-40,-s*12,9,2,9,"fff0ba")
		for k in range(-1,2):
			rim.box(k*39,-17,s*82,7,8,7,"ffe4a5")
			rim.box(k*39,-17,s*83,16,3,7,"ffe4a5")
			rim.box(s*82,-17,k*39,7,8,7,"ffe4a5")
			rim.box(s*83,-17,k*39,7,3,16,"ffe4a5")
	rim.box(0,-40,0,10,2,10,"f7b646")
	_plate(hoop,0,5,110,"b57524")
	_plate(hoop,3,3,108,"ffbb43")
	_plate(hoop,4,2,101,"ed5021")
	_plate(hoop,5,1,86,"ffdc89")
	_plate(food,6,3,103,"389a72")
	_plate(food,8,2,93,"93ca65")
	_plate(food,10,3,83,"fea43a")
	for i in 6:
		var offset := Vector3.ZERO if i == 0 else Vector3(sin(i*TAU/5),0,cos(i*TAU/5))*0.52
		var x := offset.x*100
		var z := offset.z*100
		food.box(x,19,z,40,21,38,"f7cc96")
		food.box(x,24,z,34,25,30,"fff3ce")
		food.box(x-4,35,z-3,19,6,21,"ffffff")
		food.box(x+14,36,z+6,7,4,7,"e56d34")
	for i in 8:
		var x := sin(i*PI*0.25)
		var z := cos(i*PI*0.25)
		rim.box(x*100,0,z*100,14,12,14,"ffdf8a")
		hoop.box(x*108,5,z*108,19,14,19,"b57729")
	Part.finish(self)


func _plate(part: Part, y: float, depth: float, r: float, color: String) -> void:
	var sides := [0.34,0.62,0.81,0.97]
	for i in 4:
		part.box(0,y,0,2*r*sides[i],depth,2*r*sides[3-i],color)


func display(center: Vector3, radius: float, wide: bool, served: bool, delta: float) -> void:
	position = center
	rim.scale = Vector3(radius,1,radius)
	hoop.visible = wide
	if served and not food.visible: _pop = 0.44
	food.visible = served
	_pop = maxf(_pop-delta,0.0)
	food.position.y = absf(sin(_pop/0.44*TAU))*_pop*0.9
