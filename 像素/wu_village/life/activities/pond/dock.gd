extends Node3D
const Model = preload("../../scenery/shapes.gd")
const Fishing = preload("fishing.gd")
const Dog = preload("dog.gd")
const Flight = preload("../delivery/flight.gd")
const VALVE := Vector3(-28.7,1.03,46.91)
const TOP := Vector3(-28.6,3.92,48)
const CUP := Vector3(-31.12,0.89,47.66)
const ROD := Vector3(-31.14,1.05,44.95)
const BAMBOO := Vector3(-29,0.78,46.09)
var animal: Node3D
var wet_fish: Node3D
var droplets: Array=[]
var dust: Array=[]
var head: Node3D
var cane: Node3D
var cup: Node3D
var wire: MeshInstance3D
var neck: MeshInstance3D
var swivel: Node3D
var flow: MeshInstance3D
var bobber: Node3D
var holder: Node3D
var arm: Node3D
var sprout: Node3D
var cucumber: Node3D
var cloth: Node3D
var scent: Node3D
var tip: Node3D
var ripples := []
var shadows := []
var shimmer := []
var clocks := []
var tube_tip := Vector3.ZERO
var trophy: Node3D
var bucket: Node3D
var marker: Node3D
var spray := []
var _time := 0.0
var _water_mark := Vector3.ZERO
var _prints := []
var _footpt := Vector3.INF
var _foot := 0

func _ready() -> void:
	_dog()
	wet_fish=Model.blocks(head,Vector3(0,0.377,-0.125),"BalancedFish",[
		[0,0,0,36,17,15,"ef7819"],[17,-1,0,13,10,11,"ed6020"],[-9,5,-8,5,5,4,"402d26"],
		[-9,5,8,5,5,4,"402d26"],[22,2,0,9,16,8,"ffc348"],[0,10,0,14,6,5,"ffb83b"]])
	for i in 12:
		droplets.append(Model.cube(self,Vector3.ZERO,Vector3(0.055,0.11,0.058),"c9fbfa",0.55,0.8))
		dust.append(Model.cube(self,Vector3.ZERO,Vector3(0.16,0.11,0.12),"f8d48e",0.13,0.41))
	_pool()
	_pipe()
	_reed()
	for piece in [wire,bobber,neck,flow,marker,trophy,cup]+spray+shimmer+clocks: piece.hide()

func _dog() -> void:
	animal = preload("../../companions/dog.gd").new()
	add_child(animal)
	animal.name="DaHuang"
	animal.position=Dog.START
	Model.shadow(animal,0.37,0.6)
	head=animal.head
	cane = Model.root(self,Vector3.ZERO,"Cane")
	for i in 6:
		Model.cube(cane,Vector3((i-2.5)*0.29,0,0),Vector3(0.285,0.096,0.105),"b5b949" if i%2 else "90ae39")
		Model.cube(cane,Vector3((i-2.92)*0.29,0,0),Vector3(0.046,0.123,0.13),"617e27")
	Model.cube(cane,Vector3(1.02,0.067,0),Vector3(0.45,0.05,0.12),"6aa037").rotation.z = 0.39
	var tray:=Model.blocks(self,Dog.GRASS+Vector3(0.1,0,0.21),"SweetRest",[
		[0,16,0,19,32,16,"73502c"],[0,2,0,33,5,28,"a67747"],[0,35,0,49,8,32,"b08044"],
		[0,40,0,42,5,28,"387660"],[-21,49,6,5,19,6,"467532"],[-14,58,6,13,5,6,"a8c541"]])
	tip=Model.blocks(tray,Vector3.UP*0.44,"CaneTip",[[0,5,0,36,8,9,"a8cd40"],[10,5,0,4,10,11,"fff3a4"],[17,8,4,14,7,9,"76952e"]])
	scent = Model.blocks(self,Vector3.ZERO,"SweetTip",[[0,7,0,44,12,14,"92b343"],[15,12,0,16,8,10,"f3d84f"]])
	for i in 24:
		var foot := Model.blocks(self,Vector3.ZERO,"Footprint",[
			[0,0,1,10,1,8,"976844"],[-4,0,-6,4,1,5,"b78b53"],[4,0,-6,4,1,5,"b78b53"]])
		foot.hide()
		_prints.append(foot)

func _pool() -> void:
	for i in 4:
		var p: Vector2 = Fishing.PLACES[i]
		var center := Model.root(self,Vector3(p.x,0.05,p.y),"Shadow")
		var fish := Model.blocks(center,Vector3.ZERO,"Fish",[
			[0,1,0,58,4,98,"236d65"],[0,1,-47,36,4,26,"326d60"],[0,1,57,79,5,18,"305d57"],
			[-22,4,-33,8,6,8,"ffd458"],[22,4,-33,8,6,8,"ffd458"]])
		if i==3: fish.scale = Vector3(1.95,1,1.58)
		shadows.append(fish)
		ripples.append(Model.hoop(center,Vector3.UP*0.04,0.85,0.065,"f4df8c" if i<3 else "8fefef",0.32))
		clocks.append(Model.label(center,Vector3(0,0.62,0),"","fff0c4",1.65))
	for i in 2:
		shimmer.append(Model.hoop(self,Vector3.ZERO,0.6,0.05,"ffdd54",0.69))
	sprout = Model.blocks(self,Vector3(-25,0,41),"CucumberRack",[
		[0,90,-15,11,180,11,"905d39"],[0,90,133,11,180,11,"905d39"],[0,167,60,12,11,193,"784523"],
		[0,112,38,23,35,33,"4a9a42"],[0,148,65,32,26,54,"789b32"],[0,128,88,24,57,35,"609238"]])
	cucumber = Model.blocks(self,Vector3(-25.2,2.45,41.72),"Cucumber",[[0,0,0,17,54,17,"3a903e"],[0,25,0,23,9,23,"8ac351"],[-3,-27,1,10,9,11,"ffdc64"]])
	cloth=Model.blocks(self,CUP+Vector3.UP*0.34,"Cloth",[[0,0,0,37,8,29,"77c6be"],[0,7,0,33,6,24,"e0f5df"]])
	cucumber.hide()
	cloth.hide()
	trophy = Model.blocks(self,Vector3(-31.42,0.45,42.94),"Prize",[
		[0,0,0,35,31,59,"ed832f"],[0,2,38,64,18,15,"ffba36"],[-16,8,-21,7,7,9,"342417"],
		[16,8,-21,7,7,9,"342417"],[0,18,0,11,14,26,"fcaa42"]])
	for i in 22:
		spray.append(Model.cube(self,Vector3.ZERO,Vector3(0.035,0.27,0.035),"a9e4ec",0.37))

func _pipe() -> void:
	bucket = Model.root(self,VALVE-Vector3.UP*0.5,"SweetWater")
	Model.dish(bucket,Vector3.ZERO,0.51,0.4,0.94,"9a633e")
	Model.dish(bucket,Vector3.UP*0.47,0.485,0.485,0.025,"81d1c7",0.19)
	Model.hoop(bucket,Vector3.UP*0.43,0.51,0.071,"efc175")
	Model.hoop(bucket,Vector3.DOWN*0.31,0.44,0.061,"4d4536")
	swivel = Model.blocks(bucket,Vector3(0,0.71,-0.12),"Valve",[
		[0,0,0,35,8,9,"c92e19"],[0,-11,0,9,22,8,"957849"]])
	neck = Model.span(self,VALVE,TOP,0.097,"a9b342")
	flow = Model.span(self,VALVE,TOP,0.055,"68cfed")
	arm = Model.blocks(self,BAMBOO,"CatchPipe",[
		[0,-39,0,19,76,19,"88613b"],[0,0,-10,19,13,86,"c9c151"],[0,1,25,22,16,7,"738537"]])
	marker = Model.hoop(self,TOP,0.49,0.066,"71faf2",0.59)
	Model.signpost(self,Vector3(-31.46,0,48.45),"舀水",1.03,1.2)
	Model.signpost(self,Vector3(-28.36,0,44.77),"钓台",1.12,PI)
	cup = Model.blocks(self,CUP,"Cup",[
		[0,0,0,43,42,40,"f2eccf"],[0,21,0,45,5,42,"2b7791"],
		[0,24,0,37,2,36,"75d9eb"],[0,4,21,10,12,3,"c64626"],[25,0,0,16,24,9,"e6e3c9"]])
	Model.cube(self,Vector3(CUP.x,0.34,CUP.z),Vector3(0.57,0.68,0.6),"8b4f24")

func _reed() -> void:
	holder = Model.root(self,ROD-Vector3.UP*0.74,"Rod")
	Model.span(holder,Vector3.ZERO,Vector3(-0.46,1.9,0.42),0.063,"ad6729")
	Model.span(holder,Vector3(-0.46,1.9,0.42),Vector3(-0.94,2.95,1),0.041,"eac575")
	Model.dish(self,ROD-Vector3.UP*0.63,0.115,0.115,0.67,"978f38")
	wire = Model.span(self,ROD,ROD+Vector3.UP,0.022,"ebe6bb")
	bobber = Model.blocks(self,Vector3.ZERO,"Float",[
		[0,0,0,11,27,11,"fff1db"],[0,18,0,8,17,8,"d83412"],[0,-8,0,12,7,12,"f04e19"]])

func animate(s,dt: float) -> void:
	_time += dt
	var dog: Dictionary = s.dog.data
	animal.visible = dog.at.distance_to(s.host.feet)<80
	animal.position = dog.at
	var direction: Vector3 = dog.dir
	animal.rotation.y = lerp_angle(animal.rotation.y,atan2(-direction.x,-direction.z),minf(1,dt*16))
	var turn:=0.0
	if dog.node+2<dog.path.size():
		var forward: Vector3 = dog.path[dog.node+2]-dog.at
		turn=direction.cross(forward.normalized()).y
	if dog.ears>0 and dog.nose!="":
		var to:Vector3=dog.at.direction_to(dog[dog.nose])
		turn=signf(direction.cross(to).y)
	animal.move(_time,dog.speed,turn,dog.wait>0 or dog.look>0 or dog.ears>0)
	tip.visible=dog.side_scent.is_finite()
	wet_fish.visible=dog.fish>0
	if wet_fish.visible: wet_fish.rotation.z=sin(_time*12.0)*0.19
	for i in 12:
		var t:=fmod(i*0.081+_time*1.67,1.0)
		droplets[i].visible=dog.at.y<0.1 and (dog.dive in ["out","return"] or dog.fish>7.0)
		if droplets[i].visible:
			droplets[i].position=dog.at+Vector3((0.28+t)*cos(4.39*i),0.21+0.83*sin(t*PI),(0.28+t)*sin(4.39*i))
		dust[i].visible=dog.speed>3.9 and animal.visible
		if dust[i].visible:
			dust[i].position=dog.at+Vector3(0.26*sin(i*1.9),0.06+t*0.28,0.36+t*1.72).rotated(Vector3.UP,animal.rotation.y)
			dust[i].scale=Vector3.ONE*(1.0-t)
	if dog.speed>1 and _footpt.distance_to(dog.at)>0.6:
		_footpt = dog.at
		_foot = (_foot+1)%24
		_prints[_foot].show()
		_prints[_foot].position = dog.at+Vector3.UP*0.025+Vector3.RIGHT*(0.13 if _foot%2 else -0.13)
		_prints[_foot].rotation.y = animal.rotation.y
	cane.visible = dog.owner in ["dog","dock","hand"]
	cane.position = animal.mouth.global_position if dog.owner=="dog" else Vector3(-30.2,0.19,43.35)
	cane.rotation = Vector3(0,animal.rotation.y if dog.owner=="dog" else 0,0.3 if dog.owner=="dog" else 0)
	if dog.owner=="hand": cane.position = s.host.sites.people.visitor.socket("serve").global_position
	if s.host.sites.has("market"):
		cane.position=s.host.sites.market.wake.sample("cane",cane.position,dt,dog.owner=="dock")
	scent.visible = dog.scent.is_finite()
	if scent.visible: scent.position = dog.scent
	if not s.close(Dog.PIER,40) and not s.holds("water"):
		for piece in spray: piece.hide()
		return
	for i in 4:
		shadows[i].rotation.y = sin(_time*1.25+i)+i*0.72
		ripples[i].scale = Vector3.ONE*(1+0.15*sin(_time*3.2+i))
		clocks[i].visible = s.state in ["cast","pull"]
		if clocks[i].visible:
			clocks[i].text = "云影 · 请鲸" if i==3 else Fishing.CLUES[s.line.data.shadows[i]]
	for i in 2:
		shimmer[i].visible = s.kitchen.data.sweet
		shimmer[i].position = Vector3(-26,0.13,48)
		shimmer[i].scale = Vector3.ONE*(0.4+fmod(_time*1.6+i,2))
	var p: Dictionary = s.data
	var actor = s.host.sites.people.visitor
	trophy.visible = not s.line.data.kept.is_empty()
	sprout.scale.y = 1.5 if p.grown else 1.0
	cucumber.visible = p.grown and p.get("picked",0)!=s.diary.state.day
	cloth.visible=p.cool_cup
	marker.visible = s.kitchen.data.pond
	neck.visible = p.tube
	arm.visible = not p.tube
	tube_tip = TOP+Vector3.LEFT*p.leak
	Model.beam(neck,VALVE,tube_tip)
	neck.visible = p.tube
	swivel.rotation.y = PI*0.5 if p.open else 0
	if p.open and p.tube:
		Model.beam(flow,tube_tip,tube_tip+Vector3.DOWN*(2.65 if p.leak>0.3 else 0.10))
	else: flow.hide()
	cup.show()
	cup.position = CUP
	if s.holds("water"): cup.position = s.ball if s.state in ["pour","pass"] else actor.socket("serve").global_position+Vector3.UP*0.26
	holder.visible = s.state not in ["cast","pull","caught"]
	wire.visible = s.state in ["cast","pull"]
	bobber.visible = wire.visible
	if wire.visible:
		bobber.position = s.float_at+Vector3.UP*(0.16+sin(_time*9)*0.08)
		var rod = actor.socket("rod_tip")
		if rod: Model.beam(wire,rod.global_position,bobber.position)
	for i in spray.size():
		spray[i].visible = p.rain>0
		if p.rain>0: spray[i].position = p.rain_at+Vector3(sin(i*44)*1.64,4.0-fmod(i*0.77+_time*6.5,4.0),cos(i*18)*1.51)
