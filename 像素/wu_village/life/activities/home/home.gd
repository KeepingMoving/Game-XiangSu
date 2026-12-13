extends "../site.gd"
## B008 决定这一桌谁到了，哪些动作真实改变了局面。开席本身只留下记忆。
const Visit = preload("visit.gd")
const Guests = preload("guests.gd")
const Prep = preload("prep.gd")
const View = preload("meal_view.gd")
const Book = preload("book.gd")
const TABLE := View.TABLE
const DOOR := Vector3(-17.75,1.29,8.59)
const WARM := View.HEAT+Vector3.UP*0.27
const ROLL := Vector3(-11.19,0.02,10.65)
var relay
var gifts
var visit: Visit
var seats: Guests
var extras := preload("extras.gd").new()
var prep: Prep
var book: Book
var view := View.new()
var landings := {}
var step_time := 0.0
var _near := false
var movable := {}
var hanging: Node3D
const FOLD := "folding:1"
const SMALL_BENCH := Vector3(-11.13,0,12.01)

func build() -> void:
	visit = Visit.new(diary)
	relay = preload("relay.gd").new(self)
	prep = Prep.new(data)
	add_child(view)
	data.merge({"eave":false,"hung":false,"together":false})
	hanging=Model.root(self,Vector3(-17.18,1.14,7.9),"HangingBowl")
	Model.dish(hanging,Vector3.ZERO,0.42,0.24,0.35,"468598")
	Model.hoop(hanging,Vector3.UP*0.18,0.41,0.066,"ffebcc")
	for side in [-1,1]:
		Model.span(hanging,Vector3(side*0.38,0.16,0),Vector3(0,0.75,0),0.043,"d4b075")
	data.get_or_add("borrowed", {FOLD:SMALL_BENCH})
	movable[FOLD]=view.Props.seat(self,data.borrowed[FOLD])
	movable[FOLD].visible = host.sites.skills.talent.data.bundle.get("uid","")!=FOLD
	seats = Guests.new(self)
	book = Book.new(self)
	add_child(extras)
	extras.prepare(self)
	gifts=preload("gifts.gd").new(self)
	if not visit.data.dinner: seats.close()
	view.tick(self,0)
	_near = true
	tick(0.0)

func present() -> Array:
	return seats.assigned.keys()

func prepare_frame() -> void:
	seats.restore_pose()

func tea() -> void:
	host.ui.dismiss()
	var gain: int = diary.confirm("tea","welcome",[],func(): pass)
	if gain<0: say("茶先放这儿。进度还没存好。"); return
	host.gesture("tea",1.22)
	say("新客茶    +1 工分" if gain>0 else "茶还温着，吴婶把你那份盖好了。","water")

func sleep() -> void:
	host.ui.dismiss()
	host.controls.clear()
	var day: int = diary.state.day
	if diary.advance(diary.DAY-diary.state.elapsed): host._shift(day)
	else: say("没能存下来，先不换天。")

func on_shift(next_day: bool) -> void:
	relay.stop()
	prep.clear()
	if not next_day or visit.data.since==diary.state.day: return
	if extras.data.catch_id==host.sites.pond.uncle.LABEL and host.sites.pond.line.data.kept.get(extras.data.catch_id,0)<=0:
		extras.data.catch_id=""
	seats.close()
	visit.defer(data.wait)
	visit.dawn()
	extras.dawn()
	data.eave = diary.state.receipts.has("event/E13")
	data.played.clear()
	data.wait.clear()
	prep.reset()
	gifts.reset()
	for id in visit.data.keeps:
		if visit.data.earned[id]==diary.state.day-1:
			diary.news("back"+id,Catalog.PARTIES[id]+"的回礼",Visit.RESULTS[int(id.right(1))-1]+"。",2)
	landings.clear()
	view.tick(self,0.0)

func reserve(id: String) -> void:
	if visit.data.dinner: host.ui.dismiss(); say("先收桌，客人下回再来。"); return
	if id in visit.data.invited: visit.data.invited.erase(id)
	elif not visit.invite(id): host.ui.dismiss(); say("座儿不够了。先多帮几个忙，或腾个座。"); return
	diary.save()
	book.table()

func borrow(id: String) -> void:
	if not data.wait.is_empty():
		choose()
		return
	if id!="duet" and id not in Visit.FREE: return
	var before: String="duet" if data.together else data.kit
	var required: Array=[] if before==id else (["box","leaf"] if id=="duet" else [id])
	var occupied: Array=visit.data.placed.filter(func(x): return not x in Visit.FREE)
	if required.size()+occupied.size()>visit.capacity() or (required.size()>1 and visit.slots()<2):
		host.ui.dismiss()
		say("双份宴得有两个主客位和两个空位。" if required.size()>1 else "院里满了，收一件再借。")
		return
	relay.stop()
	visit.data.placed=occupied+required
	data.together=required.size()==2
	gifts.reset()
	data.kit="" if required.is_empty() else required.front()
	prep.reset()
	landings.clear()
	view.tick(self,0.0)
	diary.save()
	host.ui.dismiss()
	if data.together: say("暖箱和檐碗都来了。请阿柚和笑禾，先铺暖箱。","paper",6.4)
	elif data.kit!="": say(Prep.CLUES[prep.index()],"paper",6.4)
	else: say("这套用完了，已经还给吴婶。")

func ring() -> void:
	if not data.wait.is_empty():
		choose()
		return
	host.ui.dismiss()
	if visit.data.dinner:
		seats.close()
		visit.data.dinner=false
		prep.clear()
		landings.clear()
		say("喝过最后一口茶，客人各回各家。","paper")
	else:
		visit.open()
		relay.stop()
		if data.together:
			data.kit="box"
			prep.reset()
			data.played.erase("H04")
		if data.kit=="leaf":
			data.date=""
			data.given=false
			data.passed={}
		if data.kit=="potato":
			data.turned=[false,false,false]
			data.burnt=false
			data.roast=0.0
		data.work=0
		data.played.erase(prep.story())
		data.wait.clear()
		prep.clear()
		var info := "今天就吃一碗热饭。" if visit.data.invited.is_empty() else "客人往这边来了。"
		if data.kit!="": info+="  借来的东西摆在桌边了。"
		say(info,"ratchet",6.0)
		host.gesture("tea",1.1)
	diary.save()

func keypress(k: int) -> bool:
	if relay.state!="":
		if k==KEY_SPACE: relay.catch_once()
		if k==KEY_ESCAPE: relay.stop()
		return k in [KEY_ESCAPE,KEY_SPACE,KEY_E,KEY_G,KEY_F,KEY_Q]
	if k==KEY_Q and close(TABLE,8.5) and host.locked=="" and host.item().is_empty():
		book.borrow()
		return true
	return false

func recall() -> void:
	relay.stop()

func overlay(h) -> void:
	relay.draw(h)

func release_item(_throwing: bool) -> void:
	relay.release()

func lend() -> Dictionary:
	for uid in movable:
		var bench: Node3D=movable[uid]
		if not bench.visible or bench.position.distance_to(host.feet)>4: continue
		if host.feet.distance_to(bench.position)<0.66 or host.controls.driving: continue
		if not host.focus.clear_line(host.feet+Vector3.UP,bench.position+Vector3.UP*0.45): continue
		bench.hide()
		return {"uid":uid,"title":"借住屋折凳"}
	return {}

func unpack(item: Dictionary,at: Vector3) -> bool:
	if item.get("uid","") not in movable or at.distance_to(TABLE)<1.02: return false
	if not host.focus.clear_line(host.feet+Vector3.UP,at+Vector3.UP*0.48): return false
	data.borrowed[item.uid] = at
	movable[item.uid].position = at
	movable[item.uid].show()
	return true

func decorate(id: String) -> void:
	extras.place(id)

func use_catch(label: String) -> void:
	extras.use_catch(label)

func spots() -> void:
	seats.gather_spots()
	if movable[FOLD].visible: spot("fold","坐折凳",movable[FOLD].position+Vector3.UP*0.49,0.4,"蛇皮袋装得下这张折凳，能带去别处。")
	if not close(TABLE,14.0): return
	extras.spots()
	if hanging.visible:
		spot("hang_bowl","放下檐碗" if data.hung else "把碗挂上屋檐",hanging.position-Vector3.UP*(0.36 if data.hung else 0.0),0.54,"公厨送来的回礼。挂在檐下，正好接枣。")
	spot("supper","留座与开饭" if not visit.data.dinner else "饭桌与送客",TABLE+Vector3(0.37,1.12,0.04),0.61,"留座册里记着想来的人。",0.12)
	spot("home_tea","喝一杯茶",TABLE+Vector3(-0.23,1.11,0.29),0.26,"和公厨同一壶。",0.28)
	spot("front_door","歇脚或过夜",DOOR,0.73,"去下一段，或直接睡到早晨。")
	for id in present():
		var p: Vector3 = seats.guest[id].global_position if id in seats.guest else host.people.all[int(id.substr(1))].p
		if not id.begins_with("r"):
			var height: float=1.05 if id in ["G07","G08"] else 0.6
			spot("table_"+id,"问问"+seats.title(id),p+Vector3.UP*height,0.46,"它在看什么？",-0.06)
	gifts.spots()
	match data.kit:
		"box":
			spot("warmth","转向阳帘",View.HEAT+Vector3(0.83,1.24,0.55),0.42,"看暖光落在箱口还是箱底。",0.17)
			spot("gap","合上小板" if data.gap else "留条尾巴缝",View.HEAT+Vector3(0,0.33,0.58),0.45,"盖板压到尾巴了。",0.21)
		"potato":
			spot("bathe","挪水盆",view.basin.position+Vector3.UP*0.61,0.71,"让火山兽打个慢些的喷嚏。")
			for i in 3:
				spot("spud%d"%i,"翻第 %d 根薯"%(i+1),view.potato[i].global_position,0.28,"熟的一面是金色。",0.1)
			if data.burnt: spot("new_batch","换三根新薯",View.HEAT+Vector3(0,0.32,0.56),0.43,"把炉火调小。",0.3)
		"cloth":
			spot("reel","转动竹筛",View.LENS,0.63,"一面光，一面球，还有满天星。",0.13)
			spot("drape","拉一道布帘",Vector3(-10.31,1.36,11.47),0.56,"别让光照到水母。")
		"leaf":
			spot("lily","挪荷叶",view.leaf.position+Vector3.UP*0.23,0.77,"枣子偏了，空格能喊阿柚。")
			if not data.given: spot("jujube","把枣拨下桌",View.START,0.43,"先弹再接。")
		"door":
			spot("wall_space","挪墙上车位",View.DOORS[1]+Vector3(0,1.67,-0.23),0.77,"车不能堵住门。")
			for i in 3:
				spot("ding%d"%i,"敲%d点铃"%[3,1,2][i],View.DOORS[i]+Vector3(0,0.99,-0.24),0.43,"从少到多。",0.15)
		"bell":
			spot("push_board","挪影压板",View.LIP,0.64,"压平脚下，风才吹得动。")
			spot("side_path","挪墙边凳",view.edge.position+Vector3.UP*0.56,0.48,"给缺牙留一步。")
			spot("ring_bags","敲行李铃",View.KNOT,0.54,"三个人，一条路。")

func use(id: String,_hold: bool) -> void:
	if id.begins_with("use_D"): extras.act(id.trim_prefix("use_")); return
	if id=="net_catch": extras.use_catch(extras.data.catch_id); return
	if id.begins_with("chat_"): seats.greet(id.trim_prefix("chat_")); return
	if id.begins_with("passing_"): seats.greet(id.trim_prefix("passing_")); return
	if id.begins_with("table_"): _talk(id.trim_prefix("table_")); return
	if id.begins_with("gift_") or id=="shift_chair":
		gifts.use(id.trim_prefix("gift_"))
		return
	match id:
		"fold":
			host.gesture("sit",3.6)
			say("折凳底下写着，能用蛇皮袋搬走。","step")
		"home_tea": tea()
		"front_door": book.front()
		"supper": book.table()
		"hang_bowl":
			data.hung=not data.hung
			if data.hung and data.kit!="leaf": borrow("leaf")
			say("现在檐口能传菜了。" if data.hung else "公厨送来的碗放到了门口。","paper")
			diary.save()
		"jujube": relay.start()
		_:
			var answer := prep.turn(id)
			if answer!="":
				say(answer,"ratchet" if not id.begins_with("ding") else "click")
				host.gesture("wave",0.53)
				diary.save()

func _talk(id: String) -> void:
	if id=="G11" and data.kit=="cloth":
		gifts.talk()
		return
	var n := prep.index()
	var line: String = "这个位置挺好，记住啦。" if n<0 else Prep.CLUES[n]
	if id in seats.Roster.LINES: line=seats.lines_for(id)[8]
	host.menu("dinner_talk",seats.title(id),line,[["请慢用",host.ui.dismiss],["换换座位",book.rotate]],"人齐了也可以先吃饭。")

func _places() -> void:
	landings.clear()
	match data.kit:
		"box":
			if data.gap and data.warm: landings.G01=WARM
		"cloth":
			landings.G11=ROLL+Vector3.UP*0.48 if _dark() else Vector3(-11.16,0.22,11.16)
		"potato":
			if data.bath: landings.G21=view.basin.position+Vector3.UP*0.25
			landings.G24=View.HEAT+Vector3(0.83,0,-0.62)
		"leaf":
			landings.G02=view.leaf.position+Vector3(0.11,0.12,-0.31)
			landings.G01=relay.from-Vector3.UP*0.81 if relay.state=="caught" else Vector3(-16.54,0.3,12.13)
		"door":
			for i in data.route:
				landings[Visit.EXPECT.H05[i]]=View.DOORS[i]+Vector3(0,0.26 if i==0 else 0,-0.83)

func _dark() -> bool:
	var skills: Dictionary = host.sites.skills.data
	return host.sites.market.covers(ROLL) or gifts.shaded() or (extras.netshade.visible and extras.netshade.position.distance_to(ROLL)<1.0) or (data.covered and absf(view.shadow.position.x-ROLL.x)<0.3) or (skills.shade>0 and skills.shade_at.distance_to(ROLL)<1.26) or host.feet.distance_to(ROLL+Vector3.BACK*0.6)<0.52

func _physically_ready() -> bool:
	match data.kit:
		"door":
			for id in Visit.EXPECT.H05:
				if not landings.has(id) or not seats.curled.has(id) or seats.curled[id].distance_to(landings[id])>0.21: return false
		"cloth":
			if not _dark() or absf(view.projector.rotation.y)>0.15: return false
			if not seats.curled.has("G11") or seats.curled.G11.distance_to(ROLL+Vector3.UP*0.48)>0.14: return false
			return host.focus.clear_line(View.LENS,View.FILM) and host.focus.clear_line(Vector3(-10.47,1.22,13.68),View.FILM)
		"bell": return view.luggage.position.distance_to(TABLE+Vector3(-0.8,0.04,0.92))<0.08 and absf(view.edge.position.x+15.43)<0.08
		"potato": return seats.curled.has("G21") and seats.curled.G21.distance_to(view.basin.position+Vector3.UP*0.25)<0.12
	return true

func _log_arrivals() -> void:
	for id in present():
		if visit.data.memory.get(id,0)==diary.state.day: continue
		visit.data.memory[id]=diary.state.day
		diary.meet(id,"在座边喝过热茶",1)
		diary.news("guest/"+id,seats.title(id)+"来过小院","桌上多了一只用过的搪瓷杯。",1)
		diary.save()

func tick(dt: float) -> void:
	step_time = dt
	hanging.visible=data.eave and data.kit!="leaf"
	hanging.position.y=move_toward(hanging.position.y,2.26 if data.hung else 1.14,dt*2)
	relay.tick(dt)
	seats.stroll(dt)
	seats.animate()
	seats.quiet(dt)
	var nearby := close(TABLE,19)
	if not nearby and not _near: return
	_near = nearby
	_places()
	seats.tick(dt)
	view.tick(self,dt)
	extras.tick(dt)
	gifts.tick(dt)
	if not nearby:
		prep.clear()
		return
	if not visit.data.dinner: return
	_log_arrivals()
	if data.kit=="": return
	var key := prep.story()
	var playing := visit.eligible(key,present(),true)
	var curled: bool = seats.assigned.has("G01") and seats.guest.G01.global_position.distance_to(WARM)<0.11
	var ready := _physically_ready()
	var result := prep.step(dt,close(TABLE,10.5),playing,curled,ready,_dark())
	if result!="" and data.work>0 and (ready or result=="H01"): _finish(result)
	if close(TABLE,6) and host.hud.hint=="":
		if not visit.eligible(key,present(),true): host.hud.hint = "等客人    "+book.names(Visit.EXPECT[key])
		elif data.played.has(key): host.hud.hint="饭后到门口歇脚    ·    B 看晚报"
		elif data.kit=="potato":
			host.hud.hint = "焦了！去炉口换三根" if data.burnt else "已翻 %d / 3    再过 %d 秒火就大了"%[data.turned.count(true),ceili((9-prep.roast)*(4 if data.bath else 1))]
		elif data.kit=="box" and curled: host.hud.hint = "呼噜声    %.1f / 2.0"%prep._held
		else: host.hud.hint=Prep.CLUES[prep.index()]

func _finish(id: String) -> void:
	data.played[id]=true
	data.wait[id]=prep.stamps(id)
	if data.together: visit.remember(id)
	if not data.together:
		register(id)
	elif id=="H01":
		data.kit="leaf"
		data.work=0
		prep.clear()
		diary.save()
		say("阿柚睡够了。现在到荷叶旁传枣，或回桌边记下暖箱。","paper",6.0)
	else:
		diary.save()
		choose()

func choose() -> void:
	var choices: Array = []
	for id in data.wait: choices.append([Catalog.PARTIES[id],register.bind(id)])
	host.menu("memory","哪一件留在今天的报纸上？","其他的客人也会记得。",choices,"今天最多一份新饭局工分。")

func register(id: String) -> void:
	if not id in data.wait: return
	host.ui.dismiss()
	if not visit.eligible(id,present(),true):
		say("客人还在路上，等他们入座再记。")
		return
	var old: bool = diary.state.receipts.has("party/"+id)
	var list: Array = data.wait[id]
	var gain := visit.record(id,present(),list,data.wait)
	if gain<0:
		say("进度没写下来，回桌边再试。")
		return
	var info := "明天来门口看看。" if gain>0 else "下回试试别的摆法。" if old else "已经记过一桌，明天还能再摆。"
	say(Catalog.PARTIES[id]+("   +%d 工分   "%gain if gain>0 else "    ")+info,"receipt",5.0)
