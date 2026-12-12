extends RefCounted
## Fascias face local +Z. Ground at the centre of the threshold is the origin.

const Batch = preload("res://wu_village/world/landscape/block_batch.gd")
const WOOD := Color("64382a")
const PLASTER := Color("e1c297")
const BRICK := Color("b65b39")
const INK := Color("33282b")
const TILE := Color("4c4d58")
const VERMILION := Color("c53c24")
const GOLD := Color("ffc45c")

var b: Batch
var rand: RandomNumberGenerator

func _init(batch: Batch, variation: RandomNumberGenerator) -> void:
	b = batch
	rand = variation

func _stain(c: Color, opacity: float = 0.14) -> Color:
	return c.lerp(Color("35233c"),rand.randf_range(0,opacity))

func house(front: Vector3, angle: float, width: int, floors: int, title := "", plaster := false) -> void:
	b.frame = Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),front)
	var wall_height := floors * 2.8 + 0.45
	var size := Vector3(width,wall_height,6.0)
	var center := Vector3(0,wall_height * 0.5,-3.0)
	b.box(center, size, PLASTER if plaster else Color("924b36"))
	b.solid(center, size)
	b.box(Vector3(0,0.28,-3.0),Vector3(width+0.12,0.56,6.12),Color("695e5c"))
	b.box(Vector3(0,0.62,-3.0),Vector3(width+0.18,0.12,6.18),Color("9e886f"))
	for row in range(4, int((wall_height-0.15)/0.2)):
		var end_x := width*0.5
		var shift := 0.25 if row % 2 == 0 else 0.0
		for col in range(width*2):
			var x := -end_x + 0.25 + shift + col*0.5
			var height := row * 0.20
			if x >= end_x or (plaster and rand.randf() > 0.15):
				continue
			var pigment := BRICK.lerp(Color("e28450"),rand.randf()*0.52)
			if plaster:
				pigment = PLASTER
			b.box(Vector3(x,height,0.008),Vector3(0.476,0.181,0.025),_stain(pigment,0.25))
	for dir in [-1.0,1.0]:
		var side: float = dir * (width * 0.5 - 0.08)
		b.box(Vector3(side,wall_height*0.5,0.015),Vector3(0.23,wall_height,0.24),_stain(WOOD))
		b.box(Vector3(side,0.36,0.025),Vector3(0.30,0.72,0.29),Color("847069"))
		for i in range(4):
			b.box(Vector3(side + dir*0.092,0.84+i*0.35,-3),Vector3(0.04,0.029,5.90),_stain(PLASTER if plaster else BRICK))
	for floor_index in floors:
		var y := floor_index * 2.8
		if floor_index > 0:
			b.box(Vector3(0,y+0.13,-3),Vector3(width+0.3,0.22,6.45),Color("84604a"))
			_window(0,y+1.59,1.86)
		if title == "" or floor_index > 0:
			_window(-width*0.30,y+1.59,1.82)
			_window(width*0.30,y+1.59,1.82)
	if not title.is_empty():
		_breakfast_stall(width,title)
	else:
		_door()
	_roof(width,wall_height)
	b.bake("Courtyard")

func _roof(width: float, height: float) -> void:
	b.box(Vector3(0,height,-3),Vector3(width+0.58,0.27,7.03),WOOD)
	for j in range(-int(width),int(width)+1):
		b.box(Vector3(j*0.5,height-0.17,0.21),Vector3(0.14,0.16,0.63),_stain(Color("9b613f")))
	for side in [-1.0,1.0]:
		for layer in range(10):
			var y := height+0.2+layer*0.16
			var z: float = -3.0+side*(3.51-layer*0.37)
			var length := 3.70-layer*0.37
			b.box(Vector3(0,y,-3.0),Vector3(width+0.035,0.165,length*1.64),BRICK)
			b.box(Vector3(0,y,z),Vector3(width+1.02,0.18,0.54),_stain(TILE))
			for j in range(-int(width*1.5)-1,int(width*1.5)+2):
				var x := j/3.0
				b.box(Vector3(x,y+0.08,z+side*0.045),Vector3(0.142,0.115,0.51),_stain(Color("777988"),0.4))
			for end in [-1.0,1.0]:
				b.box(Vector3(end*(width*0.5+0.46),y+0.12,z),Vector3(0.20,0.20,0.53),Color("96918d"))
	b.box(Vector3(0,height+1.93,-3),Vector3(width+1.16,0.30,0.49),TILE)
	b.box(Vector3(0,height+2.11,-3),Vector3(width+1.25,0.092,0.53),Color("a49886"))
	for sign_x in [-1.0,1.0]:
		for j in 3:
			b.box(Vector3((width*0.5+0.43+j*0.078)*sign_x,height+2.1+j*0.12,-3),Vector3(0.44-j*0.095,0.16,0.4),TILE)
	b.box(Vector3(width*0.26,height+1.85,-4.32),Vector3(0.58,1.52,0.6),BRICK)
	b.box(Vector3(width*0.26,height+2.62,-4.32),Vector3(0.72,0.14,0.75),TILE)

func _window(x: float, y: float, width: float) -> void:
	b.box(Vector3(x,y,0.06),Vector3(width+0.24,1.53,0.11),_stain(WOOD))
	b.box(Vector3(x,y,0.14),Vector3(width,1.32,0.067),INK)
	for col in 4:
		for row in 2:
			var glass := Color("628080") if row == 0 else Color("396073")
			b.box(Vector3(x+(col-1.5)*width*0.25,y+0.32-row*0.64,0.182),Vector3(width*0.25-0.055,0.58,0.042),_stain(glass,0.48))
		b.box(Vector3(x+(col-1.5)*width*0.25,y+0.20,0.206),Vector3(width*0.25-0.055,0.046,0.015),Color("809491"))
	b.box(Vector3(x,y-0.8,0.15),Vector3(width+0.38,0.12,0.39),Color("8b7362"))
	b.box(Vector3(x,y+0.78,0.20),Vector3(width+0.43,0.14,0.45),WOOD)

func _door() -> void:
	b.box(Vector3(0,1.25,0.08),Vector3(1.91,2.50,0.15),INK)
	b.box(Vector3(0,0.12,0.35),Vector3(2.26,0.24,0.76),Color("8d7c6e"))
	for i in range(10):
		b.box(Vector3((i-4.5)*0.16,1.27,0.17), Vector3(0.15,2.10,0.09),_stain(Color("894327"),0.3))
	for direction in [-1.0,1.0]:
		b.box(Vector3(direction*0.13,1.22,0.26), Vector3(0.10,0.12,0.13),GOLD)
		b.box(Vector3(direction*1.08,1.38,0.09),Vector3(0.22,2.07,0.06),VERMILION)
		for i in range(7):
			b.box(Vector3(direction*1.08,0.60+i*0.26,0.13),Vector3(0.083,0.10,0.028),GOLD,Basis(Vector3.BACK,0.7))
		_lantern(Vector3(direction*1.59,2.66,0.76))
	b.box(Vector3(0,2.65,0.1),Vector3(1.29,0.23,0.073),VERMILION)
	b.box(Vector3(0,2.94,0.43),Vector3(3.9,0.16,1.07),TILE)
	b.box(Vector3(0,1.46,0.27),Vector3(0.5,0.5,0.04),VERMILION,Basis(Vector3.BACK,PI/4))
	b.signboard(Vector3(0,1.46,0.30),"福",GOLD,0.0047)

func _lantern(at: Vector3) -> void:
	b.box(at+Vector3.UP*0.17,Vector3(0.025,0.53,0.025),INK)
	b.box(at,Vector3(0.32,0.48,0.32),Color("ee4127"))
	b.box(at,Vector3(0.395,0.34,0.395),Color("db2c1d"))
	b.box(at+Vector3.UP*0.26,Vector3(0.23,0.08,0.23),GOLD)
	b.box(at+Vector3.DOWN*0.26,Vector3(0.23,0.08,0.23),GOLD)
	b.box(at+Vector3.DOWN*0.40,Vector3(0.08,0.27,0.08),VERMILION)

func _breakfast_stall(width: float, title: String) -> void:
	b.box(Vector3(0,1.5,0.05),Vector3(width-0.9,2.95,0.16),INK)
	b.box(Vector3(0,3.30,0.36),Vector3(width-0.3,1.10,0.25),Color("7c3223"))
	b.box(Vector3(0,3.30,0.51),Vector3(width-0.48,0.97,0.06),Color("f0d9af"))
	b.signboard(Vector3(0,3.32,0.57),title,Color("a32319"),0.0105)
	for i in range(int(width*4)):
		var x := (i+0.5)*0.25-width*0.5
		var stripe := Color("216997") if i%5 != 0 else Color("659dbc")
		b.box(Vector3(x,2.67,0.93),Vector3(0.251,0.12,2.0),stripe,Basis(Vector3.RIGHT,0.23))
		b.box(Vector3(x,2.36,1.89),Vector3(0.25,0.26-(i%2)*0.025,0.105),_stain(stripe))
	for direction in [-1.0,1.0]:
		b.box(Vector3(direction*(width*0.5-0.31),1.28,1.71),Vector3(0.14,2.56,0.14),WOOD)
		_lantern(Vector3(direction*(width*0.5-0.62),2.0,1.84))
		b.box(Vector3(direction*2.25,0.45,0.91),Vector3(2.46,0.9,0.94),Color("945631"))
		b.box(Vector3(direction*2.25,0.92,0.91),Vector3(2.54,0.1,1.04),Color("d2ab77"))
		for j in range(12):
			var x: float = direction*(1.2+j*0.19)
			for row in 2:
				var y := 1.12+row*0.56
				b.box(Vector3(x,y,0.48),Vector3(0.15,0.36,0.2),_stain(Color("e98e2b") if j%3 else Color("568248")))
				b.box(Vector3(x,y,0.592),Vector3(0.15,0.14,0.026),Color("fff0cc"))
				b.box(Vector3(x,y+0.21,0.48),Vector3(0.092,0.08,0.13),Color("9e3322"))
		b.box(Vector3(direction*2.25,1.47,0.42),Vector3(2.51,0.095,0.7),WOOD)
		for j in range(3):
			b.box(Vector3(direction*2.45,0.99+j*0.19,1.15),Vector3(0.68,0.18,0.64),_stain(Color("e0ac65")))
	b.solid(Vector3(0,1.4,0.83),Vector3(width-0.4,2.8,1.8))

func wall(front: Vector3, angle: float, length: int, title := "") -> void:
	b.frame = Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),front)
	var height := 2.45 if title else 1.72
	b.box(Vector3(0,height*0.5,0),Vector3(length,height,0.39),Color("a65f43"))
	b.solid(Vector3(0,height*0.5,0),Vector3(length,height,0.39))
	for row in int(height*5):
		for i in range(length*2):
			b.box(Vector3((i+0.5)*0.5-length*0.5+0.24*(row%2),row*0.20+0.10,0.196),Vector3(0.477,0.177,0.025),_stain(Color("c96d43"),0.3))
	for end in [-1.0,1.0]:
		b.box(Vector3(end*(length*0.5-0.17),height*0.5,0),Vector3(0.56,height+0.25,0.62),BRICK)
		b.box(Vector3(end*(length*0.5-0.17),height+0.2,0),Vector3(0.7,0.21,0.74),TILE)
	b.box(Vector3(0,height,0),Vector3(length+0.10,0.14,0.55),TILE)
	for i in length*4:
		b.box(Vector3((i+0.5)*0.25-length*0.5,height+0.08,0),Vector3(0.14,0.09,0.58),_stain(Color("757585")))
	if title:
		b.box(Vector3(0,1.33,0.21),Vector3(length-1.38,1.36,0.045),PLASTER)
		b.signboard(Vector3(0,1.36,0.254),title,Color("b02f20"),0.0105)
	b.bake("GardenWall")
