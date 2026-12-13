extends RefCounted

const Batch = preload("res://wu_village/world/landscape/block_batch.gd")
const LEAF := Color("708e30")
const UPPER := Color("aab63a")
const SHADE := Color("334d2f")
const BARK := Color("69402b")
const RED := Color("c71e18")
var b: Batch
var rand: RandomNumberGenerator

func _init(batch: Batch, variation: RandomNumberGenerator) -> void:
	b = batch
	rand = variation

func _delta(r: float) -> float:
	return rand.randf_range(-r,r)

func _crown(center: Vector3, radius: float, pigment: Color, detail: int) -> void:
	var scale := Vector3(radius,radius*0.78,radius)
	b.box(center, scale*1.48,pigment.darkened(0.22))
	for i in detail:
		var offset := Vector3(_delta(1.0),_delta(0.92),_delta(1.0)).normalized()
		var v := radius*rand.randf_range(0.19,0.52) if i > 11 else radius*0.79
		var color := pigment.lerp(UPPER,maxf(0,offset.y*0.78)).lerp(SHADE,rand.randf()*0.33)
		if offset.y < 0:
			color = color.lerp(SHADE,absf(offset.y)*0.8)
		var pos := (center + scale*offset).snapped(Vector3.ONE*0.125)
		b.box(pos,Vector3(v,0.78*v,v),color)

func _trunk(a: Vector3, v: Vector3, size: float) -> void:
	var count := ceili(v.length()/(size*0.58))
	for index in count:
		var t := (index+0.5)/count
		var at := (a + v*t).snapped(Vector3.ONE*0.125)
		var width := size*(1.27-0.48*t)
		b.box(at,Vector3.ONE*width,BARK.lerp(Color("8b5e31"),rand.randf()*0.39))

func _ribbon(at: Vector3, length: float) -> void:
	b.box(at,Vector3(0.26,0.17,0.22),RED)
	b.box(at+Vector3.DOWN*length*0.32,Vector3(0.095,length*0.63,0.082),RED)
	b.box(at+Vector3(0.052,-length*0.82,0),Vector3(0.097,length*0.39,0.083),Color("ed3922"))
	b.box(at+Vector3(-0.083,-length*0.48,0.10),Vector3(0.078,length*0.66,0.075),Color("b82e17"))
	b.box(at+Vector3(0.052,-length,0),Vector3(0.10,0.084,0.09),Color("ffb336"))

func locust(pouch: Node3D) -> void:
	b.frame.origin = Vector3(0,0,-5)
	b.solid(Vector3(0,2.2,0),Vector3(1.38,4.4,1.38))
	_trunk(Vector3.ZERO,Vector3(-0.2,3.52,0),1.11)
	_trunk(Vector3(-0.2,3.2,0),Vector3(0.3,2.51,-0.15),0.84)
	for i in 17:
		var t := i*TAU/17
		var pos := Vector3(cos(t),0,sin(t))
		var length := rand.randf_range(0.67,2.85)
		b.box(pos*0.61+Vector3.UP*length*0.5,Vector3(0.21,length,0.21),BARK.lerp(Color("351f24"),rand.randf()*0.62))
		if i%2:
			b.box(pos*0.68+Vector3.UP*0.23,Vector3(0.29,0.46,0.29),BARK)
	for i in 8:
		var t := i*TAU/8+0.1
		var height := rand.randf_range(3.0,4.2)
		var limb := Vector3(cos(t),0,sin(t))
		var end := limb * rand.randf_range(2.65,3.78) + Vector3.UP*(height+1.04)
		var split := limb*1.63 + Vector3.UP*height
		_trunk(Vector3.UP*(height-0.49),limb*1.63+Vector3.UP*0.49,0.63)
		_trunk(split,end-split,0.44)
		_ribbon(split,rand.randf_range(0.72,1.32))
		_ribbon(end-Vector3.UP*0.34,rand.randf_range(0.65,1.88))
		_crown(end+Vector3.UP*0.68,1.63,LEAF,72)
		_crown(end+Vector3.UP*1.82,1.28,LEAF.lerp(UPPER,0.33),44)
		_crown(end+limb*1.12,0.96,LEAF,36)
	for i in 5:
		_crown(Vector3(_delta(1.45),7+_delta(0.85),_delta(1.47)),1.97,LEAF,48)
	# Distinct double sash on the trunk, a single red drawstring leads to the bag.
	b.box(Vector3(0,2.26,0),Vector3(1.33,0.26,1.35),RED)
	b.box(Vector3(0,2.17,0),Vector3(1.34,0.03,1.36),Color("ffb836"))
	b.box(Vector3(0,2.95,0.78),Vector3(0.28,0.27,1.16),BARK)
	b.box(Vector3(0,2.42,1.16),Vector3(0.052,1.10,0.052),Color("f72717"))
	b.bake("ScholarTree")
	b.box(Vector3(0,0.34,0),Vector3(0.048,0.47,0.04),RED)
	b.box(Vector3.ZERO,Vector3(0.58,0.57,0.36),Color("dc2318"))
	b.box(Vector3(0,-0.05,0),Vector3(0.67,0.34,0.38),Color("cc1719"))
	b.box(Vector3(0,0.25,0),Vector3(0.40,0.18,0.40),Color("ff4737"))
	b.box(Vector3(0,0.33,0),Vector3(0.50,0.053,0.44),Color("ffcb43"))
	b.box(Vector3(0,0.452,0),Vector3(0.5,0.16,0.30),RED)
	for i in [-1.0,1.0]:
		b.box(Vector3(0,-0.015,0.209*i),Vector3(0.23,0.23,0.036),Color("ffe85d"),Basis(Vector3.BACK,PI/4))
		b.box(Vector3(0,-0.015,0.23*i),Vector3(0.063,0.073,0.03),RED)
		b.box(Vector3(0.21*i,0.3,0.2),Vector3(0.15,0.14,0.07),Color("ffcd41"),Basis(Vector3.BACK,PI/4))
	b.bake("LotBag",pouch,true,true)

func tree(at: Vector3, h: float, foliage: Color) -> void:
	b.solid(at+Vector3.UP*1.8,Vector3(0.48,3.6,0.48))
	b.box(at+Vector3.UP*h*0.38,Vector3(0.44,h*0.76,0.44),BARK)
	for i in range(4):
		var a := i*PI*0.5
		var end := at+Vector3(cos(a),0,sin(a))*h*0.18 + Vector3.UP*h*(0.64+_delta(0.07))
		b.beam(at+Vector3.UP*h*0.39,end,0.28,BARK)
		_crown(end,h*0.21,foliage,24)
	_crown(at+Vector3.UP*h*0.83,h*0.26,foliage,40)

func verge(at: Vector3, span: Vector3, count: int) -> void:
	for i in count:
		var point := at+span*rand.randf()+Vector3(_delta(0.59),0,_delta(0.59))
		if i%7==0:
			_crown(point+Vector3.UP*0.18,rand.randf_range(0.28,0.5),LEAF,7)
		var pigment := LEAF.lerp(UPPER,rand.randf())
		for j in range(5):
			var h := rand.randf_range(0.10,0.46)
			var offset := Vector3(_delta(0.28),0,_delta(0.21))
			b.box(point+offset+Vector3.UP*h*0.5,Vector3(0.062,h,0.07),pigment.darkened(rand.randf()*0.21))
		if i%3 == 0:
			var hue := Color("ffce44") if i%6 else Color("fff5c8")
			b.box(point+Vector3.UP*0.22,Vector3(0.04,0.44,0.04),SHADE)
			b.box(point+Vector3.UP*0.45,Vector3(0.14,0.10,0.13),hue)
			b.box(point+Vector3.UP*0.52,Vector3(0.066,0.07,0.06),Color("ef9622"))

func crops(at: Vector3, depth: int, rows: int = -1) -> void:
	var planted := depth*2 if rows<0 else mini(depth*2,rows)
	b.box(at+Vector3(1.2,0.026,planted*0.25),Vector3(3.36,0.055,planted*0.5+0.61),Color("715031"))
	for row in 5:
		for j in depth*2:
			var root := at+Vector3(row*0.6+_delta(0.13),0,j*0.5+_delta(0.09))
			var h := 1.64+_delta(0.36)
			# 跳过小院里腾给鱼篓的行，仍消耗原来每片叶子的颜色随机数，避免后续树木改变。
			if j>=planted:
				for k in 5: rand.randf()
				continue
			b.box(root+Vector3.UP*h*0.5,Vector3(0.066,h,0.066),LEAF)
			for i in 5:
				var dir := 1 if i%2 else -1
				b.box(root+Vector3(0.13*dir,h*(0.28+0.12*i),0),Vector3(0.39,0.083,0.13),LEAF.lerp(UPPER,rand.randf()),Basis(Vector3.BACK,dir*0.6))
			b.box(root+Vector3.UP*h,Vector3(0.12,0.24,0.11),Color("e8ac38"))
