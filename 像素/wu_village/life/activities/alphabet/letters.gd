extends "../site.gd"
## B010 校门东面的形状课。窗口和公厨共用飞行器，口袋只借走字形，不复制文具。
const Props = preload("alphabet_art.gd")
const Flight = preload("../delivery/flight.gd")
const RACK:=Vector3(49.92,0,-66.85)
const SILL:=Vector3(53.28,0,-68.67)
const DESK:=Vector3(50.6,0,-63.64)
const BASKET:=SILL+Vector3.UP*1.42
const SUPPORT:=SILL+Vector3(-1.0,0,0.52)
const TOOL:={"O":"圆圈 · 平接或竖滚","I":"直板 · 撑开窗扇","U":"弯兜 · 接住轻物","L":"拐角 · 横着改道"}
const THINGS:=["铅笔","一盒粉笔","练习册"]
var rack: Node3D
var hinge: Node3D
var props: Dictionary={}
var serials: Array=[]
var pictures: Array=[]
var bell: Node3D
var rule
var shot: Dictionary={}
var forecast: Dictionary={}
var choose:=""
var orientation:=0
var aim:=Vector3.INF
var _ball:=0.0
var _clock:=0.0
var _clear:=false
var _bell_at:=-1.1

func initial() -> Dictionary:
	return {"loans":[],"ground":{},"sent":{},"photo":false,"start":false,"left":75.0,
		"ate":[],"rolling":0.0,"open":0.0,"uid":["pencil:1","chalk:1","book:1"]}

func build() -> void:
	rule=host.sites.delivery.flight
	rack=Props.rack(self,RACK)
	hinge=Props.window_frame(self,SILL)
	preload("../stories/story_props.gd").table(self,DESK)
	Model.signpost(self,DESK+Vector3(-1.37,0,0.06),"借 文 具",1.18)
	bell=Model.dish(rack,Vector3(1.78,1.24,0),0.14,0.25,0.35,"e4a234")
	Model.span(rack,Vector3(1.1,1.56,0),Vector3(1.8,1.56,0),0.071,"845326")
	Model.span(rack,Vector3(1.8,1.56,0),Vector3(1.8,1.31,0),0.046,"905639")
	Model.blocks(self,SUPPORT,"Post",[[0,34,0,24,68,23,"935426"],[0,71,0,37,12,37,"daa452"]])
	for id in TOOL:
		props[id]=Props.world(self,id)
		props[id].hide()
	var photo:=Model.blocks(self,Vector3(55.39,0,-68.39),"Portrait",[
		[0,73,0,11,146,11,"7d4928"],[0,148,0,139,98,17,"a06131"],
		[0,148,10,126,86,5,"ebcf98"],[0,148,13,114,74,3,"294742"]])
	for i in 3:
		serials.append(Props.stationery(self,i))
	for i in 4:
		var id: String=TOOL.keys()[i]
		var piece:=Props.glyph(photo,id)
		piece.position=Vector3((i-1.5)*0.28,1.51,0.21)
		piece.scale=Vector3.ONE*0.14
		if id!="I": piece.rotation.x=-PI/2 if id=="U" else PI/2
		pictures.append(piece)
	Model.label(photo,Vector3(0,2.22,0.09),"结业合影","fff5c6",1.09)
	photo.hide()
	for i in 9:
		Model.cube(self,SILL+Vector3(0,0.033,1.93+i*0.51),Vector3(0.10,0.019,0.23),"f8da8a",0.12)
	if holds("stationery") and data.sent.has(host.item().uid): host.drop()
	if holds("stationery") and host.item().has("net") and not data.ground.has(host.item().net):
		host.item().erase("net")
	tick(0)

func is_open() -> bool:
	return (data.ground.has("I") or data.open>0) and hinge.rotation.x<=-1.42

func spots() -> void:
	spot("alphabet","借两块活字",RACK+Vector3.UP*1.07,0.71,"校工的四块活字，同一时间最多借两块。")
	spot("window_bar","看看小窗" if not is_open() else "窗边的字牌",SILL+Vector3(0,1.56,0.46),0.68,"用直板撑开，或把圆圈沿地上的线滚过来。")
	if data.sent.size()<3 and host.item().is_empty():
		spot("pencil","拿"+THINGS[data.sent.size()],DESK+Vector3.UP*1.11,0.64,"把三件文具送到小窗里，落空不会丢。")
	if data.photo: spot("portrait","看活字合影",Vector3(55.39,1.43,-68.24),0.57,"第一张合影，记着字牌的用法。")
	for id in data.ground:
		if host.item().get("net","")==id:
			spot("unhook","从字牌取回"+host.item().title,contact(id),0.71,"还是刚才那一件。",0.26)
		else:
			spot("frame_"+id,"挪动 "+id,contact(id),0.41,TOOL[id])

func use(id: String,_hold: bool) -> void:
	match id:
		"alphabet": borrow()
		"window_bar":
			var options: Array=[]
			if "I" in data.loans:
				if data.ground.has("I"): options.append(["收起直板",pack.bind("I")])
				else: options.append(["用直板撑开",prop_window])
			if "O" in data.loans: options.append(["滚圈开窗",roll])
			options.append(["去借活字",host.guide.track.bind("校门活字摊",RACK)])
			host.menu("sill","三样东西，送进小窗","直板撑在左边，或者把圆圈放在黄线上滚。\n窗扇抬起时，轻放或抛进去都行。",options,"文具在黄线旁的小桌上。")
		"pencil":
			if data.sent.size()==3: return
			var i: int=data.sent.size()
			if take("stationery",THINGS[i],data.uid[i],{"index":i,"cool":true,"light":true}):
				data.start=true
				say("小窗在黄线那头。轻放，或按住左键试抛。","paper")
				diary.save()
		"unhook":
			if host.item().has("net"):
				var src: String=host.item().source
				host.item().erase("net")
				if src=="delivery": host.sites.delivery.retake()
				say("接住了，还是这件"+host.item().title+"。","accept")
				diary.save()
		"portrait":
			host.menu("class_picture","一个班还剩四块活字","三样文具都齐了。吴响把铃声留到放学。\n合影里记下了"+"、".join(data.ate)+"。",[["再来三样",again],["看看就好",host.ui.dismiss]],"合影只留故事，不发工分。")
		_:
			if id.begins_with("frame_"): tool(id.right(1))

func borrow(problem:="") -> void:
	var opts: Array=[]
	for id in TOOL:
		var prefix: String="还 " if id in data.loans else "借 "
		opts.append([prefix+TOOL[id],toggle.bind(id)])
	if not data.loans.is_empty(): opts.append(["摆一块试试",pocket])
	opts.append(["我先走了",host.ui.dismiss])
	host.menu("alphabet","校门口    /    活字借用","把铅笔、粉笔和练习册送进小窗。\n借走的字可以装进口袋，带去公厨试试。",opts,problem if problem!="" else "可借两块    ·    已借 "+str(data.loans.size())+"    ·    还回去随时再换")

func toggle(id: String) -> void:
	if id in data.loans:
		if busy(id): borrow("这块字还在接东西，先取出来。"); return
		data.loans.erase(id)
		data.ground.erase(id)
	elif data.loans.size()<2: data.loans.append(id)
	else: borrow("已经借了两块。先还一块，再换新的。"); return
	_refresh()
	diary.save()
	borrow()

func busy(id: String) -> bool:
	return host.item().get("net","")==id or (id=="O" and data.rolling>0) or host.locked!="" or not shot.is_empty()

func pocket() -> void:
	var opts: Array=[]
	for id in data.loans: opts.append([TOOL[id]+("    在外" if id in data.ground else "    随身"),tool.bind(id)])
	if opts.is_empty(): opts.append(["去校门口",host.guide.track.bind("活字摊",RACK)])
	opts.append(["先收好",host.ui.dismiss])
	host.menu("alphabet_bag","从校门带来的活字","走到想摆的地方再选字。抛偏的东西能在弯兜里找回。\n还有 %d 件文具等着送。"%[3-data.sent.size()],opts,"公厨和学校都能用。返回活字摊换字。")

func tool(id: String) -> void:
	if busy(id):
		host.ui.dismiss()
		say("字牌还在忙。先结束这一手。")
		return
	var opts: Array=[]
	if id=="I": opts.append(["去撑小窗",prop_window])
	else:
		opts.append(["平放接物" if id=="O" else ("转向右边" if id=="L" else "摆放弯兜"),prepare.bind(id,0)])
		if id=="O": opts.append(["沿黄线滚圈",roll])
		if id=="L": opts.append(["转向左边",prepare.bind(id,1)])
	if id in data.ground:
		opts.append(["收回口袋",pack.bind(id)])
		opts.append(["看它的位置",host.guide.track.bind("活字 "+id,contact(id))])
	opts.append(["回到活字",pocket])
	host.menu("alphabet_use","摆一块字    /    "+id,TOOL[id]+"。\n试试把它带到不同的地方。",opts,"每件物品每段只用一次同一个字。",pocket)

func prop_window() -> void:
	if not close(SILL,2.9):
		host.guide.track("校门小窗",SILL)
		return
	_mount("I",SUPPORT,0)

func roll() -> void:
	if not close(SILL,8.4):
		host.guide.track("校门黄线",SILL+Vector3.BACK*5)
		return
	if not _mount("O",SILL+Vector3.BACK*6.0,1): return
	data.rolling=1.62
	data.open=0.0
	diary.save()
	say("让圆圈去碰窗边的搭扣。","ratchet")

func prepare(id: String,mode: int) -> void:
	host.ui.dismiss()
	if busy(id) or id not in data.loans: return
	choose=id
	orientation=mode
	host.locked=code
	aim=host.eye.floor_hit(host.cursor,0)
	say("六米内点地摆放，右键取消。","paper")

func _mount(id: String,p: Vector3,mode: int) -> bool:
	host.ui.dismiss()
	if busy(id) or id not in data.loans: return false
	data.ground[id]={"p":p,"mode":mode,"yaw":host.eye.yaw if id=="L" else 0.0}
	_refresh()
	diary.save()
	return true

func pack(id: String) -> void:
	host.ui.dismiss()
	if not busy(id): data.ground.erase(id)
	_refresh()
	diary.save()

func contact(id: String) -> Vector3:
	var base: Vector3=data.ground[id].p
	return base+Vector3.UP*Flight.RAIL_HEIGHT.get(id,1.64)

func frames() -> Dictionary:
	return data.ground

func _valid(p: Vector3) -> bool:
	if not p.is_finite() or host.feet.distance_to(p)>6.0 or not host.paths.walkable(p): return false
	if not host.focus.clear_line(host.feet+Vector3.UP*1.15,p+Vector3.UP*0.56): return false
	for id in data.ground:
		if choose!=id and data.ground[id].p.distance_to(p)<1.66: return false
	for person in host.people.all.values():
		if person.p.distance_to(p)<0.92: return false
	return host.feet.distance_to(p)>0.89 and not host.sites.crater.underground()

func keypress(k: int) -> bool:
	if choose!="":
		if k in [KEY_ESCAPE,KEY_Q]: cancelled()
		return k in [KEY_ESCAPE,KEY_E,KEY_G,KEY_R,KEY_F,KEY_SPACE,KEY_Q]
	if not shot.is_empty(): return k in [KEY_G,KEY_E,KEY_Q,KEY_SPACE,KEY_F]
	if k==KEY_Q and close(RACK,11) and host.locked=="":
		pocket()
		return true
	return false

func cancelled() -> void:
	if choose!="": choose=""; host.locked=""

func press_item() -> bool:
	if choose!="":
		aim=host.eye.floor_hit(host.cursor,0)
		if not _valid(aim): say("地面太远或有人，换个位置。","knock"); return true
		var id:=choose
		cancelled()
		if _mount(id,aim,orientation): say(TOOL[id]+"，摆好了。","ratchet")
		return true
	return not shot.is_empty() or host.item().has("net")

func _launch() -> Dictionary:
	var pt: Vector3=host.eye.floor_hit(host.cursor,1.42)
	if host.eye.visible_at(BASKET) and host.eye.screen(BASKET).distance_to(host.cursor)<83: pt=BASKET
	var trial: Dictionary=rule.launch(host.feet,pt,0)
	trial.frames=data.ground.duplicate(true)
	trial.school=true
	if is_open(): trial.window=BASKET
	return trial

func release_item(throwing: bool) -> void:
	if not holds("stationery") or host.item().has("net") or not shot.is_empty() or choose!="": return
	if not throwing:
		if close(BASKET,2.38) and is_open() and host.focus.clear_line(host.feet+Vector3.UP*1.42,BASKET):
			_received([])
		else: say("窗台旁能轻放，离得远就按住左键瞄。")
		return
	shot=_launch()
	host.locked=code
	_ball=0
	forecast={}
	host.gesture("throw",0.45)
	host.audio.play_cue("spring")

func _received(used: Array) -> void:
	var uid: String=host.item().uid
	if data.sent.size()>=data.uid.size() or data.sent.has(uid) or uid!=data.uid[data.sent.size()]: return
	var apply:=func():
		for item in used+["I" if data.ground.has("I") else "O"]:
			if item not in data.ate: data.ate.append(item)
		data.sent[uid]=diary.state.day
		host.drop()
		if data.sent.size()==3:
			data.photo=true
			diary.meet("r20","把文具送回小窗",1)
			diary.news("B010/glyph","这回谁也没迟到","吴响说，连个标点都到齐了。",3)
	if diary.confirm("","",[],apply)<0: say("存档没写好，文具还在手里。"); return
	say("三件都到了，窗台旁留了张合影。" if data.photo else "窗里接到了。    %d / 3"%data.sent.size(),"accept")

func again() -> void:
	host.ui.dismiss()
	if not data.photo: return
	data.sent={}
	data.photo=false
	data.ate=[]
	data.start=false
	data.left=75.0
	data.uid=[diary.identity("pencil"),diary.identity("chalk"),diary.identity("book")]
	diary.save()

func catch_at(id: String) -> void:
	if id not in data.ground or host.item().is_empty(): return
	host.item().net=id
	host.locked=""
	host.guide.track("字牌 "+id,contact(id))
	diary.save()
	say(id+" 接住了。走近按 E 取回，也可以按 R 收回。","accept")

func _fly(dt: float) -> void:
	_ball+=dt
	while _ball>=Flight.STEP and not shot.is_empty():
		_ball-=Flight.STEP
		if not is_open(): shot.erase("window")
		var result: Dictionary=rule.step(host.sites.delivery.data,shot,0.0)
		if result.is_empty(): continue
		var used: Array=shot.get("used",[])
		shot={}
		host.locked=""
		if result.hit==Flight.WINDOW and is_open(): _received(used)
		elif result.hit==Flight.NET: catch_at(result.letter)
		else: recall()

func recall() -> void:
	if not holds("stationery"): return
	host.drop()
	shot={}
	forecast={}
	host.locked=""
	say("文具已经回到小桌，换个角度再试。","paper")
	diary.save()

func on_shift(_day: bool) -> void:
	if not shot.is_empty(): recall()

func _refresh() -> void:
	for id in props:
		var part: Node3D=props[id]
		var on: bool=data.ground.has(id)
		part.visible=on
		rack.get_node("Letter"+id).visible=id not in data.loans
		if not on: continue
		var item: Dictionary=data.ground[id]
		part.position=item.p
		part.rotation.y=item.yaw
		if id=="L": part.get_node("Board").rotation.z=PI if item.mode==1 else 0.0
		elif id=="I": part.position.y=0.72
		elif id=="O":
			part.get_node("Web").visible=item.mode==0
			part.get_node("Board").rotation.z=PI/2 if item.mode==1 else 0.0
			part.get_node("Board").position.y=0.86 if item.mode==1 else Flight.RAIL_HEIGHT.O
			part.get_node("Board").rotation.x=-(6.0-item.p.z+SILL.z)/0.86 if item.mode==1 else 0.0
	get_node("Portrait").visible=data.photo

func tick(dt: float) -> void:
	_clock+=dt
	if dt==0: _refresh()
	if not shot.is_empty(): _fly(dt)
	if data.rolling>0:
		data.rolling=maxf(0,data.rolling-dt)
		var pos: Vector3=SILL+Vector3.BACK*(0.72+5.28*data.rolling/1.62)
		data.ground.O.p=pos
		props.O.position=pos
		props.O.get_node("Board").rotation.x=-(6.0-pos.z+SILL.z)/0.86
		if data.rolling<=0 and pos.distance_to(SILL+Vector3.BACK*0.72)<0.05:
			data.open=21.0
			host.audio.play_cue("ratchet")
	data.open=maxf(0,data.open-dt)
	var target_angle: float=-1.79 if data.ground.has("I") or data.open>0 else 0.0
	hinge.rotation.x=target_angle if dt==0 else move_toward(hinge.rotation.x,target_angle,dt*6.7)
	if data.start and not data.photo and data.left>0 and close(RACK,15):
		data.left=maxf(0,data.left-dt)
		if data.left<=0:
			say("铃收好了，慢慢送，不用赶。","schoolbell")
			_bell_at=_clock
	if not close(RACK,39) and not holds("stationery") and choose=="" and dt>0: return
	bell.rotation.z=0.29*sin(22*_clock) if _clock-_bell_at<1.05 else 0
	get_node("Portrait").visible=data.photo
	for i in 3:
		var piece: Node3D=serials[i]
		if data.sent.has(data.uid[i]):
			piece.position=BASKET+Vector3((i-1)*0.62,0.23,0)
		elif holds("stationery") and host.item().index==i:
			piece.position=shot.p if not shot.is_empty() else host.sites.people.visitor.socket("serve").global_position+Vector3.UP*0.21
			if host.item().has("net"): piece.position=contact(host.item().net)+Vector3.UP*0.07
		else: piece.position=DESK+Vector3((i-1)*0.43,1.04,-0.17+0.15*i)
		piece.rotation.y=-0.44 if i==0 else 0.17
	for i in pictures.size():
		var id: String=TOOL.keys()[i]
		pictures[i].rotation.z=sin(_clock*2+i)*0.11 if data.ate.has(id) else 0.0
	if choose!="":
		aim=host.eye.floor_hit(host.cursor,0)
		_clear=_valid(aim)
		host.hud.hint="按左键摆 "+choose+"    右键取消" if _clear else "移到六米内的空地"
	elif holds("stationery"):
		var ready: bool=host.press.aiming() and shot.is_empty() and not host.item().has("net")
		forecast=rule.preview(host.sites.delivery.data,_launch()) if ready else {}
		host.hud.hint=("去字牌取文具" if host.item().has("net") else ("黄线朝小窗    按住瞄准，松开送出" if is_open() else "小窗关着    用直板或滚圈试试"))
	elif close(RACK,8) and not data.photo and host.hud.hint=="":
		host.hud.hint="校门小窗    %d / 3    %s"%[data.sent.size(),"Q 摆活字" if not data.loans.is_empty() else "找木牌借两块字"]
		if data.start and data.left>0: host.hud.hint+="    铃响前 %d 秒"%ceili(data.left)

func overlay(h) -> void:
	if choose!="" and aim.is_finite() and host.eye.visible_at(aim):
		var center: Vector2=host.eye.screen(aim)
		h.draw_circle(center,21,h.Yellow if _clear else h.Red,false,2.8)
		h.print_at(center+Vector2(0,7),choose,19,h.Cream,true)
	elif holds("stationery") and host.press.aiming() and not forecast.is_empty():
		host.sites.delivery.draw_forecast(h,forecast)
		if host.eye.visible_at(forecast.p):
			var pos: Vector2=host.eye.screen(forecast.p)
			var ready: bool=forecast.hit in [Flight.WINDOW,Flight.NET]
			var msg: String="小窗接到" if forecast.hit==Flight.WINDOW else (str(forecast.letter)+" 接到" if ready else "落在窗外")
			h.draw_circle(pos,10,h.Green if ready else h.Red)
			h.patch(pos+Vector2(-48,13),Vector2(96,29),h.Green if ready else h.Red)
			h.print_at(pos+Vector2(0,34),msg,16,h.Cream,true)
