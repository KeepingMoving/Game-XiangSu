extends RefCounted
## The winch, weighing station and the two rolls share a metre scale.
const TRUCK := Vector3(20.2, 0, 13.1)
const Kit = preload("props.gd")

static func ring(kit, center: Vector3, radius: float, width: float, thickness: float, colors: Array) -> void:
	for i in 24:
		var a := TAU*i/24.0
		var v := Vector3(0,cos(a),sin(a))
		kit.block(center + v*(radius-thickness*0.5),Vector3(width,thickness,0.268*radius),colors[i % colors.size()],Vector3(a,0,0))

static func steel(parent: Node3D, strap: String) -> Node3D:
	var kit := Kit.new()
	ring(kit,Vector3.ZERO,0.65,0.79,0.37,["687983","75858c","7d8d93","657986"])
	for side in [-1,1]:
		for k in 5:
			ring(kit,Vector3(side*0.4,0,0),0.65-k*0.073,0.03,0.057,["b0babc" if k%2 else "d1d4cb"])
		ring(kit,Vector3(side*0.24,0,0),0.675,0.078,0.032,[strap])
	return kit.build(parent,"Steel")

static func rail(parent: Node3D, track: Curve3D, finish: Vector3) -> void:
	var kit := Kit.new()
	var steps := 27
	for i in steps:
		var p := track.sample_baked(float(i)/steps*track.get_baked_length())
		var q := track.sample_baked(float(i+1)/steps*track.get_baked_length())
		var n := (q-p).normalized()
		var angle := atan2(n.x,n.z)
		var right := Vector3(n.z,0,-n.x)
		var mid := (p+q)/2
		kit.block(mid, Vector3(1.13,0.022,p.distance_to(q)+0.05),"80644d",Vector3(0,angle,0))
		if i%2 == 0:
			kit.block(mid+Vector3.UP*0.027,Vector3(1.24,0.067,0.18),"9b6338",Vector3(0,angle,0))
		for side in [-1,1]:
			kit.block(mid+right*side*0.32+Vector3.UP*0.083,Vector3(0.077,0.065,p.distance_to(q)+0.034),"675d53",Vector3(0,angle,0))
			kit.block(mid+right*side*0.62+Vector3.UP*0.019,Vector3(0.045,0.02,p.distance_to(q)+0.015),"fff1ce",Vector3(0,angle,0))
	for i in 28:
		var a := TAU*i/28
		var pt := finish+Vector3(sin(a),0.043,cos(a))*1.28
		kit.block(pt,Vector3(0.301,0.05,0.16),"fff9db",Vector3(0,a,0))
	kit.build(parent,"Rail")

static func scale_and_cart(parent: Node3D) -> void:
	var cart := Node3D.new()
	parent.add_child(cart)
	cart.position = TRUCK
	cart.rotation.y = -1.06
	var frame := Kit.new()
	frame.block(Vector3(0,0.69,0),Vector3(4.65,0.38,2.39),"417c85")
	for i in 9:
		frame.block(Vector3(-2+i*0.5,0.914,0),Vector3(0.48,0.07,2.4),"ae7545")
	for x in [-1.55,1.55]:
		for z in [-1.09,1.09]:
			frame.block(Vector3(x,0.4,z),Vector3(0.85,0.8,0.39),"333234")
			frame.block(Vector3(x,0.4,z*1.17),Vector3(0.45,0.45,0.12),"998272")
	frame.block(Vector3(1.65,1.83,0),Vector3(1.12,1.86,2.39),"277685")
	frame.block(Vector3(1.65,2.15,0),Vector3(1.14,0.75,2.4),"243f4c")
	frame.block(Vector3(1.65,2.8,0),Vector3(1.31,0.15,2.58),"c0cdb5")
	frame.block(Vector3(-1.0,1.21,1.24),Vector3(1.92,0.54,0.05),"f4dfb3")
	frame.build(cart,"Freight")
	var heavy := steel(cart,"b73524")
	heavy.rotation.y = -PI/2
	heavy.position = Vector3(-0.64,1.99,0)
	heavy.scale = Vector3(2.56,1.62,1.62)
	Kit.signboard(cart,Vector3(-1,1.21,1.27),"32 吨  易碎","9f2b1d",1.5)
	Kit.obstacle(cart,Vector3(0,1.4,0),Vector3(4.65,2.8,2.39),["freight"])
	var weigh := Kit.new()
	weigh.block(Vector3(-2.3,0.14,1.9),Vector3(1.4,0.28,1.15),"426659")
	weigh.block(Vector3(-2.3,0.31,1.9),Vector3(1.31,0.07,1.05),"616a64")
	weigh.block(Vector3(-2.3,0.91,1.55),Vector3(0.14,1.34,0.15),"8e5636")
	weigh.block(Vector3(-2.3,1.48,1.55),Vector3(1.2,0.53,0.21),"286559")
	weigh.block(Vector3(-2.3,1.48,1.67),Vector3(1.08,0.4,0.05),"edd7a7")
	weigh.build(cart)
	Kit.signboard(cart,Vector3(-2.3,1.48,1.71),"过 磅","553729",0.91)
	Kit.obstacle(cart,Vector3(-2.3,0.85,1.9),Vector3(1.4,1.7,1.15),["freight"])

static func winch(base: Node3D) -> void:
	var kit := Kit.new()
	for i in [-1,1]:
		kit.block(Vector3(i*0.61,0.52,0),Vector3(0.18,1.04,0.38),"794730")
		kit.block(Vector3(i*0.61,0.1,0),Vector3(0.3,0.2,1.1),"8c5936")
		kit.block(Vector3(i*0.61,0.8,0),Vector3(0.22,0.2,0.42),"53605a")
		ring(kit,Vector3(i*0.45,0.85,0),0.33,0.08,0.29,["804425"])
	ring(kit,Vector3(0,0.85,0),0.22,1.82,0.22,["71523d"])
	for i in 9:
		ring(kit,Vector3(i*0.085-0.34,0.85,0),0.265,0.072,0.05,["dab16c"])
	kit.block(Vector3(0,0.35,0.37),Vector3(1.37,0.42,0.07),"edcea0")
	kit.build(base)
	Kit.signboard(base,Vector3(0,0.37,0.415),"手 摇 轮","6b301f",1.1)
	Kit.obstacle(base,Vector3(0,0.56,0),Vector3(1.6,1.12,0.8),["left","right","reset","align"])
	for side in [-1,1]:
		var crank := Kit.new()
		var paint := "c74023" if side < 0 else "2a8c9e"
		ring(crank,Vector3.ZERO,0.42,0.084,0.065,[paint])
		for i in 3:
			crank.block(Vector3.ZERO,Vector3(0.085,0.78,0.05),paint,Vector3(i*PI/3,0,0))
		crank.block(Vector3(0.14*side,0.345,0),Vector3(0.36,0.125,0.125),"e0a14c")
		var lever := crank.build(base,"Left" if side<0 else "Right")
		lever.position = Vector3(side*0.92,0.86,0)
	var pump := Kit.new()
	pump.block(Vector3(1.39,0.59,-0.16),Vector3(0.17,1.18,0.17),"508e8a")
	pump.block(Vector3(1.62,1.1,-0.16),Vector3(0.57,0.17,0.17),"67a19c")
	pump.block(Vector3(1.84,1,-0.16),Vector3(0.15,0.27,0.16),"267771")
	pump.build(base,"Pump")
	var stream := Kit.new()
	for k in 7:
		stream.block(Vector3(1.84+sin(k)*0.042,0.85-k*0.12,-0.16),Vector3(0.092,0.109,0.09),"9edceb")
	stream.build(base,"Water").hide()
	var rope := Kit.new()
	rope.block(Vector3(0,0.91,-0.51),Vector3(0.13,1.83,0.1),"875332")
	rope.block(Vector3(0,1.78,-0.12),Vector3(0.12,0.12,0.81),"875332")
	rope.block(Vector3(0,1.61,0.25),Vector3(0.047,0.33,0.047),"f3d694")
	rope.block(Vector3(0,1.41,0.25),Vector3(0.31,0.09,0.083),"b21e18")
	rope.build(base,"Reset")
