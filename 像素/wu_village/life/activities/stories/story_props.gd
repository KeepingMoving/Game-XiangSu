extends RefCounted
const M = preload("../../scenery/shapes.gd")

static func umbrella(parent: Node3D,p: Vector3,colors: Array) -> Node3D:
	var node := M.root(parent,p,"Umbrella")
	M.cube(node,Vector3.UP*1.14,Vector3(0.065,2.3,0.065),"885637")
	M.dish(node,Vector3.UP*0.09,0.19,0.33,0.18,"705448")
	var canopy := M.root(node,Vector3.UP*2.24,"Canopy")
	M.dish(canopy,Vector3.ZERO,0.23,1.24,0.56,colors[0])
	M.dish(canopy,Vector3.UP*0.26,0.085,0.29,0.18,colors[1])
	for i in 12:
		var v := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12.0)
		M.span(canopy,v*0.10+Vector3.UP*0.32,v*1.247-Vector3.UP*0.26,0.032,colors[1])
		var skirt := M.cube(canopy,v*1.185-Vector3.UP*0.37,Vector3(0.62,0.21,0.057),colors[i%2])
		skirt.rotation.y = i*TAU/12.0
	return canopy

static func seat(parent: Node3D,p: Vector3) -> Node3D:
	return M.blocks(parent,p,"Bench",[
		[0,43,0,64,11,42,"dc623d"],[0,36,0,59,5,40,"a93421"],
		[-24,18,0,7,36,34,"863520"],[24,18,0,7,36,34,"8d301b"],[0,14,0,48,5,9,"923725"]])

static func table(parent: Node3D,p: Vector3) -> Node3D:
	return M.blocks(parent,p,"TeaTable",[
		[0,85,0,140,10,83,"a86231"],[0,90,0,135,2,77,"d89d5a"],
		[-55,41,0,12,82,48,"784421"],[55,41,0,12,82,48,"88522a"],[0,16,0,121,9,8,"925421"],
		[9,101,17,20,19,20,"e9e9d7"],[9,112,17,23,4,23,"408da6"],[-36,95,0,16,9,23,"ffdd82"]])

static func goose(parent: Node3D,p: Vector3) -> Node3D:
	var c := ["f0cf61","ffeeba","e7401c","ef8d35"]
	var guest := M.blocks(parent,p,"Goose",[
		[0,36,0,67,47,59,c[0]],[0,61,0,75,49,61,c[0]],[0,86,0,57,15,48,c[0]],
		[0,44,22,54,34,23,c[1]],[0,58,36,10,6,4,"563832"],[-20,9,12,22,17,33,c[2]],
		[20,9,12,22,17,33,c[2]],[-16,68,31,8,11,6,"302a27"],[16,68,31,8,11,6,"302a27"],
		[-28,59,31,11,6,5,c[3]],[28,59,31,11,6,5,c[3]]])
	M.blocks(guest,Vector3.ZERO,"Crest",[[0,95,0,15,19,31,c[2]],[0,58,38,16,9,17,c[3]],[-38,51,0,14,41,38,c[1]],[38,51,0,14,41,38,c[1]]])
	M.shadow(guest)
	return guest

static func laundry(parent: Node3D,p: Vector3) -> Node3D:
	var frame := M.root(parent,p,"Sheet")
	for x in [-2.43,2.43]:
		M.cube(frame,Vector3(x,-1.02,0),Vector3(0.11,3.95,0.11),"795034")
	M.cube(frame,Vector3(0,0.85,0),Vector3(5.11,0.08,0.08),"865932")
	var cloth := M.root(frame,Vector3.ZERO,"Cotton")
	for i in 12:
		var x := (i-5.5)*0.369
		M.cube(cloth,Vector3(x,0,sin(i*1.78)*0.038),Vector3(0.38,1.76,0.08),"efe2bd" if i%2 else "e2cfac")
		M.cube(cloth,Vector3(x,-0.77,0.069),Vector3(0.38,0.071,0.065),"bb6952")
		if i%3==0: M.cube(cloth,Vector3(x,0.86,0.09),Vector3(0.096,0.21,0.08),"af622c")
	return cloth
