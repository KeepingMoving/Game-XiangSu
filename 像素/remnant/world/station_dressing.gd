extends RefCounted
## Non-interactive set dressing and repeatable stepped bronze silhouettes.

const Kit := preload("res://remnant/world/voxel_set.gd")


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
