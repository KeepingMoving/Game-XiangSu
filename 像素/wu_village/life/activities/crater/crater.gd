extends "../site.gd"
## B052，老槐庄原有坑心 (55,58)。只在收到送达事实之后提交收据。
const Soil = preload("soil.gd")
const Relay = preload("relay.gd")
const Ground = preload("ground.gd")
const Place = preload("stations.gd")
const Workshop = preload("workshop.gd")
const Rig = preload("transport.gd")
const Digging = preload("digging.gd")
const METHOD := {"vine":"藤梯","lift":"绞盘","leaf":"荷叶","carry":"栈道","toss":"抛接"}
var view := Workshop.new()
var relay := Relay.new()
var ground := Ground.new()
var soil: Soil
var rig: Rig
var digger: Digging
var elapsed := 0.0
var mole_pos := Place.FORK
var scent := {}
const Water=preload("irrigation.gd")
var row=preload("row.gd").new()
var _in_pit := false

func initial() -> Dictionary:
	var d := relay.initial(diary.identity("E15"))
	d.merge({"cloth":false,"wet":[false,false,false],"water":[false,false,false],"open":[false,false,false],
		"vines":[0,0,0],"latched":[false,false,false],"vent":false,"tunnel":false,"fork":0,
		"routes":{},"method":"","seen":false,"active":false,"platform":3,"transit":"",
		"wide":-1,"saved":false,"attempts":0,"chain":[],"phase":0.0})
	return d

func build() -> void:
	soil=Soil.new(diary)
	soil.refresh(host.feet)
	add_child(ground)
	ground.setup(host.street,soil)
	Water.open_beds(data)
	add_child(row)
	row.setup(self)
	rig=Rig.new(self)
	add_child(view)
	view.setup(host)
	digger=Digging.new(self)
	elapsed=data.phase
	if data.transit in ["vine","rescue"]:
		host.player.position=Place.deck(data.platform)
		host.controls.velocity_y=0.0
	if data.transit not in ["","aim"] or data.at=="hand" and not relay.original(data,host.item()):
		_return_to_net()
	elif data.at!="hand" and relay.original(data,host.item()):
		host.drop()
	data.transit=""
	if data.fork!=0: mole_pos=Place.FORK+Vector3(data.fork*0.53,0,0.15)
	_in_pit=active_here()
	if not _in_pit:
		_free_cat()
		if _carrying() or holds("yam"): recall()
	tick(0.0)

func active_here() -> bool:
	return close(Vector3(55,-7.5,58),13.5)

func underground() -> bool:
	return host.feet.y< -0.12 and Soil.patch(Soil.cell(host.feet))!=""

func _intro() -> void:
	if data.active: return
	data.active=true
	say("坑底电台：今天有烤红薯！跟着黄箭头，过平台到东头再下坡。","ratchet",5.8)

func spots() -> void:
	if rig.mode!="": return
	digger.spots()
	row.spots()
	if data.tunnel:
		spot("pit_back","从地道回坑口",Place.REAR+Vector3.UP,0.63)
		spot("pit_tunnel","钻到宗祠后院",Vector3(51.07,1.0,58.06),0.63)
	if not active_here(): return
	var empty: bool = host.item().is_empty()
	var carrying := _carrying()
	if data.done:
		spot("again_pit","长按重试检修",Place.net_side(3),0.6,"试试别的运法。检修费和猫爪铲只发一次。")
		if data.vent: spot("pit_vent","借风上浮",Place.FLUE+Vector3.UP*0.85,0.5)
	elif empty and data.at in ["net","rack"]:
		var verb := "取出原件" if data.cool else ("长按包湿巾" if data.cloth else "拿烫手的原件")
		var anchor := Place.shelf(data.safe)
		if data.at=="net": anchor=Place.net_side(data.safe)
		spot("cell",verb,anchor,0.54,"热纹要用湿巾包住，凉了会亮绿叶。",0.31)
	if not data.cool and not data.done:
		for j in 2:
			var title := "长按给原件包湿巾" if carrying else ("再蘸湿巾" if data.cloth else "取湿巾")
			spot("cloth"+str(j*3),title,Place.CLOTH[j]+Vector3.UP*0.94,0.52,"有湿巾后对准原件，按 E 一秒二。")
	if carrying:
		spot("rim","放入检修筐",Relay.mouth(3,elapsed)+Vector3.BACK*0.59,0.63,"只收这台收音机里取出的凉件。",0.58)
		for i in range(data.high+1,3):
			spot("stow"+str(i),"寄存在网兜",Place.net_side(i),0.52,"存好才能换一手。",0.27)
	if empty:
		spot("passenger","叫大爷端我出坑",Place.TROLLEY+Vector3.UP*0.84,0.63,"顺风篮只带人。")
	for i in 3:
		if carrying and i>=data.high:
			spot("leaf"+str(i),"压跷板，瞄上一层",Place.board(i),0.46,"荷叶只弹一次，鼠标控制落点。",0.2)
		if not data.latched[i]:
			spot("latch"+str(i),"解开绞盘侧闩",Place.wheel(i),0.46,"从栈道也能开。")
		elif carrying and i>=data.high:
			spot("hook"+str(i),"挂索篮",Place.wheel(i),0.51,"按住 E 收绳，快到横梁时松手。")
		if data.vines[i]==5:
			spot("vine"+str(i),"沿藤梯上爬",Place.bed(i)+Vector3.UP*1.03,0.53,"腾一只手也能爬。")
		elif not data.wet[i]:
			var label := "引雨龙浇藤" if _rain() else "用水斗舀水"
			if not data.water[i]: spot("bucket"+str(i),label,Place.bucket(i)+Vector3.UP*0.65,0.38)
			spot("ditch"+str(i),"转动工字槽",Place.bed(i)+Vector3(0,0.46,0.56),0.43,"槽口朝向苗床，水才流得过去。")
	if data.tunnel or not scent.is_empty(): return
	if empty:
		spot("bait","取一根引路薯",Place.PRACTICE+Vector3.UP*0.79,0.41,"没有薯就用筐底的练习薯。")
	if holds("yam"):
		for side in [-1,1]:
			spot("scent"+str(side),"把薯抛到"+("左槽" if side<0 else "右槽"),Place.groove(side),0.45,"看松土球走到岔口，再换一边。")

func use(id: String,hold: bool) -> void:
	if rig.mode!="": return
	if id in ["sprinkle","roll_root"]:
		row.use(id)
		return
	if id.begins_with("spade"):
		equip("破铁锹")
		return
	var i := int(id.right(1)) if id.right(1).is_valid_int() else -1
	match id:
		"cell": _pick(hold)
		"cloth0","cloth3":
			if holds("E15"):
				if hold: _cool()
			else:
				data.cloth=true
				say("湿巾给你。对着原件按住 E 一秒二，再松开。","water")
		"again_pit":
			if hold and data.done and host.item().is_empty(): _again()
		"rim": _place(3)
		"stow1","stow2": _place(i)
		"leaf0","leaf1","leaf2":
			if _carrying(): rig.start("aim",i)
		"latch0","latch1","latch2":
			data.latched[i]=true
			say("侧闩解开了。带着原件来挂钩。","ratchet")
		"hook0","hook1","hook2":
			if _carrying() and data.latched[i]: rig.start("lift",i)
		"bucket0","bucket1","bucket2":
			data.water[i]=true
			_flow(i)
		"ditch0","ditch1","ditch2":
			data.open[i]=not data.open[i]
			_flow(i)
		"vine0","vine1","vine2":
			if data.vines[i]==5: rig.start("vine",i)
		"passenger":
			if host.item().is_empty(): rig.start("rescue",0)
		"bait": _bait()
		"scent-1","scent1": _lure(-1 if id=="scent-1" else 1)
		"pit_tunnel","pit_back":
			if data.tunnel and host.item().is_empty():
				host.move_to(Place.REAR+Vector3.BACK*1.34 if id=="pit_tunnel" else Place.deck(3))
				say("松土球把后院和坑口挖通了。","step")
		"pit_vent":
			if data.vent: host.controls.velocity_y=8.0
	diary.save()

func _carrying() -> bool:
	return data.at=="hand" and relay.original(data,host.item())

func _new_hand() -> void:
	if data.get("hand_id","")!="": return
	data.hand_id=diary.identity("E15")
	data.first_day=diary.state.day

func _pick(hold: bool) -> void:
	if data.done or not host.item().is_empty() or data.at not in ["net","rack"]: return
	if data.cloth and not data.cool:
		if not hold: return
		_cool()
	var title := "失物 · 冷原件" if data.cool else "失物 · 热原件"
	if not take("E15",title,data.uid,{"heavy":true,"light":true,"cool":data.cool,"route":"carry"}): return
	if not relay.pick(data,host.item()):
		host.drop()
		return
	_new_hand()
	host.gesture("hold",0.39)
	cat_here(data.safe)
	say("热乎着！拿到井边，对湿巾长按 E。" if not data.cool else "已经凉了。背着走，或试试藤梯、荷叶和绞盘。","cat" if not data.cool else "accept")

func _cool(source:="包上湿巾") -> void:
	if data.cool: return
	_new_hand()
	data.cold_reason=source
	data.cold_day=diary.state.day
	data.cloth=false
	relay.cool(data)
	if _carrying():
		host.item().title="失物 · 冷原件"
		host.item().cool=true
	say("热纹变成绿叶了，送到坑口检修筐吧。","water")

func _place(i: int) -> void:
	if not _carrying():
		say("检修筐只认收音机里的那一件。","knock")
		return
	var at := Relay.mouth(i,elapsed)
	var hand: Vector3=host.feet+Vector3.UP*1.2
	if hand.distance_to(at)>2.48 or not host.focus.clear_line(hand,at):
		say("再靠近一些，把原件放稳。","knock")
		return
	host.gesture("serve",0.34)
	arrive(i,host.item().get("route","carry"),at,elapsed)

func widen() -> bool:
	if not diary.state.owned.has("T03") or not active_here(): return false
	var nearest := -1
	var distance := 4.0
	for i in range(1,4):
		var gap: float=host.feet.distance_to(Relay.mouth(i,elapsed))
		if gap<distance:
			distance=gap
			nearest=i
	if nearest<0: return false
	host.sites.delivery.data.wide=-1
	data.wide=nearest
	return true

func radius(i: int) -> float:
	return Relay.RADIUS+(0.32 if data.wide==i else 0.0)

func arrive(i: int,method: String,p: Vector3,when: float,rescued:=false) -> void:
	if not _carrying() or i<1 or i>3 or i<data.high or (i==data.high and i<3): return
	var mouth := Relay.mouth(i,when)
	if absf(p.y-mouth.y)>0.03 or Vector2(p.x-mouth.x,p.z-mouth.z).length()>radius(i)+0.0001:
		miss()
		return
	var next := {}
	for key in ["at","cool","uid","safe","high","route","done","chain","saved"]:
		next[key]=data[key]
	next=next.duplicate(true)
	var completed: bool=relay.receive(next,host.item(),i,method)
	next.transit=""
	next.saved=next.saved or rescued
	next.chain.append({"uid":data.uid,"method":method,"day":diary.state.day,"from":data.safe,"to":i,"cool":data.cool,"rescued":rescued})
	rig.release()
	if not completed:
		data.merge(next,true)
		host.drop()
		diary.save()
		say("筐张开散热了。原件搁在旁边的架子上，湿巾就在左手边。" if i==3 else "落进第 %d 层。沿栈道上来，按 E 再取件。"%i,"accept")
		return
	var choices := PackedStringArray()
	for step in next.route:
		if METHOD[step] not in choices: choices.append(METHOD[step])
	var how := "、".join(choices)
	var first_day: int=data.get("first_day",next.chain[0].day)
	var proof:=Trail.start(data.get("hand_id","E15/"+data.uid),data.uid,"坑底原件",first_day)
	var cool_logged:=false
	for stage in next.chain:
		if stage.uid!=data.uid: return
		if stage.cool and not cool_logged:
			Trail.link(proof,data.get("cold_reason","绿温标亮起"),"我",maxi(first_day,data.get("cold_day",stage.day)))
			cool_logged=true
		var moved: String=METHOD[stage.method]
		var useful: Dictionary={"act":moved,"saved":stage.get("rescued",false)}
		if stage.method in ["vine","leaf"]: useful.reaction=stage.method
		var dest: String="第 %d 层"%stage.to if stage.to<3 else ("坑沿" if stage.cool else "散热架")
		if useful.saved: Trail.link(proof,"阿柚救回","阿柚",stage.day,{"saved":true,"partner":"G01"})
		Trail.link(proof,moved+"到"+dest,"我",stage.day,useful)
	if not Trail.seal(proof,data.uid,"检修入筐",diary.state.day): return
	var first: bool = not diary.state.receipts.has("event/E15")
	var commit := func():
		data.merge(next,true)
		data.method=how
		data.routes[how]=true
		data.vent=true
		if first: diary.state.owned["猫爪铲"]=1
		host.drop()
	if mark("E15","吴大爷问，几成熟的电池","靠"+how+"送回原件。检修筐说，晾凉了才好收。",[],how,commit,[proof],"通风口"):
		if first: say("检修收好了！猫爪铲放进了口袋。    +%d 工分"%diary.state.receipts["event/E15"].gain,"",5.0)
		_free_cat()

func _again() -> void:
	data.merge(relay.initial(data.uid),true)
	data.saved=false
	data.hand_id=""
	data.erase("first_day")
	data.erase("cold_reason")
	data.erase("cold_day")
	data.chain=[]
	data.cloth=false
	data.attempts+=1
	data.active=true
	say("同一件又烫了。原件回了坑底，这次换条路吧。","paper")

func _rain() -> bool:
	return diary.state.world.get("fishing",{}).get("kept",{}).get("雨龙",0)>0

func _flow(i: int) -> void:
	host.gesture("water",0.45)
	if data.water[i] and data.open[i]:
		Water.flow(data,i)
		if i==0: _cool("引水降温")
		say("水到了，五个芽节正顺着竹架长上去。","water")
	else: say("水斗还空着，先来一勺。" if not data.water[i] else "转动工字木条，接通水沟。","ratchet")

func _bait() -> void:
	if not host.item().is_empty(): return
	var bag: Dictionary=diary.state.bag
	var kind := "任务薯" if bag.get("任务薯",0)>0 else ("巨型红薯" if bag.get("巨型红薯",0)>0 else "练习薯")
	if take("yam",kind,"",{"kind":kind}): say("瞄着浅槽点一下。地龙只跟着最近的一根走。","step")

func _lure(side: int) -> void:
	if not holds("yam") or data.tunnel or not scent.is_empty(): return
	var target := Place.groove(side)
	if host.feet.distance_to(target)>4.3 or not host.focus.clear_line(host.feet+Vector3.UP,target):
		say("浅槽太远了，往前两步。")
		return
	var start: Vector3=host.feet+Vector3.UP*1.15
	scent={"p":start,"at":start,"to":target+Vector3.UP*0.22,"side":side,"ttl":0.0,"travel":0.0}
	host.gesture("throw",0.51)

func _sniff(dt: float) -> void:
	if scent.is_empty(): return
	scent.ttl+=dt
	if scent.ttl<0.42:
		var f: float=scent.ttl/0.42
		scent.at=scent.p.lerp(scent.to,f)+Vector3.UP*0.64*sin(f*PI)
		return
	if holds("yam"):
		var kind: String=host.item().kind
		if kind!="练习薯": diary.state.bag[kind]=maxi(0,diary.state.bag.get(kind,0)-1)
		host.drop()
		scent.at=scent.to
		host.audio.play_cue("drop")
	var dest: Vector3=Place.FORK+Vector3(0.53*scent.side,0,0.15)
	var step := minf(1.31*dt,10-scent.travel)
	var before := mole_pos
	mole_pos=mole_pos.move_toward(dest,step)
	scent.travel+=mole_pos.distance_to(before)
	if mole_pos.distance_to(dest)>0.01 and scent.travel<10: return
	if data.fork==-scent.side:
		data.tunnel=true
		data.latched.fill(true)
		say("两个洞通了！三只摇柄都能用，坑沿也多了一条宗祠近道。","ratchet")
	else:
		data.fork=scent.side
		say("松土球停在岔口。再来一根，引它去另一边。","step")
	scent.clear()
	diary.save()

func cat_here(i: int) -> void:
	var sq: Dictionary=host.sites.square.data
	if sq.cat_home not in ["nest","kitchen","crater"] or host.sites.delivery.state in ["cat","air"]: return
	sq.cat_home="crater"
	sq.cat_at=Place.CLOTH[1]+Vector3.LEFT*0.73 if i==3 else Place.deck(i)+Vector3.RIGHT*0.73

func _free_cat() -> void:
	var sq: Dictionary=host.sites.square.data
	if sq.cat_home=="crater": sq.cat_home="nest"

func watch() -> void:
	if not data.seen:
		data.seen=true
		diary.news("watch_pit","大爷连人带薯端上来","人回地面，收音机还在底下报菜名。",0)
		diary.save()
	say("大爷问，烤红薯吃了没有？原件还在原处。","bird")

func _return_to_net() -> void:
	if relay.original(data,host.item()): host.drop()
	relay.recall(data)
	data.transit=""

func miss() -> void:
	rig.release()
	_return_to_net()
	diary.save()
	say("差了一点。原件回到上一个接稳的地方了。","drop")

func recall() -> void:
	if rig.mode!="": rig.release()
	if _carrying(): _return_to_net()
	elif holds("spade"): digger.stow()
	elif holds("yam"):
		scent.clear()
		host.drop()
	else: return
	diary.save()
	say("收好了。已到的层数照旧。","step")

func recover() -> void:
	if rig.mode!="": rig.release()
	if _carrying(): _return_to_net()
	digger.cancel()
	var point := Place.deck(data.platform)
	match Soil.patch(Soil.cell(host.feet)):
		"slope": point=Vector3(34,0,32)
		"shoal": point=Vector3(-43,0,48)
	host.move_to(point)
	host.controls.velocity_y=0.0
	diary.save()
	say("回到最近站稳的平台。","step")

func release_item(throwing: bool) -> void:
	if not active_here() and (_carrying() or holds("yam")):
		recall()
		return
	if rig.mode in ["aim","cat"]:
		rig.fire()
		return
	if rig.mode!="": return
	if _carrying():
		if throwing:
			rig.toss()
			return
		var level := clampi(roundi((host.feet.y+15.0)/5),0,3)
		if level>data.high or level==3: _place(level)
		else: recall()
	elif holds("yam"):
		var left: float=host.cursor.distance_to(host.eye.screen(Place.groove(-1)))
		var right: float=host.cursor.distance_to(host.eye.screen(Place.groove(1)))
		if minf(left,right)>88: say("对着左槽或右槽再丢。","knock")
		else: _lure(-1 if left<right else 1)

func press_item() -> bool:
	if holds("spade"): return digger.strike()
	return rig.mode in ["roll","air","lift","pass","rescue","vine"] or not scent.is_empty()

func tap_right() -> bool:
	if not holds("spade"): return false
	if not digger.fill(): say("这里不能填。对准挖过的空地再试。","knock")
	return true

func keypress(k: int) -> bool:
	if rig.mode!="": return rig.keypress(k)
	if k==KEY_G and host.locked=="":
		var tool: String=diary.state.prefs.get("quick","")
		if tool in Soil.TOOLS and tool!="A06" and diary.state.owned.has(tool):
			if not equip(tool): say("先把手上的东西放下。")
			else: diary.save()
			return true
	if k==KEY_ESCAPE and holds("spade"):
		digger.stow()
		return true
	return false

func cancelled() -> void:
	digger.cancel()
	if rig.mode in ["aim","cat"]: rig.keypress(KEY_ESCAPE)

func on_shift(_new_day: bool) -> void:
	if rig.mode!="": recover()
	if not scent.is_empty():
		scent.clear()
		if holds("yam"): host.drop()
	digger.cancel()
	digger.refresh()

func leaving() -> void:
	if rig.mode!="": recover()
	digger.cancel()
	_free_cat()

func equip(tool: String) -> bool:
	return digger.equip(tool)

func plate_at() -> Vector3:
	return Place.board(rig.stage)-Vector3.UP*0.63 if rig.mode=="aim" else Vector3.INF

func can_impact(pos: Vector3) -> bool:
	return _plate(pos)>=0 or digger.can_impact(pos)

func surface_at(pos: Vector3) -> float:
	var level := _plate(pos)
	return Relay.floor_y(level) if level>=0 else digger.surface_at(pos)

func _plate(pos: Vector3) -> int:
	for i in 3:
		if pos.distance_squared_to(Place.board(i)-Vector3.UP*0.63)<0.88: return i
	return -1

func impact(pos: Vector3,drop: float=2.0) -> void:
	var level := _plate(pos)
	if level>=0:
		if rig.mode=="aim" and rig.stage==level: rig.fire()
		return
	if is_finite(drop) and drop>=2.0: digger.impact(pos)

func motion(v: Vector3,dt: float) -> Vector3:
	return rig.motion(v,dt)

func tick(dt: float) -> void:
	digger.tick(dt)
	row.tick(dt)
	if Water.tick(data,dt) and active_here(): host.audio.play_cue("water")
	var here := active_here()
	if not here and _in_pit:
		_free_cat()
		if rig.mode!="" or _carrying() or holds("yam"): recall()
		scent.clear()
	_in_pit=here
	if here:
		if close(Place.RING,3.08): _intro()
		elapsed=fmod(elapsed+dt,100.0*TAU)
		data.phase=elapsed
		var reached := Place.dry_spot(host.feet)
		if reached>=0 and host.player.is_on_floor(): data.platform=reached
		_sniff(dt)
		if _carrying(): host.hud.hint="原件已凉    E 交接    R 收回" if data.cool else "热原件    对湿巾长按 E"
		rig.update(dt)
	if host.feet.y< -16.4 or host.feet.y< -3.0 and not underground():
		host.move_to(host.player.last_safe)
		host.controls.velocity_y=0.0
	view.sync(self)

func overlay(hud) -> void:
	rig.overlay(hud)
	digger.overlay(hud)
