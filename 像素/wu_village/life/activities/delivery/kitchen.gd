extends Node3D
## 原村 B022 的三套接器与两条替代上菜路线。高度以接收面为原点。
const Bowl = preload("../../../banquet/cast/bowl.gd")
const Cloud = preload("../../../banquet/cast/cloud_guest.gd")
const Leaf = preload("../../../banquet/cast/leaf.gd")
const Model = preload("../../scenery/shapes.gd")
const TRAY := Vector3(21.47,1.04,-7.27)
const LADDER := Vector3(17.5,0,-10.86)
const LEDGE := Vector3(18.72,3.03,-13.87)
const ROPE := Vector3(27.52,1.07,-9.1)
const STEEL := Vector3(20,0,-7.5)
var bowls: Array[Node3D] = []
var whale := Cloud.new()
var leaf := Leaf.new()
var food: Node3D
var _flower: Node3D
var _sugar: Node3D
var basket: Node3D
var cord: MeshInstance3D
var short_line: MeshInstance3D
var cover: Node3D
var caught: Node3D
var tape: Node3D
var roll: Node3D
var kettle: Node3D
var _sparks := []
var _flash := 0.0
var _at := Vector3.ZERO
var _marks: Array = []

func _ready() -> void:
	add_child(whale)
	whale.name = "OnlyCloudWhale"
	add_child(leaf)
	leaf.name = "LaughingLotus"
	for i in 3:
		var node := Bowl.new()
		node.name = ["Low","Roof","SkyBowl"][i]
		add_child(node)
		bowls.append(node)
		var bright := Model.hoop(self,Vector3.ZERO,1.03,0.045,"ffd75e",0.65)
		_marks.append(bright)
	food = _rice(self,Vector3.ZERO)
	_flower = Model.blocks(food,Vector3.UP*0.23,"Osmanthus",[[0,3,0,12,6,9,"faba25"],[4,3,4,6,5,9,"ffac11"],[-5,3,-6,6,6,11,"fda223"]])
	_sugar = Model.blocks(food,Vector3.UP*0.23,"Sugar",[[0,3,0,17,9,15,"be331d"],[-4,4,0,7,7,24,"d9592b"]])
	caught = Model.root(self,Vector3.ZERO,"Receiver")
	Model.dish(caught,Vector3(0,-0.22,0),0.61,0.42,0.48,"b97835")
	Model.hoop(caught,Vector3.ZERO,0.61,0.08,"fedc80")
	caught.hide()
	_table()
	_ladder()
	_cable()
	_cook()
	roll = Model.root(self,STEEL,"RollLift")
	Model.dish(roll,Vector3(0,1.25,0),0.85,0.85,2.5,"535864")
	for i in 7:
		Model.hoop(roll,Vector3.UP*2.52,0.31+0.085*i,0.072,"97a6ac")
	for i in [0.29,1.3,2.28]: Model.hoop(roll,Vector3.UP*i,0.87,0.08,"a68456")
	roll.position.y = -2.05
	for i in 14:
		var bit := Model.cube(self,Vector3.ZERO,Vector3(0.073,0.097,0.077),["ffbc50","fff1ab","ed7048"][i%3],0.5)
		bit.hide()
		_sparks.append(bit)

func _rice(parent: Node3D,p: Vector3) -> Node3D:
	return Model.blocks(parent,p,"Rice",[
		[0,0,0,44,31,35,"fff6d9"],[0,1,0,35,34,44,"fff5d9"],
		[0,0,0,33,43,32,"f2d49f"],[0,17,0,30,11,29,"fff7e1"],
		[-5,23,-4,7,2,6,"d9913d"],[9,23,5,8,2,7,"944524"]])

func _table() -> void:
	var table := Model.root(self,Vector3(23,0,-12),"LunchTable")
	Model.dish(table,Vector3.UP*0.92,1.44,1.44,0.16,"965134")
	Model.dish(table,Vector3.UP*1.01,1.3,1.33,0.045,"da9660")
	for x in [-0.77,0.77]:
		for z in [-0.77,0.77]:
			Model.cube(table,Vector3(x,0.43,z),Vector3(0.14,0.86,0.14),"633922")
	for i in 5: _stool(table,TAU*i/5)
	Model.shadow(table,1.37,1.34)
	Model.signpost(self,Vector3(24.94,0,-13.15),"一桌三碗",1.59)
	Model.body(table,Vector3(0,0.49,0),Vector3(1.62,0.98,1.62))

func _stool(table: Node3D,rad: float) -> void:
	var stool := Model.blocks(table,Vector3(cos(rad)*1.83,0,sin(rad)*1.83),"RedBench",[
		[0,45,0,58,12,45,"c13721"],[0,38,0,55,5,42,"982f1d"],[-21,18,0,7,36,31,"8f2e20"],
		[21,18,0,7,36,31,"ad3923"],[0,14,0,47,6,7,"c13516"]])
	stool.rotation.y = PI*0.5-rad

func _ladder() -> void:
	var root := Model.root(self,Vector3(18.75,0,-15.37),"Eaves")
	Model.cube(root,Vector3(0,3.87,-0.84),Vector3(3.65,0.22,1.74),"834a30")
	Model.cube(root,Vector3(0,3.34,0.17),Vector3(3.88,0.28,0.33),"97411c")
	for x in [-1.36,1.36]:
		for z in [-1.17,1.17]:
			Model.cube(root,Vector3(x,1.94,z),Vector3(0.23,3.87,0.23),"764021")
			Model.cube(root,Vector3(x,0.23,z),Vector3(0.42,0.46,0.42),"877465")
	for i in 18:
		Model.cube(root,Vector3((i-8.5)*0.231,3.98,-0.84),Vector3(0.18,0.135,2.03),"455467" if i%2 else "637279")
	for x in [-1.61,1.61]:
		Model.dish(root,Vector3(x,3.01,1.62),0.26,0.26,0.59,"b42d21",0.18)
		Model.hoop(root,Vector3(x,2.76,1.62),0.255,0.05,"ffc655",0.5)
		Model.cube(root,Vector3(x,2.56,1.62),Vector3(0.11,0.34,0.11),"dc7023")
	for x in [-0.46,0.46]:
		Model.span(self,LADDER+Vector3.RIGHT*x,LADDER+Vector3(x,3.75,-3.13),0.115,"9d6134")
	for i in 10:
		Model.cube(self,LADDER+Vector3(0,i*0.36,-0.30*i),Vector3(0.9,0.092,0.17),"dda35b")
	Model.signpost(self,LADDER+Vector3.LEFT*1.03,"借 梯",0.96)
	Model.body(self,Vector3(18.75,2.93,-14.7),Vector3(3.65,0.2,2.47))

func _cable() -> void:
	var pole := ROPE+Vector3.RIGHT*0.85-Vector3.UP*ROPE.y
	Model.cube(self,pole+Vector3.UP*3.32,Vector3(0.19,6.64,0.19),"7b5338")
	Model.cube(self,pole+Vector3(-0.4,6.67,0),Vector3(1.4,0.17,0.17),"7c4c29")
	basket = Model.root(self,ROPE,"Basket")
	Model.dish(basket,Vector3(0,-0.18,0),0.53,0.38,0.48,"c88d43")
	for y in [-0.34,-0.2,-0.06,0.05]: Model.hoop(basket,Vector3.UP*y,0.52+y*0.32,0.062,"f0be72")
	for x in [-0.48,0.48]: Model.span(basket,Vector3.RIGHT*x,Vector3.UP*0.75,0.047,"c48c4a")
	cord = Model.span(self,pole,ROPE,0.039,"ab6d37")
	short_line = Model.span(self,ROPE,ROPE+Vector3.UP,0.037,"c59f61")
	Model.signpost(self,pole+Vector3.RIGHT*0.63,"上 云",1.14)
	Model.shadow(self,0.44,0.52).position = ROPE*Vector3(1,0,1)+Vector3.UP*0.02

func _cook() -> void:
	var stand := Model.blocks(self,TRAY,"Dumplings",[
		[0,-23,0,144,15,89,"915131"],[-56,-65,0,12,82,66,"72442a"],[56,-65,0,12,82,66,"72442a"],
		[0,-65,0,114,8,9,"9e5534"],[0,-10,0,139,10,83,"e25a24"],[0,-4,0,123,5,70,"942e20"]])
	for x in [-0.43,0,0.43]:
		for z in [-0.18,0.18]:
			_rice(stand,Vector3(x,0.14,z)).scale = Vector3.ONE*0.71
	cover = Model.dish(stand,Vector3.UP*0.29,0.45,0.87,0.39,"cb8443")
	Model.hoop(cover,Vector3.UP*0.18,0.45,0.052,"ffe792")
	Model.signpost(self,TRAY+Vector3(-1.3,-1.04,0),"试吃",0.95)
	kettle = Model.blocks(self,Vector3(24.48,0,-7.28),"TeaBooth",[
		[0,73,0,81,11,66,"90462b"],[0,35,0,61,70,43,"7d4426"],[0,86,0,72,9,52,"d39a57"],
		[0,105,0,25,31,28,"e8e9cd"],[0,122,0,32,5,32,"165a78"],[0,124,0,25,4,26,"9b5b20"],
		[17,108,0,15,19,6,"e6e6d3"],[0,104,16,11,11,3,"c43b2d"]])
	Model.signpost(self,Vector3(25.84,0,-7.88),"喝 茶",0.84)

func burst(pos: Vector3) -> void:
	_flash = 0.56
	_at = pos

func animate(s,dt: float) -> void:
	var d: Dictionary = s.data
	var breakfast: bool = s.guest_at_nest()
	for i in 3:
		var p: Vector3 = s.flight.bowl(d,i)
		if breakfast and i==2:
			p=s.host.sites.square.reader.socket("nest").global_position+Vector3.UP*4.17
		bowls[i].display(p,s.flight.radius(d,i),d.wide==i,d.dishes[i]!="",dt)
		_marks[i].position = p+Vector3.UP*0.04
		_marks[i].scale = Vector3.ONE*s.flight.radius(d,i)
		_marks[i].visible = s.holds("rice") and d.dishes[i]=="" and not breakfast
	_flower.visible=d.flavor=="flower"
	_sugar.visible=d.flavor=="sugar"
	whale.position = bowls[2].position
	whale.move(s.clock,d.pause>0)
	leaf.position = d.leaf-Vector3.UP*0.15
	leaf.move(s.clock,dt)
	var hint: Vector3=d.get("frog_hint",Vector3.ZERO)
	leaf.frog.position.x=move_toward(leaf.frog.position.x,hint.x,dt*2.1)
	leaf.frog.position.z=move_toward(leaf.frog.position.z,hint.z,dt*2.1)
	roll.position.y = move_toward(roll.position.y,0.44 if d.raised else -2.05,dt*5.6)
	cover.visible = d.issued=="" and s.clock>120 and not s.close(TRAY,5.0)
	var top := Vector3(ROPE.x,6.6,ROPE.z)
	var end: Vector3 = bowls[2].position+Vector3.UP*1.68
	cord.visible = not d.pond and not breakfast
	if cord.visible: Model.beam(cord,top,end)
	var point := top.lerp(end,clampf((s.progress-1.0)/1.32,0,1)) if s.state=="rope" else top
	basket.position = ROPE.lerp(point-Vector3.UP*0.95,minf(1,s.progress)) if s.state=="rope" else ROPE
	Model.beam(short_line,point,basket.position+Vector3.UP*0.75)
	_flash -= dt
	for i in _sparks.size():
		var piece: Node3D = _sparks[i]
		piece.visible = _flash>0
		if _flash<=0: continue
		var t := 0.56-_flash
		piece.position = _at+Vector3(cos(i*4.9)*2.7,4.6-t*7.9,sin(i*4.9)*2.7)*t
		piece.scale = Vector3.ONE*maxf(0.01,_flash*2)
