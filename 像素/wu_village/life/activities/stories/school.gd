extends "story.gd"
const BASE := Vector3(39,0,-66.93)
const START := Vector3(37.2,0.049,-68.05)
const GOAL := Vector3(45.98,0.049,-68.05)
const BREAKFAST := Vector3(45.44,0.049,-65.36)
const R := 1.31
var canopies := []
var shadows := []
var pupil: Node3D
var desk: Node3D
var board: Node3D
var noodles: Node3D
var booth: Node3D
var _bunch := []
var _pose := 0.0
var gap:=Vector3.INF
var pointing:=0.0
var together:=false

func gather(align: bool) -> void:
	together=align

func initial() -> Dictionary:
	return {"angles":[0,0,0],"safe":0,"at":START,"alt":false}

func build() -> void:
	prepare("E04",BASE+Vector3.RIGHT*2.4)
	lines = "吴村长把校门敲成了摊门。大家捧碗进教室。"
	for i in 3:
		var p := BASE+Vector3.RIGHT*2.4*i
		canopies.append(Scenery.umbrella(self,p,[["c95730","ffc963"],["398567","d5e29a"],["568fb1","ebebba"]][i]))
		shadows.append(Model.dish(self,p+Vector3.UP*0.045,R,R,0.01,"1c2a35",0,0.58))
		var lever := Model.blocks(self,p+Vector3(0,1.01,0.12),"Latch",[
			[0,0,0,47,11,12,"823b1d"],[17,11,0,9,21,8,"ef7c36"]])
		Model.label(lever,Vector3.UP*0.31,["壹","贰","叁"][i],"ffe5a3",0.22)
	for i in 9:
		var shadow := Model.blocks(self,Vector3.ZERO,"Twin",[
			[0,0,0,27,2,41,"283438"],[0,0,-31,29,2,25,"293138"],
			[-7,0,26,9,2,16,"21313b"],[7,0,26,9,2,16,"253039"]])
		_bunch.append(shadow)
	pupil = Model.blocks(self,START,"Runner",[
		[0,1,0,44,3,59,"15272a"],[0,1,-39,54,3,36,"172929"],[-24,1,6,14,3,31,"1f3437"],
		[-13,1,38,15,3,28,"1f3632"],[13,1,38,15,3,28,"132f33"],[33,1,-17,29,3,12,"243835"],
		[0,3,3,21,2,24,"ec8c3d"],[-11,3,-34,9,2,7,"ffdb7a"],[11,3,-34,9,2,7,"ffdb7a"]])
	desk = Scenery.table(self,GOAL)
	noodles = Scenery.table(self,BREAKFAST)
	Model.dish(noodles,Vector3(0,1.03,0),0.31,0.2,0.26,"ffdd95")
	Model.hoop(noodles,Vector3(0,1.16,0),0.30,0.04,"4d94ad")
	Model.signpost(self,GOAL+Vector3(0.71,0,-0.73),"代听课",1.55)
	Model.signpost(self,BREAKFAST+Vector3.RIGHT,"早面",0.95)
	board = Model.blocks(self,Vector3(45.61,1.71,-69.76),"Blackboard",[
		[0,0,0,262,129,14,"6a4128"],[0,0,8,248,117,6,"24594e"]])
	for i in 9:
		var doodle := Model.label(board,Vector3((i%3-1)*0.67,(1-floori(i/3.0))*0.37,0.15),"早","e7f2c8" if i%2 else "dfc77e",0.24+i*0.008)
		doodle.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		doodle.rotation.z = sin(i*4.7)*0.21
		doodle.outline_size = 0
	booth = Model.blocks(self,BREAKFAST,"MorningNoodles",[
		[-66,106,-26,8,212,8,"87532e"],[66,106,-26,8,212,8,"87532e"],[0,214,-5,185,12,104,"a1361c"]])
	for j in 7:
		Model.cube(booth,Vector3((j-3)*0.253,2.04,0.45),Vector3(0.246,0.25,0.07),"ea7330" if j%2 else "fff2ce")
	Model.label(booth,Vector3(0,2.35,0.21),"九人一碗面","fef5dc",1.27)
	tick(0)

func spots() -> void:
	for i in 3:
		var p := BASE+Vector3.RIGHT*2.4*i
		spot("umbrella%d"%i,"再走一次" if data.done else ("转向早摊" if i==2 and data.angles[i]==1 else "转第%d把伞"%(i+1)),p+Vector3(0,1.08,0.12),0.53,"看地上的黑影有没有连成一片。")

func use(id: String,_hold: bool) -> void:
	if data.done: replay_here(); return
	var i := int(id.right(1))
	data.angles[i] = (data.angles[i]+1)%(3 if i==2 else 2)
	data.alt = data.angles[2]==2
	note(id,"第%d把伞接影"%(i+1) if data.angles[i]>0 else "",{"act":"转伞","own":true})
	touch()
	say("最右边那把伞转向早摊了。" if data.alt else "看地上，影子只走相连的路。","ratchet")

func observe() -> void:
	_pose = 3.0
	host.audio.play_cue("knock")

func tick(dt: float) -> void:
	var active := live(dt)
	if not close(center,28) and dt>0: return
	_pose -= dt
	for i in _bunch.size():
		var angle:=i*TAU/9
		var where:=Vector3(35.38+(i%3)*0.63,0.035,-67.5+floori(i/3.0)*1.21)
		if together: where=Vector3(35.62+1.16*sin(angle),0.035,-66.01+1.06*cos(angle))
		_bunch[i].position=where if dt==0 else _bunch[i].position.move_toward(where,dt*1.6)
		_bunch[i].rotation.y = angle if together else sin(i+now*1.5)*0.38
	var points := [START]
	for i in 3:
		var canopy: Node3D = canopies[i]
		var shadow: Node3D = shadows[i]
		var offset := Vector3(0,0.049,1.3)
		if data.angles[i]==1: offset.z = -1.12
		if data.angles[i]==2: offset = Vector3(-0.31,0.049,0.18)
		var target := BASE+Vector3.RIGHT*2.4*i+offset
		shadow.position = target if dt==0 else shadow.position.move_toward(target,dt*3.8)
		canopy.rotation.z = sin(now*1.6+i)*0.023
		canopy.rotation.x = lerpf(canopy.rotation.x,0.33*(shadow.position.z-BASE.z),minf(1,dt*7.0))
		points.append(shadow.position)
	points.append(BREAKFAST if data.alt else GOAL)
	var max_step := Gate.linked(points,R)-1
	gap=Vector3.INF
	if max_step<4 and data.at.distance_to(points[max_step])<0.14:
		var after: Vector3=points[max_step+1]
		gap=points[max_step].lerp(after,0.5)
		pointing=atan2(gap.z-after.z,after.x-gap.x)
	pupil.position = data.at
	noodles.scale.y = 1.0+0.09*sin(now*7.2) if _pose>0 else 1.0
	pupil.rotation.y = -PI/2+sin(now*3.5)*0.15
	board.visible = data.routes.has("课桌")
	booth.visible = data.routes.has("早摊")
	if not active: return
	var to: int = mini(data.safe+1,max_step)
	if data.safe>max_step: data.safe = max_step
	var dest: Vector3 = points[to]
	data.at = data.at.move_toward(dest,dt*2.05)
	pupil.position = data.at
	if data.at.distance_to(dest)<0.02:
		data.safe = to
		if to==4 and max_step==4 and data.at.distance_to(points[4])<=0.17:
			var seat: String="早摊" if data.alt else "课桌"
			var proof:=trace("B010/pupil","影子",["umbrella0","umbrella1","umbrella2"],"走到"+seat,"影子")
			done("影子替人签到，面替人凉","九个人的名字，笔迹居然全一样。",seat,[proof])
		elif to<4 and data.participated: pupil.rotation.y = -PI/2+0.31*sin(now*5.1)

func reopen() -> void:
	pupil.position = START
