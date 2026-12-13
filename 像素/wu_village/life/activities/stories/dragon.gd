extends "story.gd"
const CENTER := Vector3(-16,0,26.2)
const WINDOW := Vector3(-14,1.78,22.48)
const HANG := Vector3(-16,1.75,24.82)
const TO_SLOPE := Vector3(-18.05,1.07,25.0)
const CLIP := Vector3(-17.42,1.22,25.15)
const BEAST := Vector3(-14.65,0,25.45)
var cotton: Node3D
var dragon: Node3D
var tail := []
var clips := []
var blower: Node3D
var bath: Node3D
var strip: Node3D
var art: Node3D
var wind := []
var _target := Vector3.ZERO
var _breath := 0.0
var _towel: Node3D
var _water_ring: Node3D
var _thank_you:=0.0

func initial() -> Dictionary:
	return {"water":0.91,"p":HANG,"clipped":false,"place":0,"air":false,"bath":false,"rain":false}

func build() -> void:
	prepare("E08",CENTER,120)
	lines = "吴奶奶连盆端去晒太阳。龙趴在她肩头，打了一个嗝。"
	cotton = Scenery.laundry(self,Vector3(-16,2.05,24.44))
	dragon = Model.root(self,HANG,"Dragon")
	for i in 9:
		var node := Model.blocks(dragon,Vector3(-1.04+0.26*i,0,0),"Segment",[
			[0,0,0,27,32-i,11,"c64320" if i%2 else "dc6122"],[0,-12,4,24,5,6,"ffd77b"],
			[-1,17,0,12,9,7,"eda044"],[2,0,7,10,13,5,"fbc64e"]])
		tail.append(node)
	Model.blocks(tail[0],Vector3.ZERO,"Brow",[
		[-11,3,0,46,41,29,"dd3e22"],[-25,-6,0,27,19,32,"ff9c43"],[-22,10,16,11,14,5,"fff6c5"],
		[-21,10,19,6,8,3,"442320"],[-28,-21,16,32,4,3,"e6982d"],[3,27,0,9,18,8,"ffc935"]])
	for i in 2:
		clips.append(Model.blocks(self,CLIP+Vector3.RIGHT*2.79*i,"Pin",[
			[0,-53,0,7,95,7,"725530"],[0,0,0,21,32,11,"d5a55b"],[0,0,7,14,11,5,"874322"]]))
	blower = Ensemble.make(self,"G24",BEAST)
	blower.rotation.y = -1.35
	bath = Ensemble.make(self,"G21",Vector3(-17.77,0,26.83))
	Model.dish(self,Vector3(-17.77,0.18,26.83),0.72,0.61,0.36,"895934")
	Model.dish(self,Vector3(-17.77,0.37,26.83),0.68,0.68,0.04,"569aa0")
	_towel=Model.blocks(self,Vector3.ZERO,"FoldedTowel",[
		[0,0,0,57,8,34,"f2ede0"],[-23,1,0,4,8,34,"bc4138"],[21,1,0,4,8,34,"bc4138"],
		[0,6,3,52,6,26,"fff8c9"],[-19,8,3,4,5,26,"578684"]])
	_water_ring=Model.hoop(self,Vector3(-17.77,0.41,26.83),0.48,0.035,"b3eee2",0.31)
	strip = Model.cube(self,TO_SLOPE,Vector3(1.4,0.12,3.7),"ca9047")
	strip.rotation.x = 0.5
	strip.name = "Slope"
	art = Model.root(self,Vector3(-14.12,1.85,20.96),"WindowPaper")
	for j in 7:
		Model.cube(art,Vector3(0,0.14*sin(j*1.1),0.15*j),Vector3(0.05,0.21,0.17),"e1461a" if j%2 else "f8a233")
	Model.cube(art,Vector3(0.0,0.06,-0.17),Vector3(0.086,0.32,0.33),"db4632")
	Model.cube(art,Vector3(-0.046,0.09,-0.25),Vector3(0.04,0.07,0.07),"ffdc5d")
	Model.signpost(self,Vector3(-13.28,0,26.1),"慢喷嚏",1.21)
	for i in 12: wind.append(Model.cube(self,Vector3.ZERO,Vector3(0.21,0.04,0.05),"ffe3a8",0.8))
	tick(0)

func spots() -> void:
	spot("drying","再晾一回" if data.done else ("压紧衣夹" if data.clipped else "松开衣夹"),CLIP,0.53,"先松开，让鼻息能穿过湿布。")
	if data.done: return
	spot("crease","转到窗边" if data.place!=0 else "排好纸龙",HANG-Vector3.UP*0.29,0.55,"调位置，让龙能在窗边停下。")
	spot("sniff","引一口热风",BEAST+Vector3.UP*0.78,0.55,"火山兽想帮你烘干。")
	spot("basin","把水盆推近",bath.position+Vector3.UP*0.81,0.51,"水豚一泡，喷嚏也慢了。")

func use(id: String,_hold: bool) -> void:
	if data.done: replay_here(); return
	match id:
		"drying":
			data.clipped = not data.clipped
			note("clip","松开竹夹" if data.clipped else "",{"act":"松夹"})
			say("松开了。给纸龙挑个落脚点。" if data.clipped else "夹上了，湿度还留着。","ratchet")
		"crease":
			data.place = (data.place+1)%3
			note("place",["","移到窗边","摆到布坡"][data.place],{"act":"排布"})
			say(["留在绳头。","纸龙往窗边探头。","横批往布坡滑。"][data.place],"paper")
		"sniff":
			data.air = not data.air
			say("纸龙在风里甩起了尾巴。" if data.air else "火山兽憋住了。","spring")
		"basin":
			data.bath = not data.bath
			note("slow","盆水拖慢喷嚏" if data.bath else "",{"act":"推盆","reaction":"水","own":true,"partner":"G21"},"麻薯")
			if data.bath: note("place","")
			if data.bath: data.place = 2
			say("喷嚏变慢了，把帘子吹成布坡。" if data.bath else "水盆搬远了。","water")
	touch()

func observe() -> void:
	_breath = 2

func tick(dt: float) -> void:
	var active := live(dt)
	if not close(CENTER,29) and dt>0: return
	if host.sites.pond.data.spray:
		data.water = 1.0
		data.rain = true
		host.sites.pond.data.spray = false
	var before: Vector3 = data.p
	_breath = maxf(0,_breath-dt)
	var windbreak: bool = host.sites.has("market") and host.sites.market.wind_blocked(BEAST+Vector3.UP*0.68,data.p)
	var blowing: bool = data.air and data.clipped and not windbreak
	var slack: bool = data.bath and data.place==2
	var resting := false
	if active:
		if blowing:
			var prior: float=data.water
			data.water=maxf(0.025,data.water-dt*(0.28 if slack else 0.43))
			if prior>0.2 and data.water<=0.2:
				note("wind","热风吹干",{"act":"引风","reaction":"风","partner":"G24"},"小熨斗")
				data.slow_dry=slack
		if data.clipped:
			if data.place==1: _target = WINDOW
			elif slack: _target = TO_SLOPE+Vector3.UP*0.27
			else: _target = HANG
		else: _target = HANG-Vector3.UP*0.57
		data.p = data.p.move_toward(_target,1.92*dt)
		resting = (data.place==1 or slack) and data.clipped and data.p.distance_to(_target)<0.05
		if timer.feed(Gate.paper(data.water,resting,before.distance_to(data.p)/maxf(dt,0.00001)),dt):
			var method: String="布坡" if slack else "窗花"
			var keys: Array=["clip","place","wind"]
			if slack and data.get("slow_dry",false): keys.append("slow")
			var arc:=trace("B056/dragon","湿横批",keys,"落稳在"+method,"纸龙")
			if done("横批干了，字还在游","吴奶奶说，窗花的尾巴刚才明明朝左。",method,[arc]):
				diary.meet("G20","帮半两找到落脚处")
				diary.meet("G24","朝湿布吹过一口气")
				if slack: diary.meet("G21","推盆接住慢喷嚏")
				else:
					_thank_you=2.48
					data.towel=true
					diary.meet("G21","递来叠好的擦手巾")
					_breath=0.0
				diary.save()
	dragon.position = data.p
	dragon.rotation.y = -PI*0.5 if data.place==1 and data.p.distance_to(WINDOW)<0.12 else 0
	for i in 9: tail[i].position.y = 0.11*sin(i*0.77+now*4.7)*(1.0-data.water)+0.018*i
	cotton.rotation.z = (0.28 if slack else 0.0)+0.016*sin(now*3.1)
	art.visible = data.routes.has("窗花")
	art.rotation.x = 0.08*sin(now*3.31)
	strip.visible = slack or data.routes.has("布坡")
	for i in clips.size(): clips[i].rotation.z = 0.56 if data.clipped else 0
	if _thank_you>=1.28 and _thank_you-dt<1.28:
		say("麻薯递来擦手巾。它问，晚、饭、留、座？","paper")
	_thank_you=maxf(0,_thank_you-dt)
	_towel.visible=data.get("towel",false) and data.done
	_water_ring.visible=_thank_you>0
	var arc:=sin(PI*(1-_thank_you/2.48))
	_water_ring.scale=Vector3.ONE*(0.82+arc*0.56)
	bath.position.y = (0.27 if data.bath else 0.04)+0.22*arc
	_towel.position=bath.position+Vector3(0.22,0.57+0.16*arc,0.62+0.15*arc)
	_towel.rotation.x=-0.24-0.09*arc
	blower.scale.y = 1+0.055*sin(now*5) if blowing else 1
	for i in wind.size():
		var piece: Node3D = wind[i]
		piece.visible = blowing or _breath>0.0
		if piece.visible:
			var f := fmod(now*(0.71 if slack else 1.86)+i*0.181,1.0)
			piece.position = (BEAST+Vector3.UP*0.62).lerp(data.p,f)+Vector3(cos(i)*0.24,0.14*sin(i*1.73),0)
	if close(CENTER,4.8) and active and data.participated:
		host.hud.hint = "纸箱挡住了喷嚏" if windbreak else "纸龙含水  %d%%     %s"%[ceili(data.water*100),"等它落稳" if data.water<=0.2 else "让风穿过布"]
