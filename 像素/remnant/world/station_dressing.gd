extends RefCounted
## Non-interactive set dressing and repeatable stepped bronze silhouettes.

const Kit := preload("res://remnant/world/voxel_set.gd")


func dress_station(g: Kit) -> void:
	_intake(g)
	_arcade(g)
	_operations(g)
	_platform_detail(g)
	# A hint of the tree's silhouette has already pushed through the tiled wall.
	for i in range(9):
		g.b(-5.9+i*0.62,3.42+i*0.11,-5.15,0.90,0.28,0.53,"708762")
		if i%3 == 0:
			g.b(-5.9+i*0.62,3.9+i*0.11,-5.15,0.22,0.7,0.31,"a08c55")


func _intake(g: Kit) -> void:
	for side in [-1,1]:
		var x: float = side*7
		# Checkpoint crates with inset corners, canvas bands, clasp and stencil.
		for i in range(3):
			var z: float = 13.7+i*1.13
			g.b(x,0.48,z,1.4,0.96,1.02,"677665",true)
			g.b(x,0.95,z,1.48,0.15,1.07,"8a8d71")
			for d in [-0.49,0.49]:
				g.b(x+d,0.50,z,0.11,1.0,1.07,"424e46")
		g.b(x,1.52,15.35,1.28,0.90,0.96,"687359",true)
		g.letter(Vector3(x,1.54,15.846),"B / 03",0.24,"e3d3a3")
	for x in [-5.1,5.1]:
		for row in range(2):
			for col in range(3):
				g.b(x+(col-1)*0.63+0.12*(row%2),0.16+row*0.27,17.5,0.65,0.28,0.62,"8e8166",true)
	# Left station diagram and analog clock, seen on leaving or returning.
	g.b(-7.8,2.1,19.81,7.55,3.6,0.20,"30464a")
	g.b(-7.8,2.1,19.64,7.30,3.35,0.08,"c5c4a9")
	g.letter(Vector3(-7.8,3.22,19.575),"03     青铜诡面站     线路图",0.38,"234849",PI)
	for i in range(6):
		g.b(-10.1+i*0.9,2.0,19.56,0.94,0.12,0.05,"27847b")
		g.b(-10.1+i*0.9,2.0,19.53,0.27,0.27,0.045,"af7146")
	g.b(0,1.92,19.83,3.1,3.84,0.23,"3b5456",true)
	for i in range(9):
		g.b(0,0.25+i*0.42,19.66,3.05,0.08,0.1,"76918a")
	# Suspended parallel conduits give the hall a strong vanishing point.
	for j in [5.9,6.3,6.7]:
		g.b(j,4.47,7.2,0.18,0.22,25,"986e4b")
	for z in [-1,5,11,17]:
		g.b(6.32,4.34,z,1.3,0.15,0.15,"394a49")


func _arcade(g: Kit) -> void:
	# Shuttered storefronts and a four-colour packet vending bank.
	g.b(-15.62,1.63,5.57,0.37,3.29,5.2,"385050")
	for i in range(13):
		g.b(-15.38,0.28+i*0.23,5.57,0.11,0.08,5.01,"778886")
	for i in range(3):
		var z := 2.1+i*1.21
		g.b(-6.5,1.0,z,0.91,2.0,1.04,"706c54",true)
		g.b(-6.01,1.23,z,0.07,1.06,0.83,"334b4b")
		for n in range(6):
			g.b(-5.95,1.0+(n%2)*0.40,z-0.24+floori(n/2.0)*0.23,0.08,0.23,0.13,["c78352","9ea06a","bdad82","72a89a"][n%4])
	for at in [Vector3(-13.3,0,6.7),Vector3(-8.6,0,0.5),Vector3(-13.8,0,3.1),Vector3(-8.8,0,7.2)]:
		# Empty mannequins on thin plinths provide visual context for the impostors.
		g.b(at.x,0.09,at.z,0.64,0.18,0.61,"59625d")
		g.b(at.x,0.55,at.z,0.15,0.83,0.16,"657169")
		g.b(at.x,1.17,at.z,0.46,0.56,0.30,"bfb9a2")
		g.b(at.x,1.55,at.z,0.16,0.18,0.19,"aaa68e")
		g.b(at.x,1.79,at.z,0.31,0.36,0.34,"c4c3aa")
		for side in [-1,1]:
			g.b(at.x+side*0.28,1.22,at.z,0.12,0.4,0.15,"afac98")


func _operations(g: Kit) -> void:
	# CRT banks; every pixel line is a box instance in the same material batch.
	for i in range(3):
		var x := 12.00+i*1.03
		g.b(x,1.45,0.48,0.93,0.68,0.4,"213e45")
		g.b(x,1.45,0.704,0.75,0.50,0.04,"376f6d")
		for j in range(3):
			g.b(x-0.10+j*0.08,1.55-j*0.10,0.74,0.46-j*0.09,0.035,0.025,"78d9b4",false,Kit.FIXTURE)
		g.b(x,1.076,1.15,0.76,0.035,0.32,"84978a")
	for i in range(4):
		var x := 8.0+i*1.06
		g.b(x,1.59,-4.51,0.96,3.18,0.50,"465e5d",true)
		for j in range(3):
			g.b(x,0.66+j*0.84,-4.23,0.83,0.70,0.06,"6d817a")
			g.b(x-0.25,0.59+j*0.84,-4.17,0.13,0.15,0.06,"d3af6c")
	g.b(9.08,2.4,3.48,5.2,0.12,0.60,"374c4a")
	g.b(9.08,2.34,3.48,4.9,0.04,0.4,"ddedd0",false,Kit.FIXTURE)
	for x in [6.72,11.5]:
		g.b(x,3.15,3.48,0.05,1.5,0.05,"3c5554")


func _platform_detail(g: Kit) -> void:
	# Ligne 03 signage repeats along the far wall, a landmark across both tracks.
	for x in [-15,-2,12]:
		g.b(x,3.4,-25.58,8.3,2.4,0.15,"d8c9a5")
		g.b(x,4.46,-25.46,8.3,0.24,0.08,"4e9d8b")
		g.letter(Vector3(x,3.65,-25.48),"03  青 铜 诡 面 站",0.63,"24474a")
		g.letter(Vector3(x,2.96,-25.46),"BRONZE MASK STATION",0.28,"6c7061")
	for x in [-11.2,2.5,12.8]:
		g.b(x,0.64,-8.2,2.65,0.20,0.68,"b39569",true)
		g.b(x,1.01,-8.47,2.65,0.52,0.13,"927952",true)
		for d in [-0.92,0.92]:
			g.b(x+d,0.33,-8.2,0.14,0.65,0.45,"4e5f59")
	# Hanging clock with stepped brass bezel and offset hands.
	g.b(-8.62,4.7,-13.32,0.17,2.0,0.2,"756b51")
	g.b(-8.62,3.87,-13.32,1.17,1.55,0.26,"76674d")
	g.b(-8.62,3.87,-13.32,1.55,1.13,0.26,"76674d")
	g.b(-8.62,3.87,-13.15,1.01,1.35,0.08,"d7d7b5")
	g.b(-8.62,3.87,-13.15,1.35,0.96,0.08,"d7d7b5")
	g.b(-8.62,4.03,-13.08,0.09,0.47,0.07,"2d4b4c")
	g.b(-8.42,3.84,-13.08,0.43,0.08,0.07,"2d4b4c")


func bronze_tree(g: Kit, p: Vector3) -> void:
	# Three stepped tiers, upward-facing bronze birds and small suspended fruits.
	for layer in range(15):
		var width := 1.35-float(layer)*0.044
		g.b(p.x+0.13*sin(layer*0.64),p.y+0.24+layer*0.46,p.z,width,0.49,width,"74845e",layer<5)
		if layer%3 == 0:
			g.b(p.x,p.y+0.24+layer*0.46,p.z,width+0.14,0.11,width+0.14,"b39d64")
	for tier in range(3):
		for i in range(5):
			var angle := i*TAU/5+tier*0.61
			var limb := Vector3(cos(angle),0,sin(angle))
			var n := 8-tier
			for step in range(n):
				var at := p+limb*(step+0.8)*0.59+Vector3.UP*(1.25+tier*1.65+step*0.13)
				g.box(at,Vector3(0.82,0.29,0.82),Color("70876a") if step%3 else Color("ac9861"))
				if step%3==0:
					g.box(at+Vector3.UP*0.23,Vector3(0.15,0.32,0.16),Color("97ce93"))
			var tip := p+limb*(n-0.2)*0.59+Vector3.UP*(1.25+tier*1.65+(n-1)*0.13)
			g.box(tip+Vector3.UP*0.33,Vector3(0.26,0.6,0.29),Color("ac9760"))
			g.box(tip+Vector3.UP*0.7,Vector3(0.74,0.30,0.34),Color("bda76c"))
			g.box(tip+Vector3(0.23,0.91,0),Vector3(0.24,0.32,0.27),Color("c5bb79"))
			g.box(tip+Vector3(0.43,0.91,0),Vector3(0.22,0.1,0.17),Color("c3a263"))
			g.box(tip-Vector3.UP*0.4,Vector3(0.07,0.7,0.07),Color("b99659"))
			g.box(tip-Vector3.UP*0.79,Vector3(0.3,0.26,0.31),Color("67dcac"),false,Kit.BEACON)
	for i in range(9):
		var angle := i*TAU/9
		for step in range(6):
			var at := p+Vector3(cos(angle),0,sin(angle))*step*0.71
			g.box(at+Vector3.UP*0.13,Vector3(0.86,0.23,0.8),Color("718266"))


func altar_walls(g: Kit) -> void:
	# Monumental sun-wheel inlaid in the tunnel end, visible behind the tree.
	g.b(-47.28,3.66,-16.65,0.16,6.82,11.4,"293e3c")
	for i in range(56):
		var a := TAU*i/56.0
		g.b(-47.14,3.78+sin(a)*2.93,-16.65+cos(a)*2.93,0.22,0.39,0.36,"a89660")
		if i%2 == 0:
			g.b(-47.10,3.78+sin(a)*3.38,-16.65+cos(a)*3.38,0.24,0.17,0.18,"71b39a",false,Kit.BEACON)
		if i%7 == 0:
			for j in range(7):
				g.b(-47.08,3.78+sin(a)*j*0.39,-16.65+cos(a)*j*0.39,0.28,0.22,0.24,"948156")
	for side in [-1,1]:
		var z: float = -15.65+side*13.86
		for i in range(6):
			var x := -45.6+i*4.36
			var h := 3.75+(i%3)*0.68
			g.b(x,h*0.5,z,1.89,h,0.44,"46574e")
			for j in range(5):
				g.b(x,0.6+j*0.57,z-side*0.29,1.12-0.14*(j%3),0.12,0.18,"897c5c")
			g.b(x+0.70,h*0.53,z-side*0.27,0.10,h*0.75,0.12,"669179")


func bronze_mask(g: Kit, p: Vector3, scale_m: float) -> void:
	# One-sided bronze face seen from the front (+Z), in a stepped cast reveal.
	var pieces := [
		[0,0,0,1.48,0.96,0.42,"396957"],[0,-0.49,0.08,1.02,0.35,0.45,"39735e"],
		[0,-0.63,0.18,0.62,0.20,0.37,"a18750"],[0,-0.36,0.36,0.78,0.14,0.16,"d3a864"],
		[0,-0.44,0.40,0.53,0.055,0.13,"313c32"],[0,0.12,0.37,0.21,0.67,0.44,"bea365"],
		[0,-0.09,0.48,0.38,0.20,0.29,"d3b072"],[0,0.55,0,0.77,0.2,0.44,"b9a265"],
		[0,0.72,-0.01,0.26,0.28,0.30,"5e9578"]]
	for s in [-1,1]:
		pieces.append_array([
			[s*0.49,0.29,0.23,0.78,0.19,0.23,"baa263"],[s*0.7,0.40,0.2,0.41,0.18,0.24,"ddba76"],
			[s*0.49,0.10,0.33,0.53,0.22,0.36,"5a9a7d"],[s*0.49,0.11,0.58,0.27,0.19,0.26,"d5bb77"],
			[s*0.49,0.12,0.74,0.13,0.13,0.08,"76d8af"],[s*0.67,-0.16,0.26,0.36,0.18,0.20,"5c8d74"],
			[s*0.94,0.22,-0.03,0.52,0.25,0.23,"c3a367"],[s*1.17,0.40,-0.07,0.19,0.37,0.20,"c8ab74"],
			[s*1.12,0.58,-0.08,0.30,0.13,0.20,"76997a"],[s*0.82,-0.24,0,0.15,0.44,0.16,"b69a61"]])
	for v in pieces:
		g.box(p+Vector3(v[0],v[1],v[2])*scale_m,Vector3(v[3],v[4],v[5])*scale_m,Color(v[6]))
