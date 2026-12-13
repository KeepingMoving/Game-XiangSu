extends "outing.gd"
## 灶盖决定去向，锅屉从原桌取，受热时才移动。旅客站在系过绳的竹盘上可以搭一程。
const IDS:=["N01"]
const Grounds=preload("grounds.gd")
const LID:=Grounds.STOVE+Vector3.UP*0.733
const POT:=LID+Vector3.UP*0.123
const TABLE:=Grounds.BENCH+Vector3.UP*0.82
const TRAY:=Grounds.STOVE+Vector3(-0.45,0,1.22)
const QUILT:=Grounds.STOVE+Vector3(0,0.92,-1.28)
const DURATION:=2.24
var basket: Node3D
var cover: Node3D
var tray: Node3D
var towel: Node3D
var strings: Node3D
var knot: Node3D
var fire: Node3D
var _clock:=0.0
var _warm:=0.0
var clouds: Array[Node3D]=[]

func build() -> void:
	state.merge({"place":"table","side":0,"tied":false,"warm":false,"full":false,"time":0.0,"ride":false})
	site.part("Brazier",Grounds.STOVE)
	fire=M.cube(self,Grounds.STOVE+Vector3(0,0.23,0.35),Vector3(0.21,0.12,0.04),"ff8338",1.4)
	cover=site.part("SteamLid",LID)
	basket=site.part("Steamer",TABLE)
	tray=site.part("BambooTray",TRAY)
	M.blocks(self,Grounds.BENCH,"Breakfast",[
		[0,78,0,98,8,72,"9d603a"],[0,68,0,83,13,58,"753f27"],
		[-36,32,-24,8,64,8,"ae7141"],[36,32,-24,8,64,8,"ae7141"],
		[-36,32,24,8,64,8,"ae7141"],[36,32,24,8,64,8,"ae7141"],
		[0,24,0,77,6,7,"7f452a"]])
	M.blocks(self,QUILT,"Quilt",[
		[-49,-47,0,6,90,9,"864c32"],[49,-47,0,6,90,9,"864c32"],
		[0,-7,0,105,8,63,"b07349"],[0,-3,0,89,7,58,"558993"],
		[-36,-19,27,13,35,8,"355c7a"],[30,-19,27,13,36,8,"355c7a"]])
	towel=M.blocks(self,LID+Vector3(-0.32,-0.11,0.27),"Towel",[[-7,-10,0,22,39,4,"78afce"],[-7,-23,1,22,6,5,"fff5dc"]])
	knot=M.hoop(tray,Vector3(0.31,0.09,0),0.089,0.043,"bf3722")
	strings=M.root(tray,Vector3.ZERO,"Raise")
	for side in [-1,1]:
		M.span(strings,Vector3(side*0.38,0.07,0),Vector3(side*0.36,1.13,0),0.017,"c13b21")
		M.cube(strings,Vector3(side*0.36,1.12,0),Vector3(0.07,0.14,0.07),"d75438")
	for i in 8: clouds.append(M.dish(self,Vector3.ZERO,0.136,0.19,0.22,"fff5c8",0.38,0.45))
	_update_positions()

func _over() -> bool:
	var d: Vector3=host.feet-tray.position
	return absf(d.x)<0.47 and absf(d.z)<0.47 and absf(d.y)<0.36

func _height(t: float) -> float:
	return 1.95*pow(maxf(0,sin(PI*clampf(t/DURATION,0,1))),1.42)

func lift(v: Vector3,dt: float) -> Vector3:
	if not state.ride or dt<=0.0: return v
	if not _over() or host.controls.driving or host.locked!="" or v.y>0.1:
		state.ride=false
		return v
	host.controls.velocity_y=0
	v.y=(_height(state.time+dt)-host.feet.y)/dt
	return v

func _update_positions() -> void:
	host.eye.companion_at=basket.position if state.ride else Vector3.INF
	var up:=_height(state.time)
	var t:=smoothstep(0.22,0.96,float(state.time)/DURATION)
	var end:=TABLE if state.side else QUILT
	cover.rotation.y=PI/2 if state.side else PI
	cover.rotation.x=-0.13*_warm
	fire.scale.y=1.1+0.38*sin(_clock*14.0)
	knot.visible=not state.tied
	strings.visible=state.tied
	tray.position.y=up if state.tied else 0.0
	towel.visible=state.place=="quilt"
	match state.place:
		"hand":
			basket.position=host.feet+Vector3(0.11,0.92,-0.61).rotated(Vector3.UP,host.eye.yaw)
		"air":
			basket.position=POT.lerp(end,t)+Vector3.UP*up
		"quilt": basket.position=QUILT
		"stove": basket.position=POT
		_: basket.position=TABLE
	for i in clouds.size():
		var cloud: Node3D=clouds[i]
		var r:=fposmod(_clock*0.94+0.122*i,1.0)
		var strong: bool=state.place=="air"
		cloud.visible=(strong or i<3) and close(POT,20)
		cloud.position=POT+Vector3(0.16*sin(i*3.6+r*4.0),r*(2.51 if strong else 0.78),0.14*cos(i+r*3.86))
		if strong: cloud.position+=0.75*(end-POT)*t*r
		elif state.place=="quilt": cloud.position+=QUILT-POT
		cloud.scale=Vector3.ONE*(0.2+sin(PI*r)*0.75)*(1.19 if strong else 0.56)

func spots() -> void:
	if site.holds("steamer"):
		offer("flue","放到锅盖上",POT,"靠近蒸蒸旁边的小灶。R 端回桌上。",0.53)
		return
	if site.dining("N01") or state.place=="air": return
	if state.place=="quilt":
		offer("towel","冷毛巾收气",towel.position,"把笼屉收回锅盖上，再转一下盖子。",0.42)
		return
	if state.place=="table":
		offer("bun","端竹笼",TABLE+Vector3.UP*0.16,"把它放到旁边那只小灶上。",0.38)
	offer("flue","锅盖转向"+("晒被" if state.side else "隔壁桌"),LID+Vector3(0.14,-0.02,0.36),"盖沿有金箭头，包子跟着箭头去。",0.29)
	if state.place=="stove":
		offer("blow","喂蒸蒸一口",POT+Vector3.UP*0.31,"蒸蒸一吹气，笼屉就飞了。先给脚下的竹盘系上绳，还能搭便车。",0.32,0.13)
		offer("hitch","解开红绳" if state.tied else "给竹盘系绳",TRAY+Vector3(0.26,0.14,0),"走上竹盘，再让蒸蒸吹。",0.35)

func use(id: String,_hold: bool) -> void:
	if site.holds("steamer"):
		if id=="flue": load_lid()
		return
	match id:
		"bun":
			if state.place!="table" or not site.take("steamer","蒸笼","steam:1"): return
			state.place="hand"
			say("热乎！端到蒸蒸身边的小灶上，E 放下。")
		"flue":
			state.side=1-state.side
			say("箭头指向隔壁桌。" if state.side else "这回朝着晒被。","knock")
		"hitch":
			state.tied=not state.tied
			say("站上竹盘，对着包子按 E。" if state.tied else "这回只送包子。")
		"towel":
			state.place="stove"
			say("被子暖了，笼屉也收回来了。试试转一下盖子。","water")
		"blow":
			if state.place!="stove": return
			state.place="air"
			state.time=0.0
			state.ride=state.tied and _over()
			say("抓稳了，别往外走！" if state.ride else "蒸蒸腮帮子鼓起来了。","step")
	_update_positions()
	save()

func _in_hand() -> bool:
	return site.holds("steamer") and host.item().get("uid")=="steam:1" and state.place=="hand"

func load_lid() -> void:
	if not _in_hand(): return
	if not close(POT,2.42) or not host.focus.clear_line(host.feet+Vector3.UP,POT):
		say("把蒸笼端近小灶。想放回桌上就按 R。")
		return
	host.drop()
	state.place="stove"
	say("转锅盖能换方向。对着包子按 E，请蒸蒸吹一口。","knock")
	_update_positions()
	save()

func return_basket() -> void:
	if not _in_hand(): return
	host.drop()
	state.place="table"
	_update_positions()
	save()
	say("包子还在原来那桌。")

func busy(_id: String) -> bool:
	return state.place=="air"

func action(_id: String) -> String:
	return "work" if _warm>0 or state.place=="air" else "idle"

func answer(_id: String,index: int) -> void:
	_warm=2.72 if index!=2 else 0.0
	if index==1: state.side=1

func tick(dt: float) -> void:
	if state.place not in ["air","hand"] and not close(POT,43): return
	_clock+=dt
	_warm=maxf(0,_warm-dt)
	if state.place=="air":
		state.time+=dt
		_warm=0.3
		if state.time>=DURATION:
			state.time=0.0
			state.ride=false
			state.place="table" if state.side else "quilt"
			if state.side: state.full=true
			else: state.warm=true
			site.contact("N01","蒸蒸给隔壁桌送了包子" if state.side else "蒸蒸把被子吹暖了")
			if close(POT,12): say("一桌人举着筷子，包子刚刚好。" if state.side else "包子给被子盖上了。灶前的冷毛巾能收气。","knock")
			save()
	_update_positions()
