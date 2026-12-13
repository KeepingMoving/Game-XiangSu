extends "../activities/site.gd"
## 邮筒、校门、晒绳和检修灯只读取当日出工结果，未到站的信不预演。
const MODEL=preload("rounds.glb")
const BOX:=Vector3(-17.76,1.46,6.37)
const Chores=preload("chores.gd")
const SCHOOL:=Chores.SCHOOL
const LAMP:=Chores.LAMP
const STROKES := [
	[[-27,26],[27,26]],[[-22,15],[-22,-23]], [[-22,15],[22,15],[22,-23],[17,-20]],
	[[0,25],[0,-22]],[[-15,8],[-8,3]],[[-15,-6],[-8,-11]], [[8,8],[15,3]], [[8,-6],[15,-11]]
]
var job
var state: Dictionary
var flag: Node3D
var slate: Node3D
var envelope: Node3D
var bulb: Node3D
var cloth: Node3D
var package: Node3D
var note: Node3D
var lamp: OmniLight3D
var ink: Array[Node3D]=[]
var leaves: Array[Node3D]=[]
var _previous := -1

func build() -> void:
	for row in Chores.FURNITURE:
		Model.body(self,row[0]+Vector3.UP*row[1].y*0.5,row[1])
	job=host.people.chores
	state=job.data
	var file:=MODEL.instantiate()
	add_child(file)
	var kit:=file.get_node("FromNeighbours")
	var tin: Node3D=kit.get_node("TinBox")
	tin.position=BOX
	tin.rotation.y=PI*0.5
	flag=kit.get_node("PostFlag")
	flag.position=BOX+Vector3(0.15,0.08,-0.22)
	flag.rotation.y=PI*0.5
	envelope=kit.get_node("Envelope")
	envelope.rotation.y=PI*0.5
	envelope.rotation.x=0.32
	slate=kit.get_node("Slate")
	slate.position=SCHOOL
	slate.rotation.y=-0.51
	for stem: Array in STROKES:
		var brush:=Model.root(slate,Vector3.ZERO,"Chalk")
		for i in range(1,stem.size()):
			Model.span(brush,_point(stem[i-1]),_point(stem[i]),0.028,"ffe5b4")
		ink.append(brush)
	var loc:=Vector3(39.56,0.039,-63.49)
	for i in 18:
		var leaf:=Model.root(self,loc,"Leaf")
		var pivot: MeshInstance3D=Model.cube(leaf,Vector3.ZERO,Vector3(0.093,0.023,0.17),["d99232","a45920","cc931d","87943d"][i%4])
		pivot.rotation.y=i*1.729
		pivot.rotation.z=sin(i*5.0)*0.22
		leaves.append(leaf)
	kit.get_node("StormLamp").position=LAMP
	var stool:=Model.blocks(self,LAMP,"OilCrate",[
		[0,-4,0,42,8,36,"b57237"],[0,-51,0,38,5,32,"795335"]])
	for i in [-1,1]:
		for j in [-1,1]: Model.cube(stool,Vector3(i*0.164,-0.39,j*0.128),Vector3(0.05,0.74,0.05),"865335")
	bulb=Model.dish(self,LAMP+Vector3.UP*0.192,0.107,0.107,0.19,"ffda75",1.6)
	lamp=OmniLight3D.new()
	add_child(lamp)
	lamp.position=LAMP+Vector3.UP*0.2
	lamp.omni_range=2.61
	lamp.light_color=Color("ff9d4f")
	package=kit.get_node("TiedBag")
	package.position=Chores.BAG
	package.rotation.y=0.19
	Model.blocks(self,package.position,"BreadTray",[
		[0,-2,0,52,4,39,"ab6944"],[0,-8,0,43,8,31,"8c4e30"],[-19,-36,-11,5,72,5,"8a5635"],
		[19,-36,-11,5,72,5,"8b512c"],[-19,-36,11,5,72,5,"815335"],[19,-36,11,5,72,5,"8b5534"]])
	# 拆出挂布单独转轴，避免整根晾衣架跟着动。
	cloth=kit.get_node("Gingham")
	cloth.position=Vector3(-16.63,2.88,24.57)
	note=Model.blocks(self,Vector3(-26.62,1.58,-21.86),"Register",[
		[0,0,0,42,54,2,"efe9cb"],[0,21,2,36,5,2,"c44726"],[-6,-6,2,8,9,2,"b83e23"]])
	for i in 4:
		Model.cube(note,Vector3(0.06,0.12-0.075*i,0.02),Vector3(0.15+0.04*(i%2),0.016,0.02),"614534")
	tick(0)

func _point(a: Array) -> Vector3:
	return Vector3(a[0],a[1],4.2)*0.01

func letters() -> int:
	var result:=0
	for stroke in ink:
		if stroke.visible: result+=1
	return result

func _school(dt: float) -> void:
	var count:=floori(state.effort[19]*8.0)
	if count!=_previous:
		for i in 8: ink[i].visible=i<count
		_previous=count
	if dt!=0 and not close(SCHOOL,25.0): return
	var f: float=state.effort[20]
	for i in leaves.size():
		var u:=smoothstep(i/24.0,i/24.0+0.28,f)
		leaves[i].position=Vector3(39.55+cos(i*6.76)*0.67,0.035,-63.57+0.44*sin(i*3.814)).lerp(
			Vector3(39.06+0.13*sin(i),0.035+i*0.0034,-63.45+0.21*cos(i*2.1)),u)+Vector3.UP*sin(PI*u)*0.17

func tick(dt: float) -> void:
	var t: float=diary.state.elapsed
	var unread: bool=job.unread()
	envelope.visible=unread or (state.sent==state.day and state.reply==state.sent)
	if envelope.visible:
		envelope.position=BOX+Vector3(0.165,0.079+0.012*sin(t*3.9),0.0) if unread else BOX+Vector3(0.16,0.022,0.01)
		envelope.rotation.z=0.11 if unread else -0.09
	flag.rotation.z=0.09*sin(t*3.2) if unread else -1.44
	_school(dt)
	var light: float=state.effort[16]
	bulb.visible=light>0.61 and (light>=1 or sin(t*22.0)>-0.12)
	lamp.visible=bulb.visible and close(LAMP,14)
	if lamp.visible: lamp.light_energy=0.89+0.155*sin(t*4.6)
	note.visible=state.effort[21]>=1
	package.visible=state.effort[5]>=0.91
	package.scale.y=maxf(0.02,smoothstep(0.91,1.0,state.effort[5]))
	cloth.visible=state.effort[3]>0.55
	cloth.scale.y=maxf(0.02,smoothstep(0.55,1.0,state.effort[3]))
	cloth.rotation.x=-0.16-0.09*sin(t*2.32)
	cloth.rotation.z=0.024*sin(t*3.19)

func spots() -> void:
	if host.locked!="" or not host.item().is_empty(): return
	if state.sent>0:
		spot("mailbox","拆开今天的晨报" if job.unread() else "翻一翻旧信",BOX+Vector3.RIGHT*0.18,0.34,"吴六哥亲自送来的。",-0.22)
	else:
		spot("mailbox","看看蓝信箱",BOX+Vector3.RIGHT*0.18,0.32,"旗子升起来就有信了。",-0.46)
	if package.visible: spot("parcel_wrap","摸摸油纸包",package.position+Vector3.UP*0.14,0.24,"纸包没有写价钱。",-0.3)
	if _previous==8: spot("weather_word","擦一笔雨",SCHOOL+Vector3(-0.09,0,0.177),0.32,"黑板下面有一块板擦。",-0.35)

func use(id: String,_hold: bool) -> void:
	match id:
		"mailbox":
			if state.sent==0:
				say("吴六哥每天先去村口分报，再到这儿。","paper")
				return
			state.read=state.sent
			var options: Array=[["合上信",host.ui.dismiss]]
			if state.reply!=state.sent: options.push_front(["回张纸条，谢谢六哥",_reply])
			host.menu("letter","第 %d 天   /   槐荫晨报"%state.sent,job.letter(),options,"回信已经夹好。" if state.reply==state.sent else "借住屋收   ·   吴传声投递")
			diary.save()
		"parcel_wrap":
			package.rotation.y+=0.32
			say("还热着。油纸写道，给错过早饭的那个人。","paper")
		"weather_word":
			state.effort[19]=0.84
			say("粉笔灰落到掌心。吴老师回来时会把雨点补上。","paper")
			diary.save()

func _reply() -> void:
	if state.sent!=state.read or state.reply>=state.sent: return
	state.reply=state.sent
	diary.save()
	host.ui.dismiss()
	say("压在小旗底下了，六哥下趟就能看见。","paper")
