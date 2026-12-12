extends RefCounted
const Batch = preload("res://wu_village/world/landscape/block_batch.gd")

var b: Batch

func _init(batch: Batch) -> void:
	b = batch

func poles(points: Array[Vector3]) -> void:
	var previous: Vector3
	for i in points.size():
		var foot := points[i]
		var paint := Color("84766b")
		b.box(foot+Vector3.UP*3.92,Vector3(0.24,7.84,0.24),paint)
		b.solid(foot+Vector3.UP*3.92,Vector3(0.24,7.84,0.24))
		b.box(foot+Vector3.UP*0.65,Vector3(0.285,1.30,0.285),Color("ede0b7"))
		for y in range(3):
			b.box(foot+Vector3.UP*(0.28+y*0.41),Vector3(0.30,0.12,0.30),Color("963c2d"))
		b.box(foot+Vector3.UP*7.4,Vector3(1.84,0.16,0.16),Color("63524b"))
		b.box(foot+Vector3.UP*6.6,Vector3(1.47,0.16,0.16),Color("63524b"))
		b.beam(foot+Vector3.UP*6.03,foot+Vector3(-0.6,6.6,0),0.07,Color("503d34"))
		b.beam(foot+Vector3.UP*6.03,foot+Vector3(0.6,6.6,0),0.07,Color("503d34"))
		for offset: Vector3 in [Vector3(-0.68,7.55,0),Vector3(0.68,7.55,0),Vector3(-0.55,6.75,0)]:
			b.box(foot+offset,Vector3(0.14,0.21,0.14),Color("a1bdb4"))
			if i == 0:
				continue
			var from := previous + offset
			for segment in range(1,11):
				var t := segment*0.10
				var to := previous.lerp(foot,t)+offset+Vector3.DOWN*sin(t*PI)*1.27
				b.beam(from,to,0.032,Color("392e31"))
				from = to
		previous = foot

func fence(at: Vector3, angle: float, width: int) -> void:
	b.frame = Transform3D(Basis(Vector3.UP,deg_to_rad(angle)), at)
	for i in range(-width,width+1):
		var post := Color("ae703d") if i%2 else Color("c1844b")
		b.box(Vector3(i*0.5,0.67,0),Vector3(0.19,1.34,0.17),post)
		b.box(Vector3(i*0.5,1.365,0),Vector3(0.14,0.09,0.15),post)
	for h in [0.35,1.12]:
		b.box(Vector3(0,h,0.073),Vector3(width+0.1,0.119,0.14),Color("844c30"))
	b.solid(Vector3(0,0.84,0),Vector3(width,1.68,0.28))
	b.frame = Transform3D.IDENTITY

func barrier(at: Vector3, angle: float, width: float) -> void:
	b.frame = Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),at)
	for x in [-0.42,0.42]:
		b.box(Vector3(x*width,0.7,0),Vector3(0.21,1.4,0.21),Color("533e2d"))
		b.box(Vector3(x*width,0.08,0),Vector3(0.52,0.16,0.84),Color("68472c"))
	for j in range(12):
		b.box(Vector3(width*((j+0.5)/12.-0.5),1,0),Vector3(width/12.,0.42,0.18),Color("f6b83c") if j%2==0 else Color("363130"))
	b.box(Vector3(0,1.60,0),Vector3(4.3,0.87,0.14),Color("9f271d"))
	b.signboard(Vector3(0,1.6,0.089),"前 方 施 工",Color("ffe5a5"),0.0074)
	b.solid(Vector3(0,1.33,0),Vector3(width,2.66,0.31))
	b.frame = Transform3D.IDENTITY

func coach(parent: Node3D) -> void:
	var cream := Color("f6e4c0")
	var dark := Color("2e3540")
	var paint := Color("16756e")
	var glass := Color("3f6170")
	b.box(Vector3(0,1.42,0),Vector3(2.42,1.86,6.4),cream)
	b.box(Vector3(0,0.88,0),Vector3(2.46,0.7,6.46),paint)
	b.box(Vector3(0,1.35,0),Vector3(2.47,0.12,6.46),paint)
	b.box(Vector3(0,2.49,0),Vector3(2.29,0.30,6.23),cream)
	b.box(Vector3(0,2.72,0),Vector3(1.64,0.21,2.45),Color("b5b09c"))
	for side in [-1,1]:
		b.box(Vector3(0,1.9,3.21*side),Vector3(2.10,0.79,0.05),glass)
		b.box(Vector3(0,0.51,3.27*side),Vector3(2.41,0.18,0.2),dark)
		b.box(Vector3(0,0.88,3.24*side),Vector3(0.63,0.21,0.045),Color("e4b92b"))
		b.box(Vector3(0.97*side,0.89,3.25),Vector3(0.18,0.41,0.063),Color("dc3920"))
		for row in range(6):
			b.box(Vector3(1.216*side,1.88,-2.5+row),Vector3(0.048,0.80,0.86),glass)
			b.box(Vector3(1.243*side,2.16,-2.5+row),Vector3(0.015,0.086,0.81),Color("699387"))
		for z in [-1.91,1.91]:
			for a in [0.0,PI/4]:
				b.box(Vector3(1.165*side,0.464,z),Vector3(0.34,0.70,0.70),dark,Basis(Vector3.RIGHT,a))
				b.box(Vector3(1.346*side,0.464,z),Vector3(0.06,0.36,0.36),Color("bcb7a6"),Basis(Vector3.RIGHT,a))
	b.bake("CountyBus",parent)
