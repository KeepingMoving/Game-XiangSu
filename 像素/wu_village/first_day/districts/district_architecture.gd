extends RefCounted

const Voxels := preload("res://wu_village/world/voxel_batch.gd")
const TILE := Color("#505958")
const EDGE := Color("#79817a")
const OCHRE := Color("#cfac7f")
const WOOD := Color("#78513c")
const TIMBER := Color("#493d32")
const STONE := Color("#a19c83")
const TEAL := Color("#416c67")
const CLAY := Color("#a66343")

var batch := Voxels.new()


func make(kind: StringName) -> ArrayMesh:
	match kind:
		&"gate":
			_gate()
		&"tree":
			_tree()
		&"booth":
			_booth()
		&"tea", &"dye", &"forge", &"noodle", &"mill", &"house":
			_house(kind)
	var holder := Node3D.new()
	var mesh := batch.attach(holder, Voxels.palette_material()).mesh as ArrayMesh
	mesh.surface_set_material(0, Voxels.palette_material())
	holder.free()
	return mesh


func _box(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, basis := Basis.IDENTITY) -> void:
	batch.box(Vector3(x,y,z), Vector3(w,h,d), color, basis)


func _beam(a: Vector3, b: Vector3, w: float, color: Color) -> void:
	batch.box((a+b)*0.5,Vector3(w,w,a.distance_to(b)),color,Basis.looking_at(b-a,Vector3.UP))


func _roof(y: float, width: float, depth: float, rise: float, color: Color) -> void:
	# Paired tile courses meet under the raised ridge. The eaves flare at both ends.
	for side: float in [-1.0,1.0]:
		var rows := maxi(4, ceili(depth*0.76))
		for row in rows:
			var t := (row+0.5)/rows
			var z := side*t*depth*0.5
			var lip_y := y+(1.0-t)*rise
			_box(0,lip_y,z,width,0.23,depth/(rows*2)+0.15,color.lightened(0.045*(row%3)))
			if row > rows-3:
				for end: float in [-1,1]:
					_box(end*(width*0.5-0.22),lip_y+0.14,z,0.46,0.28,depth/(rows*2)+0.1,EDGE)
		for rib in range(ceili(width*2.1)):
			var x := -width/2.0+0.13+rib*0.47
			_beam(Vector3(x,y+rise+0.11,0),Vector3(x,y+0.04,side*depth/2.0),0.095,color.lightened(0.15))
	_box(0,y+rise+0.19,0,width+0.40,0.33,0.40,EDGE)


func _house(kind: StringName) -> void:
	var tall := kind == &"tea" or kind == &"mill"
	var y := 5.30 if tall else 3.38
	var plaster := Color("#c8ba9a") if kind in [&"tea",&"house"] else OCHRE
	if kind == &"dye":
		plaster = Color("#9eafaa")
	if kind == &"forge":
		plaster = Color("#967b69")
	_box(0,0.17,0,9.2,0.34,7.5,STONE)
	_box(0,y/2.0,0,8.55,y,6.90,plaster)
	_box(0,y*0.48,3.48,8.50,0.18,0.18,WOOD)
	for x: float in [-4.12,-2.45,0.0,2.45,4.12]:
		_box(x,y*0.5,3.53,0.16,y,0.22,WOOD)
	for side: float in [-1.0,1.0]:
		_box(side*4.31,1.51,0.15,0.10,1.24,1.82,TIMBER)
		for bar in 5:
			_box(side*4.39,1.52,bar*0.36-0.56,0.09,1.19,0.07,WOOD)
		for layer in 3:
			_box(side*4.30,0.31+layer*0.17,0,0.12,0.12,6.8,STONE.darkened(layer*0.07))
	_box(0,1.28,3.56,1.50,2.45,0.10,TIMBER)
	_box(0,0.17,3.88,1.98,0.34,0.71,STONE)
	for x: float in [-2.66,2.66]:
		_box(x,1.72,3.60,1.53,1.09,0.11,TIMBER)
		for bar in 4:
			_box(x-0.57+bar*0.39,1.73,3.68,0.09,1.06,0.07,WOOD)
	_box(0,y+0.01,0,9.50,0.23,7.70,TIMBER)
	_roof(y+0.22,10.05,8.22,1.80 if tall else 1.36, CLAY if kind == &"noodle" else TILE)
	match kind:
		&"dye": _dyer()
		&"tea": _teahouse()
		&"forge": _smith()
		&"noodle": _noodles()
		&"mill": _mill(y)
		&"house":
			_box(2.63,y+0.71,-1.1,0.74,2.15,0.75,CLAY)
			for ear in 7:
				_box(-3.4+0.18*ear,2.63+0.12*sin(ear),3.74,0.15,0.53,0.18,Color("#d8a34d"))


func _dyer() -> void:
	for x: float in [-3.8,3.8]:
		_box(x,1.68,5.0,0.16,3.36,0.16,WOOD)
	_beam(Vector3(-4.1,3.23,5),Vector3(4.1,3.23,5),0.15,WOOD)
	for strip in 6:
		var x := -3.0+strip*1.16
		var length := 1.25 + 0.19*(strip%3)
		_box(x,3.22-length/2,5.04,1.01,length,0.07, [TEAL,Color("#6c8399"),Color("#a67767")][strip%3])
		for row in 3:
			_box(x,3.14-length+0.14*row,5.09,0.95,0.06,0.035,Color("#d8cba1"))
	for vat in 2:
		var x := -2.7+vat*1.36
		_box(x,0.44,5.22,0.95,0.83,0.87,WOOD)
		_box(x,0.86,5.22,0.82,0.04,0.73,TEAL.darkened(0.20))
		for hoop in 2:
			_box(x,0.18+hoop*0.44,5.22,0.99,0.08,0.92,EDGE)


func _teahouse() -> void:
	_box(0,3.13,4.01,9.35,0.23,2.04,WOOD)
	for x: float in [-4.2,4.2]:
		_box(x,1.57,4.70,0.24,3.14,0.24,CLAY)
	for floor_y: float in [1.52,4.35]:
		for x: float in [-3.44,-1.2,1.2,3.44]:
			_box(x,floor_y,3.62,1.09,1.1,0.14,Color("#583b2f"))
	for rail in 16:
		_box(-4.15+rail*0.55,3.64,4.90,0.11,0.85,0.12,WOOD)
	_box(0,4.05,4.9,8.65,0.12,0.17,WOOD)
	for x: float in [-3.7,3.7]:
		_box(x,2.47,4.82,0.54,0.69,0.52,Color("#b54e38"))
		_box(x,2.08,4.82,0.37,0.13,0.38,Color("#e1b16b"))


func _smith() -> void:
	for tier in 5:
		var width := 1.52-tier*0.14
		_box(2.94,0.79+tier*1.39,-1.42,width,1.42,width,CLAY.darkened(0.065*(tier%2)))
	_box(2.94,7.15,-1.42,1.06,0.28,1.06,TIMBER)
	_box(-2.58,0.48,4.36,1.35,0.91,0.92,WOOD)
	_box(-2.58,1.08,4.36,1.71,0.34,0.74,TILE.darkened(0.22))
	for tool in 4:
		var x := 1.30+tool*0.38
		_box(x,1.57,3.91,0.11,1.81,0.11,WOOD)
		_box(x,2.45,3.91,0.27,0.43,0.14,EDGE)


func _noodles() -> void:
	# A ceramic bowl, red lip and two long chopsticks replace a conventional rooftop sign.
	for tier in 4:
		var w := 1.5+tier*0.58
		_box(0,4.98+tier*0.25,0.38,w,0.27,w*0.76,Color("#d4c6a7"))
	_box(0,5.96,0.38,3.42,0.12,2.64,CLAY)
	_box(0,6.03,0.38,2.96,0.07,2.2,Color("#d4b574"))
	for x: float in [0.0,0.48]:
		_beam(Vector3(x,5.9,0.25),Vector3(x+1.33,8.09,-0.36),0.13,TIMBER)
	for x: float in [-2.55,2.55]:
		_box(x,0.82,4.25,1.78,0.15,1.05,WOOD)
		_box(x,0.40,4.25,0.29,0.8,0.56,TIMBER)
		_box(x,0.96,4.25,0.43,0.14,0.40,Color("#e2d1af"))
	for stripe in 12:
		var x := -3.85+stripe*0.70
		var dye := CLAY if stripe%2 == 0 else Color("#d3ba90")
		_box(x,2.84,4.20,0.71,0.12,1.86,dye,Basis(Vector3.RIGHT,0.15))
		_box(x,2.56,5.08,0.71,0.38,0.08,dye)
	for x: float in [-3.91,3.91]:
		_box(x,1.30,5.03,0.11,2.60,0.12,WOOD)


func _mill(y: float) -> void:
	var centre := Vector3(0,y-0.85,3.95)
	for blade in 4:
		var basis := Basis(Vector3.BACK, 0.34+blade*PI/2)
		batch.box(centre+basis*Vector3(0,1.66,0),Vector3(0.15,3.23,0.21),TIMBER,basis)
		batch.box(centre+basis*Vector3(0.32,2.43,0.08),Vector3(0.72,1.51,0.11),Color("#c2a778"),basis)
	_box(0,centre.y,4.13,0.47,0.47,0.28,WOOD)


func _gate() -> void:
	for x: float in [-4.65,4.65]:
		_box(x,0.33,0,1.2,0.66,1.17,STONE)
		_box(x,2.52,0,0.52,4.90,0.60,CLAY)
		_box(x,4.32,0,1.28,0.25,0.89,WOOD)
	_box(0,4.7,0,10.26,0.43,0.68,TIMBER)
	_box(0,4.09,0,4.04,1.10,0.30,TEAL)
	_roof(5.04,11.02,2.73,0.61,TILE)


func _tree() -> void:
	_box(0,1.50,0,0.43,3.0,0.44,TIMBER)
	_beam(Vector3(0,1.33,0),Vector3(-1.24,3.25,0.38),0.23,WOOD)
	for k in 9:
		var a := TAU*k/9.0
		var y := 3.0+0.43*sin(a*2.0)
		_box(1.37*cos(a),y,1.24*sin(a),1.70,1.49,1.49,Color("#75845a").lightened((k%3)*0.055))
	_box(0,4.03,0,2.64,1.47,2.32,Color("#94a16d"))
	for k in 11:
		var a := TAU*k/11.0
		_box(1.92*cos(a),2.86+sin(a*4)*0.28,1.72*sin(a),0.20,0.23,0.2,Color("#ceae62"))


func _booth() -> void:
	_box(0,0.52,0,1.65,1.04,1.12,TEAL)
	_box(0,1.09,0,1.96,0.14,1.42,WOOD)
	for x: float in [-0.78,0.78]:
		_box(x,1.69,0.36,0.12,1.45,0.12,WOOD)
	_box(0,1.76,0.34,1.56,0.72,0.09,TIMBER)
	_roof(2.46,2.34,1.82,0.39,TEAL)
