extends Node3D
## B008 摆件与鱼篓。菜盘对应八个方向，外区的大席角色轮换不用这张小桌模拟。
const M = preload("../../scenery/shapes.gd")
const Props = preload("../stories/story_props.gd")
const Catalog = preload("../../domain/catalog.gd")
const SPOTS := {
	"D01":Vector3(-16.24,0,5.82),"D02":Vector3(-10.1,0,11.88),"D03":Vector3(-17.12,0,7.07),
	"D04":Vector3(-10.62,0,6.62),"D05":Vector3(-17.3,0,9.42),"D06":Vector3(-17.58,0,8.6),
	"D07":Vector3(-12.86,0,14.82),"D08":Vector3(-16.49,0,14.75)}
const USES := ["翻转竹帘","并坐看台","换一壶茶","旋转水月","移另一端筐网","掀开风帘","转回一天","转过一席"]
const FISH_AT := Vector3(-10.69,0,4.94)
var site
var host
var nodes := {}
var data: Dictionary
var netshade: Node3D
var basin: Node3D
var cover: Node3D
var warm: OmniLight3D
var wheel: Node3D
var cup: Node3D
var sign: Label3D
var cross: Node3D
var cloth: Node3D
var drops := []
var steam := []
var stars := []
var extra: Node3D
var cast := {}
var time := 0.0
var mirror:=preload("../porch/reflection.gd").new()
var projection:Node3D
var sample:Node3D
var _blush:StandardMaterial3D
var _apron:Node3D
var umbra:Node3D
var _last:Vector3=Vector3.INF
var _heat:OmniLight3D
var _lens:MeshInstance3D

func prepare(home) -> void:
	site=home
	host=home.host
	data=home.data.get_or_add("decor",{})
	data.merge({"flip":false,"wide":false,"hot":true,"moon":0.0,"over":false,"wind":0.0,"age":1,
		"turn":0,"catch_id":"","rain":0.0,"shift":false,"gift":0,"chair":false,"moved":false,"once":0})
	for id in SPOTS:
		nodes[id]=M.root(self,SPOTS[id],"Placed"+id)
	_build()
	_reactions()
	_fishing()
	tick(0)

func _build() -> void:
	cover=M.blocks(nodes.D01,Vector3(0,1.64,0),"TurnOver",[
		[0,0,0,98,11,69,"bd8445"],[0,-3,0,99,5,69,"519980"],[0,7,0,96,6,61,"efa959"],
		[0,11,0,13,5,55,"bb784e"],[-43,11,0,5,7,66,"713a27"],[43,11,0,5,7,66,"713a27"]])
	M.cube(nodes.D01,Vector3(0,0.79,-0.21),Vector3(0.08,1.6,0.08),"87582f")
	Props.seat(nodes.D02,Vector3.ZERO)
	extra=Props.seat(nodes.D02,Vector3.UP*0.46)
	M.blocks(nodes.D03,Vector3.ZERO,"Stove",[[0,42,0,81,82,69,"94513f"],[0,88,0,91,11,78,"575046"],
		[0,37,36,45,18,4,"ec7032"],[-15,109,0,28,32,30,"bd4327"],[18,109,0,28,32,30,"437c8a"]])
	cup=M.dish(nodes.D03,Vector3(-0.14,1.26,0),0.16,0.11,0.05,"fbefd0")
	M.dish(nodes.D04,Vector3.UP*0.48,0.66,0.43,0.91,"538094")
	M.hoop(nodes.D04,Vector3.UP*0.93,0.64,0.093,"d9d2b6")
	M.dish(nodes.D04,Vector3.UP*0.94,0.62,0.6,0.02,"314868",0.34)
	basin=M.root(nodes.D04,Vector3.UP*0.971,"Sky")
	for i in 7: stars.append(M.cube(basin,Vector3(0.42*sin(i*2.5),0,0.46*cos(i*4.2)),Vector3.ONE*0.059,"ffedaa",0.54))
	M.dish(basin,Vector3(0.26,0.019,0),0.14,0.14,0.029,"fecf73",0.64)
	cross=M.root(nodes.D05,Vector3.UP*1.46,"Net")
	M.cube(cross,Vector3.DOWN*0.74,Vector3(0.052,1.54,0.05),"7d5536")
	M.hoop(cross,Vector3.ZERO,0.49,0.071,"cb7932")
	for i in 7: M.span(cross,Vector3(0.46*cos(i),0,0.46*sin(i)),Vector3.DOWN*0.38,0.024,"fbdfb8")
	cloth=M.root(nodes.D06,Vector3.UP*2.29,"Wind")
	for i in 7:
		M.cube(cloth,Vector3(0,-0.33,(i-3)*0.21),Vector3(0.12,0.69,0.17),"c54d32" if i%2==0 else "d56138")
		M.cube(cloth,Vector3(0.06,-0.58,(i-3)*0.21),Vector3(0.13,0.049,0.17),"ffe4a3")
	for i in 9: steam.append(M.cube(nodes.D06,Vector3.ZERO,Vector3(0.31,0.024,0.034),"cefafa",0.5,0.7))
	var wheel7:=M.hoop(nodes.D07,Vector3.UP*0.79,0.49,0.13,"94612f")
	wheel7.rotation.x = PI/2
	M.cube(nodes.D07,Vector3.UP*0.43,Vector3(0.13,0.86,0.12),"594f37")
	sign=M.label(nodes.D07,Vector3.UP*0.94,"01","ffe895",0.47)
	M.dish(nodes.D08,Vector3.UP*0.49,0.26,0.42,0.87,"8f4f32")
	wheel=M.root(nodes.D08,Vector3.UP*0.91,"Carousel")
	M.dish(wheel,Vector3.ZERO,0.88,0.85,0.13,"c45332")
	for i in 8:
		var pos:=Vector3(0.67*sin(i*PI/4),0.09,0.67*cos(i*PI/4))
		M.dish(wheel,pos,0.19,0.11,0.08,"f9ecd5")
		M.cube(wheel,pos+Vector3.UP*0.081,Vector3(0.19,0.094,0.16),["fcc653","c13b2a","86b92b","d99863"][i%4])
	M.cube(nodes.D08,Vector3(0,0.96,-0.97),Vector3(0.14,0.15,0.19),"ffd96c",0.3)

func _reactions() -> void:
	umbra=M.dish(nodes.D01,Vector3.UP*0.048,1.04,1.05,0.014,"293039",0,0.49)
	umbra.scale.z=0.71
	_heat=OmniLight3D.new()
	nodes.D03.add_child(_heat)
	_heat.position=Vector3(0,0.69,0.56)
	_heat.omni_range=1.76
	_heat.light_color=Color("fdb448")
	# 月亮水缸的半边檐给了过半阴影，也可以收起再摆。
	_apron=M.blocks(nodes.D04,Vector3.ZERO,"Awning",[
		[-60,86,-32,6,172,6,"70442f"],[60,86,-32,6,172,6,"70442f"],[0,174,-14,154,9,99,"975737"]])
	for i in 9:
		M.cube(_apron,Vector3((i-4)*0.175,1.81,-0.15),Vector3(0.171,0.065,1.14),"9b5939" if i%2 else "c4754a")
	projection=M.root(nodes.D04,Vector3(0,0.04,1.52),"MoonOnPath")
	M.dish(projection,Vector3.ZERO,0.89,0.89,0.023,"1f466d",0.22,0.87)
	M.hoop(projection,Vector3.UP*0.02,0.88,0.04,"e6ce91",0.43)
	M.dish(projection,Vector3(0.22,0.03,0.046),0.32,0.32,0.015,"ffd367",0.69)
	M.dish(projection,Vector3(0.097,0.044,0.12),0.29,0.29,0.015,"294c75",0.19)
	for i in 7:
		var pos:Vector3=Vector3(sin(i*TAU/7),0,cos(i*TAU/7))*(0.67+0.042*sin(i))
		M.cube(projection,pos+Vector3.UP*0.05,Vector3.ONE*0.065,"ffedcc",0.45)
	_lens=M.hoop(nodes.D04,Vector3(0,0.97,0),0.57,0.026,"9cecef",0.25)
	sample=M.root(nodes.D07,Vector3(0.45,0.58,0.29),"Peach")
	M.cube(nodes.D07,Vector3(0.45,0.25,0.29),Vector3(0.14,0.50,0.14),"8b6134")
	M.dish(nodes.D07,Vector3(0.45,0.52,0.29),0.36,0.24,0.14,"ab632f")
	var peach:=M.dish(sample,Vector3.UP*0.19,0.22,0.14,0.31,"ca7436")
	_blush=peach.material_override
	for x in [-1,1]:
		var cheek:=M.cube(sample,Vector3(0.082*x,0.275,0),Vector3(0.21,0.21,0.26),"e69a2e")
		cheek.material_override=_blush
		cheek.rotation.z=-0.21*x
	M.cube(sample,Vector3(-0.12,0.48,0.03),Vector3(0.23,0.08,0.09),"7e9d32").rotation.z=-0.43
	M.cube(sample,Vector3(0,0.39,0),Vector3(0.039,0.21,0.047),"693e22")

func shaded(p:Vector3) -> bool:
	if not nodes.D01.visible or not data.flip: return false
	var pos:Vector3=p-SPOTS.D01
	return absf(pos.x)<0.86 and absf(pos.z)<0.69

func dawn() -> void:
	data.age=wrapi(data.age+1,1,8)
	mirror.disturb()

func _ambience(dt: float) -> void:
	umbra.visible=nodes.D01.visible and data.flip
	_heat.visible=nodes.D03.visible and data.hot and site.close(SPOTS.D03,9)
	_heat.light_energy=0.82+0.14*sin(time*6.3)
	var active:bool=nodes.D04.visible
	var radius:float=0.35+0.65*mirror.progress()
	_lens.scale=Vector3.ONE*radius
	projection.visible=mirror.feed(active,0.67 if _apron.visible else 0.0,dt)
	projection.rotation.y=basin.rotation.y
	var at:Vector3=host.feet-SPOTS.D06
	var across:bool=_last.is_finite() and _last.distance_squared_to(at)<1.0 and at.x*_last.x<=0.0 and absf(at.x-_last.x)>0.001
	if nodes.D06.visible and absf(at.z)<0.81 and absf(at.y)<1.0 and across and data.wind<=0:
		data.wind=2.4
		host.audio.play_cue("paper")
	_last=at
	var day:float=(data.age-1.0)/6.0
	sample.scale=Vector3.ONE*(0.43+0.68*day)
	_blush.albedo_color=Color("8fb845").lerp(Color("ffd663"),day*2.0) if day<0.50 else Color("ffd663").lerp(Color("ef6247"),(day-0.50)*2.0)

func _fishing() -> void:
	var tray := M.root(self,FISH_AT,"Landed")
	M.dish(tray,Vector3.UP*0.31,0.68,0.54,0.62,"99602e")
	M.hoop(tray,Vector3.UP*0.64,0.66,0.092,"ebbd76")
	M.dish(tray,Vector3.UP*0.64,0.64,0.63,0.039,"528f9e")
	for i in 8:
		var item:=M.root(tray,Vector3.UP*0.72,"Catch%d"%i)
		cast[Catalog.FISH[i]]=item
		match i:
			0:
				M.blocks(item,Vector3.ZERO,"Fish",[[0,12,0,42,29,28,"fa9e22"],[-26,15,0,16,29,27,"df5326"],[16,18,15,6,7,4,"291c21"],[0,22,0,11,17,16,"ffdc65"]])
			1: Props.seat(item,Vector3.ZERO)
			2:
				M.dish(item,Vector3.UP*0.14,0.42,0.26,0.17,"4b918c")
				M.hoop(item,Vector3.UP*0.21,0.39,0.06,"ffb93b")
				M.dish(item,Vector3.UP*0.28,0.2,0.26,0.19,"87cfc7",0.16,0.83)
				M.blocks(item,Vector3.ZERO,"Portholes",[
					[-8,27,24,7,8,6,"3b463e"],[8,27,24,7,8,6,"3b463e"]])
			3:
				for j in 6:
					M.cube(item,Vector3(0.23-j*0.092,0.15+0.1*cos(j*1.25),0.11*sin(j*1.23)),Vector3.ONE*(0.186-j*0.016),"d64431" if j%2 else "ed9836")
				M.blocks(item,Vector3.ZERO,"Dragon",[
					[24,28,0,24,26,22,"cc3929"],[36,25,2,14,12,21,"fa9a33"],[25,30,12,5,6,3,"452e20"],
					[17,45,-8,4,13,5,"e9b552"],[17,45,8,4,13,5,"e9b552"]])
			4:
				M.dish(item,Vector3.UP*0.11,0.41,0.41,0.22,"bcad8d")
				M.dish(item,Vector3.UP*0.231,0.3,0.3,0.025,"245672")
				M.hoop(item,Vector3.UP*0.253,0.35,0.072,"dcc7a2")
			5: M.dish(item,Vector3.UP*0.34,0.26,0.26,0.25,"ffd25b",1.03).rotation.x=PI/2
			6: M.blocks(item,Vector3.ZERO,"Stamp",[[0,12,0,56,21,28,"b52818"],[0,31,0,12,26,14,"6b3821"],[0,43,0,25,7,21,"ad7128"]])
			7: M.blocks(item,Vector3.ZERO,"Token",[[0,16,0,67,32,35,"6bb8b4"],[0,32,0,41,13,26,"e5ead9"],[25,17,19,6,6,4,"28292b"]])
	netshade = M.dish(self,Vector3.ZERO,1.39,1.42,0.023,"273849",0,0.53)
	warm=OmniLight3D.new()
	add_child(warm)
	warm.position=Vector3(-11.16,2.83,11.54)
	warm.light_color=Color("ffb354")
	warm.light_energy=1.3
	warm.omni_range=5.48
	for i in 23:
		drops.append(M.cube(self,Vector3.ZERO,Vector3(0.035,0.29,0.044),"a3deef",0.32,0.64))

func place(id: String) -> void:
	host.ui.dismiss()
	if id not in nodes or not site.close(site.TABLE,9.0):
		host.guide.track("回院布置",site.TABLE)
		host.tell("带回院子再摆。")
		return
	if id in site.visit.data.placed:
		site.visit.data.placed.erase(id)
		host.tell("收好了。东西还在口袋里。","paper")
	elif site.visit.place(id): host.tell("摆好了。"+str(Catalog.GOODS[id][3])+"。","accept")
	else: host.tell("院里放不下了，先收一件。")
	tick(0)
	host.diary.save()

func use_catch(label: String) -> void:
	var fish: Dictionary=host.sites.pond.line.data.kept
	if not Catalog.FISH.has(label): return
	if fish.get(label,0)<=0 and host.sites.pond.uncle.lent()!=label: return
	data.catch_id=label
	host.ui.dismiss()
	var uses: Array=host.sites.pond.line.USES
	match label:
		"金鱼","失物招领台":
			var p:=Vector3.INF
			for key in host.sites.market.boxes.BOXES:
				if key in host.sites.market.boxes.data.searched: continue
				var at: Vector3=host.sites.market.boxes.BOXES[key][0]
				if at.distance_to(host.feet)<p.distance_to(host.feet): p=at
			if p.is_finite(): host.guide.track("旧物",p)
		"旧板凳": data.chair=true
		"飞碟": host.sites.parking.data.chalk=true
		"雨龙":
			data.rain=4.0
			host.sites.dragon.data.water=1.0
			host.sites.dragon.data.rain=true
		"井口":
			data.gift+=1
			site.tea()
		"袖珍太阳":
			host.sites.dragon.data.water=maxf(0.03,host.sites.dragon.data.water-0.33)
		"云鲸": data.shift=not data.shift
	tick(0)
	host.diary.save()
	host.tell(label+"    "+uses[Catalog.FISH.find(label)]+"。","water")

func spots() -> void:
	for id in SPOTS:
		if not nodes[id].visible: continue
		var p: Vector3=SPOTS[id]+Vector3.UP*[1.51,0.61,1.04,1.0,1.43,1.65,0.81,1.02][int(id.right(1))-1]
		if id=="D05": p=cross.global_position
		site.spot("use_"+id,USES[int(id.right(1))-1],p,0.45,Catalog.GOODS[id][3],0.05)
	if not data.catch_id.is_empty(): site.spot("net_catch","再试试"+data.catch_id,FISH_AT+Vector3.UP,0.69,"钓到的东西派得上用场。")

func act(id: String) -> void:
	match id:
		"D01":
			data.flip=not data.flip
			if site.data.kit=="box": site.prep.turn("warmth")
		"D02":
			data.wide=not data.wide
			host.gesture("sit",2.0)
		"D03":
			data.hot=not data.hot
			if not data.hot and site.data.kit=="potato": site.prep.turn("bathe")
			if data.hot: site.tea()
		"D04":
			data.moon=fmod(data.moon+PI/4,TAU)
			mirror.disturb()
		"D05":
			data.over=not data.over
			if site.data.kit=="leaf": site.prep.turn("lily")
		"D06": data.wind=2.4
		"D07": data.age=wrapi(data.age-1,1,8)
		"D08": data.turn=(data.turn+1)%8
	host.diary.save()
	var message:=["换了一面帘。","给你留了半张。","红壶热，青壶凉。","等水面静两秒。","筐网换了方向。","一阵凉风进了院。","只倒转了样果的日子。","第 %d 盘到手边。"%(data.turn+1)]
	host.tell(message[int(id.right(1))-1],"ratchet")

func tick(dt: float) -> void:
	time+=dt
	for id in nodes: nodes[id].visible=id in site.visit.data.placed
	for id in cast: cast[id].visible=id==data.catch_id
	data.wind=maxf(0,data.wind-dt)
	data.rain=maxf(0,data.rain-dt)
	cover.rotation.z=lerp_angle(cover.rotation.z,PI if data.flip else 0,minf(1,dt*7))
	extra.position=Vector3(-0.68,0,0) if data.wide else Vector3.UP*0.46
	cup.position.x=-0.15 if data.hot else 0.18
	_ambience(dt)
	basin.rotation.y=lerp_angle(basin.rotation.y,data.moon,minf(1,dt*9))
	for i in stars.size():
		stars[i].scale=Vector3.ONE*(0.24+0.78*mirror.progress()+0.22*cos(time*3+i))
	cross.position.z=1.37 if data.over else 0.0
	cloth.rotation.z=0.36*sin(time*6) if data.wind>0 else sin(time*1.2)*0.046
	for i in steam.size():
		steam[i].visible=data.wind>0
		if data.wind>0: steam[i].position=Vector3(fmod(time*5+i*0.71,3.7),1+sin(3*i)*0.57,0.64*cos(i*8))
	wheel.rotation.y=lerp_angle(wheel.rotation.y,PI/4*data.turn,minf(1,dt*5))
	sign.text="果  "+str(data.age)
	netshade.position=Vector3(-11.19 if data.shift else -14.4,0.052,10.76)
	netshade.visible=data.catch_id=="云鲸" or host.sites.pond.data.shade
	if host.sites.pond.data.shade and data.catch_id!="云鲸": netshade.position.x=-11.21
	warm.visible=data.catch_id=="袖珍太阳" and site.close(site.TABLE,12.0)
	for i in drops.size():
		drops[i].visible=data.rain>0
		if data.rain>0: drops[i].position=Vector3(-12.7+cos(i*7.1)*1.4,4-fmod(time*4.6+i*0.78,4),5.81+2.04*sin(i*7.7))
