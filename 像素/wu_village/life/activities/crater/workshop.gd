extends Node3D
## 可编辑 GLB 的局部轴独立于规则。飞行物和手上的原件共用同一个网格实例。
const Model = preload("../../scenery/shapes.gd")
const Relay = preload("relay.gd")
const Place = preload("stations.gd")
const Tools = preload("crater_tools.glb")
var meshes := {}
var inside: Node3D
var field: Node3D
var beach: Node3D
var relic: Node3D
var cool: Node3D
var hot: Node3D
var mark: Node3D
var spade: Node3D
var snack: Node3D
var rim_circle: Node3D
var swing: Node3D
var cage: Node3D
var rope: MeshInstance3D
var worm: Node3D
var crumbs: Array[Node3D]=[]
var steam: Array[Node3D]=[]
var ramps: Array[Node3D]=[]
var hubs: Array[Node3D]=[]
var leaves: Array[Node3D]=[]
var trays: Array[Node3D]=[]
var crops: Array[Node3D]=[]
var channels: Array[Node3D]=[]
var strips: Array[Node3D]=[]
var scoops: Array[Node3D]=[]
var bubbles: Array[Node3D]=[]
var labels: Array[Label3D]=[]
var jars: Array[Node3D]=[]
var lamp: OmniLight3D
var dust: Node3D
var draft: Node3D
var shortcut: Node3D
var shrine: Node3D
var pump: Node3D
var garden_tool: Node3D
var bearing: Node3D
var redirect: Node3D
var arm: Node3D
var radio: Node3D
var _frog: Node3D
var _frog_home: Transform3D
var _borrowing := false
var _claw: Node3D

func prop(parent: Node3D,id: String,p: Vector3,scale_factor:=1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name=id
	n.mesh=meshes[id]
	parent.add_child(n)
	n.position=p
	n.scale=Vector3.ONE*scale_factor
	n.visibility_range_end=43
	return n

func setup(game) -> void:
	var set := Tools.instantiate()
	for part: MeshInstance3D in set.find_children("*","MeshInstance3D",true,false):
		meshes[part.name]=part.mesh
	set.free()
	_frog=game.sites.delivery.view.leaf.frog
	_claw=game.sites.square.cat.get_node("Claw")
	inside=Model.root(self,Vector3.ZERO,"B052")
	_props()
	_yard()
	_landscape()
	_mole()

func _lamp(at: Vector3,colour: String,distance: float,energy: float) -> OmniLight3D:
	var bulb := OmniLight3D.new()
	bulb.omni_range=distance
	bulb.light_color=Color(colour)
	bulb.omni_attenuation=1.35
	bulb.light_energy=energy
	inside.add_child(bulb)
	bulb.position=at
	return bulb

func _tag(p: Vector3,copy: String,width: float) -> Label3D:
	var t := Model.label(inside,p,copy,"ffecb7",width)
	t.visibility_range_end=7.8
	t.font_size=50
	t.outline_size=11
	t.pixel_size=0.0030
	labels.append(t)
	return t

func _banner(parent: Node3D,p: Vector3,yaw: float,copy: String) -> Node3D:
	var n := prop(parent,"Banner",p)
	n.rotation.y=yaw
	var board := Model.label(n,Vector3(0,1.68,0.101),copy,"682f22",1.55)
	board.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	board.outline_size=0
	board.visibility_range_begin=0
	return n

func _props() -> void:
	rim_circle=Model.hoop(inside,Vector3.ZERO,1.19,0.069,"ecb043",0.23)
	for i in 4:
		var p := Relay.mouth(i)
		var net := prop(inside,"BambooNet",p)
		trays.append(net)
		if i>0:
			Model.blocks(net,Vector3.ZERO,"Brace",[
				[-45,-71,62,7,53,9,"785133"],[45,-71,62,7,53,9,"785133"],
				[0,-56,65,98,7,9,"aa7142"],[0,-32,85,37,32,6,"c0452b"]])
			var tag := Model.label(net,Vector3(0,-0.31,0.89),["","壹","贰","检"][i],"ffefbd",0.21)
			tag.outline_size=0
			tag.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		if i==3: break
		var side := Place.wheel(i)
		var winch := Model.blocks(inside,side,"Winch",[
			[0,-42,-12,15,115,17,"783e28"],[0,-10,-12,28,52,23,"99623a"],
			[0,-83,0,54,34,54,"a96838"],[0,-96,0,72,14,66,"724029"],
			[0,6,-14,29,40,20,"58352a"],[0,0,2,11,11,24,"693f2a"]])
		hubs.append(prop(winch,"Wheel",Vector3(0,0,0.1)))
		var board := Model.blocks(inside,Place.board(i),"PressBoard",[
			[0,0,-8,53,9,83,"b48045"],[0,6,11,55,5,33,"af3d29"],
			[-15,8,11,4,3,32,"f8ba4d"],[15,8,11,4,3,32,"f8ba4d"],[0,8,10,9,3,14,"ffd05a"]])
		ramps.append(board)
		Model.blocks(inside,Place.board(i),"Bearing",[[0,-30,0,28,58,28,"784526"],[0,-4,0,59,9,10,"795132"]])
		leaves.append(prop(inside,"Lotus",p-Vector3.UP*0.08))
		_bed(i)
		if i<=1:
			var bulb := side+Vector3(0,2.13,0.21)
			Model.cube(inside,bulb+Vector3.UP*0.76,Vector3(0.03,1.59,0.03),"47312b")
			Model.dish(inside,bulb,0.17,0.29,0.17,"577b7f")
			Model.dish(inside,bulb-Vector3.UP*0.16,0.11,0.1,0.19,"ffe1a0",1.7)
			_lamp(bulb-Vector3.UP*0.39,"ffc57b",7.3,1.26)
		_tag(side+Vector3.UP*0.61,"摇柄",0.54)
		_tag(Place.bed(i)+Vector3.UP*1.3,"藤床",0.54)
	_tag(Vector3(58.24,1.73,57.48),"B052  检修筐",1.6)
	_tag(Vector3(52.56,-13.54,58.2),"湿巾",0.62)
	_tag(Vector3(56.7,1.49,58.2),"湿巾",0.62)
	prop(inside,"ReedShelf",Place.RACK-Vector3.UP*0.99)
	for pos: Vector3 in Place.CLOTH:
		prop(inside,"ReedShelf",pos)
		prop(inside,"CoolBasin",pos+Vector3.UP*0.75,0.79)
	_lamp(Vector3(55,-11.8,59.6),"ffe3af",8.0,1.45)
	_lamp(Vector3(57.1,-6.8,58.7),"fceabc",7.0,1.1)
	prop(inside,"ReedShelf",Vector3(51.33,-15,56.73))
	radio=prop(inside,"HotRadio",Vector3(51.33,-14.25,56.73))
	relic=prop(self,"FlyCell",Relay.mouth(0))
	cool=prop(relic,"Towel",Vector3.ZERO)
	mark=Model.blocks(cool,Vector3.ZERO,"GreenLeaf",[
		[0,2,18.7,6,8,1.2,"76e253"],[3,5,19,5,5,1.2,"c8ff70"],[-4,-1,19,3,4,1.2,"8cea4e"]])
	Model.cube(cool,Vector3(0,0.018,0.18),Vector3(0.11,0.11,0.008),"32b727",0.77)
	hot=Model.root(relic,Vector3.ZERO,"Heat")
	for i in 3:
		var line := Model.cube(hot,Vector3((i-1)*0.042,0.02,0.19),Vector3(0.024,0.092,0.017),"ff6a27",1.1)
		line.rotation.z=-0.21
		steam.append(Model.cube(hot,Vector3.ZERO,Vector3(0.048,0.13,0.052),"fff4d7",0.12,0.49))
	lamp=OmniLight3D.new()
	relic.add_child(lamp)
	lamp.position=Vector3(0,0.13,0.26)
	lamp.omni_range=1.45
	lamp.light_energy=1.1
	for i in 6:
		var stem := prop(inside,"ReedEdge",Vector3(50.5+i*1.55,-14.95,56.09))
		stem.rotation.y=sin(i*8.5)*0.18
	for i in 5:
		var shelf := Vector3(50.16,-14+i*2.4,56.7)
		prop(inside,"ReedEdge",shelf).rotation.y=PI/2
		prop(inside,"ReedEdge",Vector3(59.87,shelf.y+0.78,57.1)).rotation.y=-PI/2
	cage=prop(inside,"Wicker",Place.TROLLEY-Vector3.UP*0.6,1.5)
	rope=Model.span(inside,Place.TROLLEY,Place.TROLLEY+Vector3.UP*15.4,0.04,"d0a35b")
	_tag(Place.TROLLEY+Vector3.UP*1.21,"顺风篮",0.75)
	swing=prop(inside,"Wicker",Vector3.ZERO)
	arm=Model.blocks(inside,Vector3.ZERO,"Beam",[[-61,0,-11,61,16,38,"885237"],[61,0,-11,61,16,38,"885237"],
		[-35,0,5,13,18,11,"bd3e25"],[35,0,5,13,18,11,"bd3e25"]])
	bearing=Model.span(inside,Vector3.ZERO,Vector3.UP,0.035,"d6ad6c")

func _bed(i: int) -> void:
	var start := Place.bed(i)
	var water := Place.bucket(i)
	var strip := Model.blocks(inside,start+Vector3(0,0.37,0.66),"FlowSwitch",[
		[0,0,0,12,9,67,"f0b558"],[0,0,29,33,9,9,"9e5732"],[0,0,-29,33,9,9,"9e5732"],
		[0,5,0,8,4,8,"5b4940"]])
	strips.append(strip)
	var vine := Model.root(inside,start,"Vine")
	for j in 5:
		prop(vine,"VineSection",Vector3(0,j,0))
	crops.append(vine)
	Model.blocks(inside,start,"VineBox",[
		[0,12,0,93,31,77,"8a4729"],[0,29,0,94,5,79,"ae6534"],
		[0,33,0,88,3,71,"7f3d28"],[-17,20,62,11,17,92,"744628"],[17,20,62,11,17,92,"744628"]])
	channels.append(Model.cube(inside,start+Vector3(0,0.298,0.62),Vector3(0.28,0.056,0.86),"59ced5",0.24))
	scoops.append(prop(inside,"WaterBox",water))
	var jar := Model.cube(inside,water+Vector3.UP*0.46,Vector3(0.31,0.045,0.31),"96fdf4",0.4)
	jars.append(jar)

func _yard() -> void:
	garden_tool=Model.root(self,Vector3.ZERO,"ToolInHand")
	spade=prop(garden_tool,"Spade",Vector3.ZERO,0.88)
	snack=prop(self,"Yam",Vector3.ZERO,0.87)
	field=Model.root(self,Vector3.ZERO,"Slope")
	beach=Model.root(self,Vector3.ZERO,"Shore")
	_banner(field,Vector3(34.86,0,30.4),-1.03,"红薯坡")
	_banner(beach,Vector3(-44.45,0,48.86),PI,"浅滩")
	for pair in [[field,Place.STAND],[beach,Place.BANK],[inside,Place.PIT_SPADE]]:
		var tool := prop(pair[0],"Spade",pair[1]+Vector3.UP*0.59)
		tool.rotation.z=-0.24
		Model.hoop(pair[0],pair[1]+Vector3.UP*0.05,0.37,0.034,"fdd26b",0.33)
	for i in 8:
		bubbles.append(Model.cube(beach,Vector3.ZERO,Vector3.ONE*0.088,"bcf9ff",0.23,0.6))
	var splash := Model.root(self,Vector3.ZERO,"DigReaction")
	for i in 9:
		Model.cube(splash,Vector3.ZERO,Vector3.ONE*(0.046+0.017*(i%3)),"cb784c")
	dust=splash
	dust.hide()

func _arrow(p: Vector3,yaw: float) -> void:
	var arrow := Model.blocks(inside,p,"FootPath",[
		[0,0,0,58,2,13,"ffeca8"],[-19,0,0,11,2,47,"ffdd63"],[-31,0,0,13,2,31,"ffde5b"],[-42,0,0,12,2,15,"ffe79b"]])
	arrow.rotation.y=yaw

func _landscape() -> void:
	var rim := _banner(inside,Vector3(60.47,0,54.8),PI/2,"检修栈道")
	prop(rim,"HotRadio",Vector3(-0.11,0,0.42),0.83)
	_banner(inside,Vector3(58.86,0,62.63),2.22,"下坑　向西").scale=Vector3.ONE*0.89
	Model.hoop(inside,Place.RING+Vector3.UP*0.035,3,0.084,"ffce3d",0.46)
	for n in 3:
		var y: float=-n*5+0.025
		_arrow(Vector3(58.94,y,61.42),0)
		if n==0: continue
		_arrow(Vector3(50.76,y,60.65),-PI/2)
		for x in [51.02,53.40,56.18,58.19]: _arrow(Vector3(x,y,59.47),PI)
		_arrow(Vector3(59.31,y,60.06),PI/2)
	_tag(Place.RACK+Vector3.UP*0.6,"散热架",0.63)
	draft=Model.root(inside,Place.FLUE,"Vent")
	Model.dish(draft,Vector3.UP*0.35,0.51,0.38,0.7,"50726e")
	for j in 6: Model.cube(draft,Vector3(0,0.72,(j-2.5)*0.14),Vector3(0.9,0.057,0.07),"c6ae7e")
	redirect=Model.root(draft,Vector3.UP*0.77,"WarmAir")
	for i in 5:
		Model.hoop(redirect,Vector3.UP*i*0.28,0.39-i*0.034,0.015,"ffedab",0.3)
	shortcut=_banner(inside,Vector3(51.07,0,58.06),0,"宗祠近道")
	shrine=_banner(self,Place.REAR,0,"红薯坡近道")

func _mole() -> void:
	var mound := Model.blocks(inside,Vector3(53,-10,56.5),"EighthLayer",[
		[0,-30,-21,124,28,56,"763a26"],[0,-6,-12,148,27,78,"824329"],
		[0,13,-3,178,18,96,"a85a35"],[0,33,-4,154,24,88,"bb7143"]])
	# 最南端 z=56.98，和藤梯 z=57.45 之间留出胶囊半径及余隙。
	Model.body(mound,Vector3(0,0,0),Vector3(1.78,0.9,0.96))
	worm=prop(inside,"Worm",Place.FORK)
	for i in 5:
		crumbs.append(Model.cube(inside,Place.FORK,Vector3(0.29,0.21,0.3),"cc7547"))
	for i in [-1,1]:
		Model.blocks(inside,Place.groove(i),"Scent",[
			[0,0,0,54,6,45,"a96d3a"],[-23,8,0,8,16,46,"c88b46"],[23,8,0,8,16,46,"cb9646"],
			[0,-34,0,11,68,13,"81512e"],[0,6,0,25,2,28,"efb34d"]])
	prop(inside,"Wicker",Place.PRACTICE+Vector3.UP*0.63)
	prop(inside,"Yam",Place.PRACTICE+Vector3.UP*0.72,0.84)
	_tag(Place.FORK+Vector3.UP*1.38,"松土球",0.67)
	pump=Model.blocks(inside,Vector3(53.0,-9.93,56.2),"Hatch",[
		[-77,79,0,17,158,26,"75402a"],[77,79,0,17,158,26,"75402a"],[0,154,0,168,21,28,"713a24"],
		[0,67,-6,140,137,18,"482720"],[0,16,0,132,25,17,"8e5631"],[0,83,0,63,46,11,"a06538"]])
func _laugh(game,vis: bool,stage: int,t: float) -> void:
	if not vis:
		if _borrowing:
			_frog.transform=_frog_home
			_borrowing=false
		return
	if not _borrowing:
		_frog_home=_frog.transform
		_borrowing=true
	_frog.global_position=Relay.mouth(stage)+Vector3(-0.53,0.17+0.05*sin(4*t),-0.22)
	_frog.rotation.y=PI if game.locked=="crater" else 0.0
	_frog.scale=Vector3.ONE*(0.57+0.013*sin(t*6.7))

func _exit_tree() -> void:
	if _borrowing and is_instance_valid(_frog): _frog.transform=_frog_home

func _show_item(site,t: float) -> void:
	var game=site.host
	var d: Dictionary=site.data
	var item: Dictionary=game.item()
	var visitor: Node3D=game.sites.people.visitor
	var socket: Vector3 = visitor.socket("hand_r").global_position
	var grip: Vector3 = socket.lerp(visitor.socket("hand_l").global_position,0.5)
	var held: bool = site.holds("E15") and site.relay.original(d,item)
	var first: bool=game.eye.mode=="first" or game.eye.in_wall
	if first:
		grip=game.eye.global_transform*Vector3(0.31,-0.27,-0.96)
		socket=grip
	spade.visible=site.holds("spade")
	if spade.visible:
		garden_tool.position=socket
		garden_tool.rotation.y=game.eye.yaw
		spade.rotation.z=-0.35
		spade.rotation.x=0.28+0.82*sin(PI*site.digger.stroke())
	snack.visible=site.holds("yam") or not site.scent.is_empty()
	if snack.visible: snack.position=grip if site.scent.is_empty() else site.scent.at
	relic.rotation.y=visitor.rotation.y+PI if held and site.rig.mode=="" else 0.0
	relic.rotation.z=0.0
	if site.rig.mode in ["aim","roll","air","cat","lift","pass"]:
		relic.position=site.rig.cargo
		relic.rotation.y=PI
		if site.rig.mode in ["air","roll"]: relic.rotation.z=site.rig.timer*6.0
	elif held:
		relic.position=grip+Vector3.UP*0.05
		if first: relic.rotation.y=game.eye.yaw
	elif d.done:
		relic.position=Relay.mouth(3,t)-Vector3.UP*0.05
	elif d.at=="rack":
		relic.position=Place.shelf(d.safe)
	else:
		relic.position=Relay.mouth(d.safe)+Vector3.UP*0.07
	hot.visible=not d.cool
	cool.visible=d.cool
	lamp.visible=inside.visible or held
	lamp.light_color=Color("8ae878" if d.cool else "ff8730")
	if hot.visible and lamp.visible:
		for j in 3:
			var h := fmod(t*1.27+j/3.0,1.0)
			steam[j].position=Vector3(-0.11+0.11*j+0.023*sin(t*8+j),0.27+h*0.41,0.05)
			steam[j].scale=Vector3.ONE*(1.18-h)
	if game.sites.square.data.cat_home=="crater":
		_claw.visible=not d.cool and held
		_claw.position.z=0.44+sin(t*5)*0.08

func sync(site) -> void:
	var game=site.host
	var d: Dictionary=site.data
	var t: float=site.elapsed
	var p: Vector3=game.feet
	inside.visible=p.distance_squared_to(Place.RING)<1296
	field.visible=p.distance_squared_to(Place.STAND)<1600
	beach.visible=p.distance_squared_to(Place.BANK)<1600
	shrine.visible=d.tunnel and p.distance_squared_to(Place.REAR)<900
	_show_item(site,t)
	_laugh(game,inside.visible and site.active_here(),mini(2,d.safe),t)
	if beach.visible:
		for i in 8:
			var h := fmod(t*0.86+float(i)/8.0,1.0)
			bubbles[i].position=Vector3(-44.6+fmod(1.15*i,3.2),h*0.41,50.1+0.31*i)
			bubbles[i].scale=Vector3.ONE*(1-h)
	if not inside.visible:
		site.ground.cutaway.hide()
		return
	draft.visible=d.vent
	shortcut.visible=d.tunnel
	redirect.position.y=0.88+sin(t*3.0)*0.14
	rim_circle.visible=d.wide>0
	if rim_circle.visible: rim_circle.position=Relay.mouth(d.wide,t)
	trays[3].position=Relay.mouth(3,t)
	trays[3].scale=Vector3.ONE*(1.09 if d.safe==3 and not d.cool else 1.0)
	var floaty: bool=site.rig.mode=="rescue"
	cage.position=game.feet-Vector3.UP*0.02 if floaty else Place.TROLLEY-Vector3.UP*(0.61+0.07*sin(2*t))
	Model.beam(rope,cage.position+Vector3.UP*1.0,Vector3(Place.TROLLEY.x,1.7,Place.TROLLEY.z))
	var framed: bool=site.rig.mode in ["aim","roll","air","cat","lift"]
	site.ground.cutaway.visible=framed
	rope.visible=not framed
	cage.visible=not framed
	radio.visible=not framed
	for label in labels: label.visible=not framed
	var moving: bool=site.rig.mode=="lift"
	swing.visible=moving
	arm.visible=moving
	bearing.visible=moving
	if moving:
		swing.position=site.rig.cargo-Vector3.UP*0.04
		var far_end: Vector3=Relay.mouth(site.rig.stage+1,t)
		arm.position=Relay.mouth(site.rig.stage).lerp(far_end,0.5)
		var anchor: Vector3=far_end+Vector3.UP*0.86
		Model.beam(bearing,swing.position+Vector3.UP*0.72,anchor)
	for i in 3:
		var launching: bool=i==site.rig.stage and site.rig.mode in ["aim","roll","air","cat"]
		leaves[i].visible=(i==0 or launching)
		trays[i].visible=i!=0 and not launching
		ramps[i].rotation.x=0.16 if not launching else -0.19
		leaves[i].rotation.z=0.026*sin(3*t)+(-0.12 if launching else 0.0)
		hubs[i].rotation.z=site.rig.hoist*3 if moving and i==site.rig.stage else 0.0
		channels[i].visible=d.wet[i]
		strips[i].rotation.y=0.0 if d.open[i] else PI/2.0
		jars[i].visible=d.water[i]
		for j in 5: crops[i].get_child(j).visible=j<d.vines[i]
	worm.position=site.mole_pos+Vector3(0,0.46+sin(4*t)*0.032,-0.42)
	pump.visible=not d.tunnel
	for i in crumbs.size():
		var c: Node3D=crumbs[i]
		c.position=worm.position+Vector3(0.32*sin(i*9+t),-0.12+0.09*cos(t*6+i),-i*0.11)
