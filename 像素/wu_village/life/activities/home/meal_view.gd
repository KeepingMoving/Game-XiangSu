extends Node3D
## 固定取景的桌、灯、帘与礼物。摆法和事件从已确认的现场事实读入。
const M = preload("../../scenery/shapes.gd")
const Props = preload("../stories/story_props.gd")
const Asset = preload("feast.glb")
const Visit = preload("visit.gd")
const TABLE := Vector3(-14,0,10.75)
const HEAT := Vector3(-15.09,0,6.95)
const LENS := Vector3(-11.05,1.12,12.96)
const FILM := Vector3(-11,1.86,8.58)
const START := Vector3(-14.3,1.19,13.7)
const LEAF := Vector3(-16.16,0.15,13.74)
const BOWL := Vector3(-17.25,2.88,8.66)
const LIP := Vector3(-14.81,0.77,13.8)
const KNOT := Vector3(-11,0.97,13.9)
const DOORS := [Vector3(-16,0,14.7),Vector3(-14.15,0,14.7),Vector3(-12.3,0,14.7)]
var feast: Dictionary = {}
var groups := {}
var time := 0.0
var sundot: MeshInstance3D
var light: OmniLight3D
var potato: Array[Node3D] = []
var rind: Array[Node3D] = []
var basin: Node3D
var steam := []
var projector: Node3D
var shadow: Node3D
var poster: Node3D
var leaf: Node3D
var ball: Node3D
var rail: Node3D
var fruit: Node3D
var luggage: Node3D
var edge: Node3D
var board: Node3D
var gifts := {}
var mug: Node3D
var chair: Node3D
var tray: Node3D

func _ready() -> void:
	var pack: Node3D = Asset.instantiate()
	for group in pack.get_children():
		for piece in group.get_children(): piece.owner = null
		group.owner = null
		pack.remove_child(group)
		add_child(group)
		group.position = TABLE
	pack.free()
	for part in get_node("Feast").get_children(): feast[part.name] = part
	for id in Visit.FREE:
		groups[id] = M.root(self,Vector3.ZERO,id.capitalize())
		groups[id].hide()
	sundot = M.dish(groups.box,HEAT+Vector3.UP*0.28,0.4,0.46,0.017,"ffd965",0.65,0.66)
	light = OmniLight3D.new()
	groups.box.add_child(light)
	light.light_color = Color("ffb557")
	light.omni_range = 2.2
	light.light_energy = 1.27
	for i in 5:
		steam.append(M.dish(self,Vector3.ZERO,0.041,0.03,0.066,"f5ead6",0.37,0.27))
	M.body(self,TABLE+Vector3.UP*0.42,Vector3(1.44,0.84,0.93))
	M.shadow(self,0.89,0.59).position=TABLE+Vector3.UP*0.037
	_grill()
	_cinema()
	_relay()
	_bells()
	_gifts()

func _grill() -> void:
	var kiln := M.blocks(groups.potato,HEAT,"Brazier",[
		[0,25,0,152,50,87,"566468"],[0,55,0,174,14,99,"49443c"],
		[0,20,48,99,32,11,"372526"],[0,15,56,87,17,8,"d64720"],[0,18,59,61,11,4,"ed9b3a"],
		[-79,16,0,8,33,82,"834638"],[79,16,0,8,33,82,"834638"]])
	for i in 9: M.cube(kiln,Vector3((i-4)*0.18,0.65,0),Vector3(0.056,0.05,0.82),"473a33")
	for i in 3:
		var yam := M.blocks(kiln,Vector3((i-1)*0.54,0.84,0),"Yam",[
			[0,0,0,34,29,43,"c5603e"],[0,0,0,26,19,64,"aa462e"],[0,10,0,22,12,37,"e47a46"],
			[0,-11,0,26,8,45,"fca528"],[-5,-13,0,14,7,39,"ffdc75"],[0,0,33,12,8,12,"853426"]])
		potato.append(yam)
		rind.append(M.blocks(yam,Vector3(0,0.14,0),"Scorch",[[0,0,0,28,6,43,"522f24"]]))
	basin = M.root(groups.potato,HEAT+Vector3.LEFT,"Bath")
	M.dish(basin,Vector3.UP*0.23,0.62,0.47,0.45,"5189a1")
	M.hoop(basin,Vector3.UP*0.456,0.61,0.074,"ece1c6")
	M.dish(basin,Vector3.UP*0.47,0.56,0.55,0.029,"78d4df",0.1)

func _cinema() -> void:
	var c: Node3D = groups.cloth
	var sheet := Props.laundry(c,FILM)
	sheet.get_parent().scale = Vector3(0.61,0.93,1)
	poster = M.blocks(c,FILM+Vector3.BACK*0.14,"Pitch",[
		[0,0,0,241,133,8,"2f845c"],[0,0,5,3,126,4,"a4d6a2"],
		[-106,0,6,22,54,4,"f8d6ad"],[106,0,6,22,54,4,"f8d6ad"]])
	M.hoop(poster,Vector3.BACK*0.11,0.29,0.02,"ffdc91",0.76).rotation.x=PI/2
	ball = M.dish(poster,Vector3.BACK*0.16,0.113,0.11,0.09,"ffe49a",0.91)
	ball.rotation.x=PI/2
	projector = M.blocks(c,LENS,"Lamp",[[0,-49,0,10,113,10,"6f4223"],[0,-103,0,49,16,45,"9d795d"],
		[0,0,0,52,41,47,"36736a"],[0,0,-33,31,27,25,"87453d"],[0,0,-47,26,24,7,"fdc56a"]])
	M.hoop(projector,Vector3(0,0.38,0),0.31,0.085,"edc369").rotation.x=PI/2
	shadow = M.root(c,Vector3(-11.14,0,10.63),"Backdrop")
	M.dish(shadow,Vector3.UP*0.062,0.94,0.91,0.024,"25343f",0,0.6)
	M.cube(shadow,Vector3.UP*2.5,Vector3(1.91,0.13,1.8),"da9961")
	for i in 11:
		M.cube(shadow,Vector3(0.84,2.43-i*0.113,0),Vector3(0.07,0.087,1.77),"bc8252")
	M.label(c,Vector3(-10.31,1.46,11.47),"拉帘","f9e7af",0.53)
	chair=Props.seat(c,Vector3(-11.14,0,10.63))
	mug=M.dish(c,Vector3(-11.15,0.46,11.46),0.27,0.21,0.48,"ffefcb")

func _relay() -> void:
	leaf = M.root(groups.leaf,LEAF,"Plate")
	M.dish(leaf,Vector3.ZERO,0.89,0.71,0.17,"70a740")
	M.hoop(leaf,Vector3.UP*0.09,0.85,0.038,"e2e95c")
	for i in 8:
		M.span(leaf,Vector3.UP*0.096,Vector3(0.76*cos(i*0.785),0.096,0.76*sin(i*0.785)),0.031,"c4d144")
	fruit = M.blocks(groups.leaf,START,"Date",[[0,0,0,25,26,25,"d04026"],[0,13,0,16,5,17,"e76428"],[5,16,0,14,6,9,"7f9e3b"]])
	Props.table(groups.leaf,START-Vector3.UP*START.y)
	M.dish(groups.leaf,BOWL-Vector3.UP*0.21,0.58,0.29,0.43,"346a81")
	M.hoop(groups.leaf,BOWL,0.57,0.078,"fff0bc",0.41)
	M.label(groups.leaf,BOWL+Vector3.UP*0.34,"檐碗","ffdfa7",0.62)
	M.cube(groups.leaf,BOWL+Vector3(-0.18,-0.5,0),Vector3(1.29,0.12,1.06),"734730")

func _bells() -> void:
	for i in 3:
		var p: Vector3=DOORS[i]
		var miniature := M.blocks(groups.door,p,"PaperHouse",[
			[0,65,0,132,131,32,"e3b173"],[0,83,-18,75,97,7,"a73323"],[0,80,-24,10,12,6,"ffdd6f"],
			[0,132,0,154,17,52,"714839"],[0,148,0,132,14,49,"593d36"],[0,162,0,92,14,36,"714839"]])
		var marks: int=[3,1,2][i]
		for j in marks:
			M.cube(miniature,Vector3(0.19*(j-0.5*(marks-1)),1.04,-0.23),Vector3(0.12,0.14,0.07),"ffe795",0.28)
	rail=M.hoop(groups.door,DOORS[1],0.76,0.051,"ffe181",0.5)
	board = M.blocks(groups.bell,LIP,"SeeSaw",[[0,0,0,332,13,76,"b57c45"],[-120,8,0,64,4,72,"d4cead"],[121,8,0,61,5,72,"ac3723"]])
	M.dish(groups.bell,LIP-Vector3.UP*0.4,0.06,0.51,0.72,"705f57")
	edge = Props.seat(groups.bell,Vector3(-16.52,0,12.26))
	luggage = M.blocks(groups.bell,Vector3.ZERO,"Luggage",[[0,25,0,76,51,55,"bd7b3d"],[0,46,0,79,7,58,"f6b958"],[0,52,0,53,9,47,"849037"],[0,25,30,33,22,3,"e7d6b4"]])
	M.cube(groups.bell,KNOT-Vector3.UP*0.49,Vector3(0.12,1.08,0.15),"864a2f")
	M.dish(groups.bell,KNOT,0.14,0.34,0.43,"e19728")
	M.hoop(groups.bell,KNOT-Vector3.UP*0.21,0.34,0.057,"ffe68c")

func _gifts() -> void:
	gifts.H01 = feast.Net
	gifts.H02 = M.blocks(self,Vector3(-18.5,0,11.45),"Roast",[
		[0,38,0,95,76,65,"516962"],[0,78,0,104,12,73,"3a423e"],[0,41,35,47,29,4,"b34b25"],
		[-16,90,0,27,24,45,"af5934"],[19,91,0,21,19,43,"ed9e54"],[-40,114,-25,7,84,7,"815838"]])
	M.label(gifts.H02,Vector3(-0.39,1.41,-0.24),"慢烤","fff1d6",0.7)
	gifts.H03 = M.root(self,Vector3(-11.33,0,9.8),"LoveSeat")
	for i in [-1,1]: Props.seat(gifts.H03,Vector3(0.35*i,0,0))
	M.dish(gifts.H03,Vector3(0.4,0.58,0.05),0.09,0.09,0.18,"fbeccd")
	gifts.H04 = M.root(self,BOWL,"SupplyLine")
	M.span(gifts.H04,Vector3.ZERO,Vector3(1.58,-1.21,2.8),0.051,"f4cf85")
	tray=M.dish(gifts.H04,Vector3(1.46,-1.45,2.64),0.33,0.28,0.54,"c27a35")
	gifts.H05 = M.signpost(self,Vector3(-16.66,0,11.79),"请进",1.23)
	gifts.H06 = M.root(self,TABLE+Vector3(0.98,1.55,-0.47),"Catch")
	M.hoop(gifts.H06,Vector3.ZERO,0.49,0.065,"fcedb4")
	for i in 13:
		var q := Vector3(0.45*sin(i*0.5),0,0.45*cos(i*0.5))
		M.span(gifts.H06,q,q*0.36+Vector3.DOWN*0.44,0.026,"eadabb")

func tick(home,dt: float) -> void:
	time+=dt
	var d: Dictionary = home.data
	for id in groups: groups[id].visible = d.kit==id or (d.together and id in ["box","leaf"])
	for id in gifts: gifts[id].visible = home.visit.data.keeps.has(id)
	for i in steam.size():
		var t:=fmod(time*0.74+i*0.2,1.0)
		steam[i].position=TABLE+Vector3(-0.23+0.096*t*sin(time*2.5+i),1.07+t*0.54,0.29)
		steam[i].scale=Vector3.ONE*(0.17+sin(t*PI))
	for part in ["Mat","Frame","Flap","Curtain"]: feast[part].visible = groups.box.visible
	if groups.box.visible:
		feast.Curtain.rotation.x = move_toward(feast.Curtain.rotation.x,0.98 if d.warm else -0.16,dt*4)
		feast.Flap.rotation.x = move_toward(feast.Flap.rotation.x,1.61 if d.gap else 0.0,dt*6)
		sundot.position.z = move_toward(sundot.position.z,HEAT.z if d.warm else HEAT.z+0.72,dt*2)
		light.position = sundot.position+Vector3.UP*0.59
	if groups.potato.visible:
		basin.position.x = move_toward(basin.position.x,HEAT.x-1.51 if d.bath else HEAT.x+1.73,dt*4.12)
		for i in 3:
			potato[i].rotation.z = move_toward(potato[i].rotation.z,PI if d.turned[i] else 0.0,dt*7)
			rind[i].visible=d.burnt and not d.turned[i]
	if groups.cloth.visible:
		shadow.position.x = move_toward(shadow.position.x,-11.14 if d.covered else -9.44,dt*4.2)
		projector.rotation.y = lerp_angle(projector.rotation.y,(d.sieve-1)*0.8,dt*6)
		poster.visible=d.sieve==1
		ball.position=Vector3(0.93*sin(time*2.5),0.43*cos(time*4.7),0.16)
	if groups.leaf.visible: leaf.position.z=move_toward(leaf.position.z,LEAF.z if d.raised else LEAF.z-1.77,dt*4)
	if groups.door.visible:
		rail.position=DOORS[1]+Vector3(0,1.66,-0.3) if d.high else DOORS[1]+Vector3(0,0.06,-0.81)
		rail.rotation.x = PI/2 if d.high else 0.0
	if groups.bell.visible:
		board.rotation.z = move_toward(board.rotation.z,-0.25 if d.shade else 0.32,dt*1.42)
		edge.position.x = move_toward(edge.position.x,-15.43 if d.path else -16.52,dt*3.0)
		var end := TABLE+Vector3(-0.8,0.04,0.92)
		luggage.position = LIP+Vector3(-1.23,0.44,0) if not d.bell else luggage.position.move_toward(end,dt*3.5)
