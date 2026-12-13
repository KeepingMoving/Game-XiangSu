extends RefCounted
## 木字、校具和粉笔色窗台。根部是地面，接物平面沿用飞行规则的高度。
const M=preload("../../scenery/shapes.gd")
const Flight=preload("../delivery/flight.gd")
const PALETTE:={"O":"d76331","I":"e2ac39","U":"258779","L":"4975ae"}
const PARCHMENT:="ffebaf"
const WOOD:="85502f"

static func glyph(parent: Node3D,id: String) -> Node3D:
	var top:=M.root(parent,Vector3.ZERO,"Letter"+id)
	var color: String=PALETTE[id]
	if id=="O":
		M.hoop(top,Vector3.ZERO,0.78,0.17,color)
		M.hoop(top,Vector3.UP*0.08,0.78,0.046,PARCHMENT)
		for i in 12:
			var a:=PI*i/6
			var pin:=M.cube(top,Vector3(sin(a)*0.782,0,cos(a)*0.782),Vector3(0.078,0.18,0.189),"a83e1b")
			pin.rotation.y=a
	elif id=="U":
		M.blocks(top,Vector3.ZERO,"Rim",[
			[-83,0,0,14,12,146,color],[83,0,0,14,12,146,color],[0,0,-83,113,12,16,color],
			[-58,0,-74,32,12,22,color],[58,0,-74,32,12,22,color],
			[-84,1,64,17,14,13,PARCHMENT],[84,1,64,17,14,13,PARCHMENT],
			[0,0,-91,14,13,12,"eaba4f"]])
	elif id=="I":
		M.blocks(top,Vector3.ZERO,"Jack",[
			[0,0,0,18,185,14,color],[0,86,0,74,14,17,"ba7732"],[0,-85,0,62,15,17,"ba7732"],
			[0,0,8,6,147,3,PARCHMENT],[-27,86,9,8,7,2,PARCHMENT],[27,86,9,8,7,2,PARCHMENT],
			[0,0,13,25,24,9,"c46227"],[0,0,19,14,12,5,"ffdc7c"]])
	elif id=="L":
		M.blocks(top,Vector3.ZERO,"Turn",[
			[-43,0,-5,29,12,121,color],[8,0,42,113,12,30,color],[-43,7,-8,5,2,107,PARCHMENT],
			[2,7,43,97,2,5,PARCHMENT],[58,7,43,19,3,14,"ffd35b"],[49,7,43,13,3,32,"ffd35b"],
			[-47,0,44,27,13,25,"638ac7"]])
	return top

static func world(parent: Node3D,id: String) -> Node3D:
	var whole:=M.root(parent,Vector3.ZERO,"Mount"+id)
	var board:=glyph(whole,id)
	board.name="Board"
	var ht: float=Flight.RAIL_HEIGHT.get(id,0.925)
	board.position.y=ht
	if id in ["O","U"]:
		var net:=M.root(whole,Vector3.UP*ht,"Web")
		for i in 9:
			var theta:=TAU*float(i)/9.0
			M.span(net,Vector3(cos(theta)*0.77,0,sin(theta)*0.77),Vector3.DOWN*0.34,0.028,"f8cc7a")
		M.hoop(net,Vector3.DOWN*0.21,0.30,0.025,"edb565")
		for side in [-1,1]:
			M.cube(net,Vector3(side*0.77,-ht*0.5,0),Vector3(0.086,ht,0.09),WOOD)
	if id=="L":
		M.blocks(whole,Vector3.ZERO,"Ledge",[
			[0,8,0,54,11,49,WOOD],[0,87,0,9,163,9,WOOD],[0,162,0,25,15,29,"f1cb61"]])
	return whole

static func rack(parent: Node3D,p: Vector3) -> Node3D:
	var root:=M.blocks(parent,p,"SchoolBench",[
		[0,97,0,301,113,17,WOOD],[0,102,10,288,91,8,"245044"],
		[0,165,0,318,12,52,"3c625d"],[0,159,12,307,9,6,"b6693a"],
		[0,44,20,307,10,35,"ce8652"],[0,17,0,245,10,13,WOOD]])
	for side in [-1,1]:
		M.cube(root,Vector3(side*1.32,0.75,0.0),Vector3(0.15,1.5,0.21),WOOD)
		M.cube(root,Vector3(side*1.32,0.104,0),Vector3(0.29,0.18,0.63),"827865")
	var sign:=M.label(root,Vector3(0,1.85,0.16),"吴响的活字摊","fff1c9",1.79)
	sign.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	var i:=0
	for id in PALETTE:
		var obj:=glyph(root,id)
		obj.position=Vector3(-1.06+0.706*i,1.03,0.22)
		obj.scale=Vector3.ONE*0.32
		if id!="I": obj.rotation.x=-PI*0.5 if id=="U" else PI*0.5
		M.cube(root,Vector3(obj.position.x,0.606,0.19),Vector3(0.20,0.054,0.066),PALETTE[id])
		i+=1
	return root

static func window_frame(parent: Node3D,p: Vector3) -> Node3D:
	var root:=M.blocks(parent,p,"PaperWindow",[
		[0,70,-27,221,134,24,"9a552c"],[0,78,-11,203,112,12,"78a896"],
		[0,142,1,258,16,87,"b77537"],[0,154,42,239,9,8,"e6c37a"],
		[0,273,-29,241,15,24,"93522c"],[0,284,-27,271,15,62,"46575b"],
		[0,295,-30,251,9,49,"6f7570"]])
	for side in [-1,1]:
		M.cube(root,Vector3(side*1.13,1.47,-0.22),Vector3(0.17,2.71,0.21),WOOD)
		M.cube(root,Vector3(side*1.13,0.175,-0.19),Vector3(0.35,0.35,0.65),"958571")
	for i in 12:
		M.cube(root,Vector3(-1.24+i*0.225,2.94,-0.27),Vector3(0.093,0.093,0.68),"596467")
	var sign:=M.label(root,Vector3(0,0.98,0.02),"送进小窗","ffdd91",1.23)
	sign.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	var screen:=M.blocks(root,Vector3(0,2.68,-0.15),"Latch",[
		[0,-59,0,204,115,10,"be8448"],[0,-58,7,193,98,5,"f8dda3"],[0,-57,11,183,7,4,WOOD],
		[-39,-58,11,6,101,4,WOOD],[39,-58,11,6,101,4,WOOD],[0,-107,11,37,9,9,WOOD]])
	return screen

static func stationery(parent: Node3D,index: int) -> Node3D:
	if index==0:
		return M.blocks(parent,Vector3.ZERO,"Pencil",[[0,0,0,58,10,10,"f8bb39"],[-29,0,0,13,8,8,"e6bd93"],
			[-38,0,0,6,4,4,"373940"],[26,0,0,8,11,11,"c0ccc9"],[33,0,0,9,10,10,"c35342"]])
	if index==1:
		var chalk:=M.blocks(parent,Vector3.ZERO,"Chalk",[[0,0,0,36,22,24,"3d796e"],[0,0,13,28,12,4,"f9d394"]])
		for i in 3: M.cube(chalk,Vector3(-0.104+i*0.105,0.14,0),Vector3(0.062,0.14+i*0.04,0.088),["fbf8ef","ff988a","e4deab"][i])
		return chalk
	return M.blocks(parent,Vector3.ZERO,"Notes",[[0,0,0,38,9,32,"537b9e"],[0,1,1,36,8,32,"ffebc4"],
		[0,7,0,38,4,32,"6496af"],[0,10,-7,24,3,9,"f9db9d"],[-15,3,0,4,14,32,"29384f"]])
