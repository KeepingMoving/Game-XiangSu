extends "outing.gd"
## 大黄和兜风认的是同一根空心蔗。从手上转交后，直到领回都由兜风保管。
const IDS:=["N03"]
const Walk=preload("walk.gd")
const ORIGIN:=Vector3(-67.3,0,-34.25)
const DESK:=preload("grounds.gd").SMELLS
const POSTS:=[Vector3(-66,0,-36),Vector3(-30,0,42)]
const SCENTS:=["围裙","蔗叶"]
const WHERE:=["糖坊","鱼塘"]
var run
var dog
var pup: Node3D
var route_note: Label3D
var _age:=0.0
var _nose:=0.0
var _trail: Array[Node3D]=[]
var _step:=0
var _last: Vector3

func build() -> void:
	dog=host.sites.pond.dog
	pup=actors.N03
	run=Walk.new(host,state,"N03",ORIGIN)
	state.merge({"order":[],"visits":[],"pause":0.0,"count":0,"late":0.0,"cargo":""})
	site.part("Smells",DESK)
	route_note=M.label(self,DESK+Vector3.UP*1.14,"", "fff4d3",1.47)
	route_note.visibility_range_begin=0.0
	for i in 10:
		var v:=M.blocks(self,Vector3.ZERO,"Stamp",[
			[0,0,0,12,1,9,"774034"],[-7,0,7,4,1,5,"804538"],[0,0,9,5,1,5,"804538"],[7,0,7,4,1,5,"804538"]])
		v.hide()
		_trail.append(v)
	_last=state.at
	_paint()

func _carrying() -> bool:
	return dog.data.owner=="pup" and state.cargo==dog.data.uid

func _receive() -> bool:
	var hand: Dictionary=host.item()
	if hand.get("id")!="cane" or hand.get("uid")!=dog.data.uid or hand.get("source")!="pond" or dog.data.owner!="hand":
		return false
	dog.data.owner="pup"
	state.cargo=dog.data.uid
	host.drop()
	return true

func _take() -> void:
	if not _carrying() or not host.item().is_empty(): return
	if not host.sites.pond.take("cane","空心蔗",dog.data.uid): return
	state.cargo=""
	dog.data.owner="hand"
	say("兜风张嘴。蔗还在，鞋也还在。","knock")
	_back()

func spots() -> void:
	if site.dining("N03"): return
	if state.job=="home":
		for i in 2:
			var at:=DESK+Vector3(-0.28+0.56*i,0.54,0)
			var forward: bool=state.order.is_empty() or state.order[0]!=i
			offer("sniff"+str(i),"闻"+SCENTS[i]+"去"+WHERE[i] if forward else "抹掉第一种气味",at,"按次序给兜风闻两样。手里有大黄的蔗，它能一起叼走。",0.245)
	elif state.job in ["wait","run"]:
		if state.job=="wait":
			if _carrying(): offer("sniff_take","从嘴里接蔗",state.at+Vector3.UP*0.35,"同一根，可以直接送去塘边桶口。",0.52,0.32)
			offer("sniff_back","一起回蔗地",state.at+Vector3(0.46,0.54,0),"闻错了也不丢，连蔗一起回来。",0.37)
		elif _carrying(): offer("sniff_take","从嘴里接蔗",state.at+Vector3.UP*0.44,"物件没换，接过它就回来。",0.55)
		offer("sniff_return","唤兜风回来",DESK+Vector3.UP*0.57,"它会叼着原物跑回蔗地。",0.51)
	if state.job=="home" and _carrying(): offer("sniff_take","接回甘蔗",ORIGIN+Vector3.UP*0.32,"叼了一路，它还留着。",0.39,0.29)

func answer(_id: String,i: int) -> void:
	_nose=1.8
	if i<2 and state.job=="home":
		# 单独让它闻糖或河泥，直接到这一处等。
		state.order=[i]
		_start()

func _start() -> void:
	if state.order.is_empty(): return
	if not host.item().is_empty() and not _receive():
		say("兜风只认大黄嘴里那一根。先放下手里的东西吧。")
		return
	state.job="run"
	state.pause=0.43
	state.visits=[]
	state.late=0.0
	run.go(POSTS[state.order[0]])
	site.contact("N03","兜风记住了气味")
	var text: String=WHERE[state.order[-1]]
	say("兜风动身了，到"+text+"等它。原路回来也不会丢。","step")
	_track()

func _track() -> void:
	host.guide.follow_guest("N03")

func _back() -> void:
	state.job="back"
	state.pause=0
	state.late=0
	run.go(ORIGIN)

func use(id: String,_hold: bool) -> void:
	if id in ["sniff0","sniff1"] and state.job=="home":
		var index:=int(id.right(1))
		_nose=1.02
		if not state.order.is_empty() and state.order[0]==index:
			state.order.clear()
			say("它把鼻尖埋在拖鞋里。再来。")
		else:
			state.order.append(index)
			if state.order.size()==2: _start()
			else: say("它记住了"+SCENTS[index]+"。再给它闻闻"+SCENTS[1-index]+"。","paper")
	elif id=="sniff_take": _take()
	elif id in ["sniff_back","sniff_return"]:
		_back()
		_track()
		say("听见了。它转头往蔗地跑了。","step")
	save()

func busy(_id: String) -> bool:
	return state.job!="home" or _carrying()

func rolling(_id: String) -> bool:
	return state.job in ["run","back"]

func action(_id: String) -> String:
	if _nose>0 or state.pause>0: return "work"
	return "walk" if run.walking else "idle"

func _paint() -> void:
	run.pose(pup,site.yaw("N03"))
	if state.job=="home" and _nose>0: pup.rotation.y+=0.32*sin(_age*9)
	if _carrying():
		var cane: Node3D=host.sites.pond.dock.cane
		cane.visible=true
		cane.position=pup.to_global(Vector3(0,0.28+0.019*sin(_age*12),0.44))
		cane.rotation=Vector3(0,pup.rotation.y,0.11)
	route_note.visible=close(DESK,6)
	if route_note.visible:
		var rows: Array=state.order
		if state.job=="home":
			route_note.text="先闻哪样？" if rows.is_empty() else "先去"+WHERE[rows[0]]
		elif state.job=="back": route_note.text="正往回跑"
		else: route_note.text=("在" if state.job=="wait" else "去")+WHERE[rows[-1]]+"等你"

func _arrive() -> void:
	run.walking=false
	if state.job=="back":
		state.order=[]
		state.job="home"
		state.count+=1
		if close(ORIGIN,12): say("它绕回蔗地了。","step")
		save()
		return
	var k: int=state.visits.size()
	state.visits.append(state.order[k])
	if k+1>=state.order.size():
		state.job="wait"
		state.late=0.0
		if close(state.at,11): say("兜风翻起耳朵，鞋子压在爪下等你。","knock")
	else:
		state.pause=1.46
		run.go(POSTS[state.order[k+1]])
	save()

func tick(dt: float) -> void:
	_age+=dt
	_nose=maxf(0,_nose-dt)
	if state.job=="wait":
		state.late+=dt
		if state.late>=90 and not close(state.at,8): _back()
	elif rolling("N03"):
		if state.pause>0: state.pause=maxf(0,state.pause-dt)
		elif run.advance(dt,5.45): _arrive()
		if _last.distance_to(state.at)>0.74 and close(state.at,19):
			_step=(_step+1)%_trail.size()
			var foot:=_trail[_step]
			foot.position=_last+Vector3.UP*0.028
			foot.rotation.y=state.yaw
			foot.show()
			_last=state.at
		elif not close(state.at,19): _last=state.at
	elif not close(ORIGIN,25) and not _carrying(): return
	_paint()
