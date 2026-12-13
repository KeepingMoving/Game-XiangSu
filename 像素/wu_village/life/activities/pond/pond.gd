extends "../site.gd"
const Dog = preload("dog.gd")
const Water = preload("water.gd")
const Fishing = preload("fishing.gd")
const Dock = preload("dock.gd")
const Flight = preload("../delivery/flight.gd")
var uncle := preload("uncle.gd").new()
var dog: Dog
var water := Water.new()
var line: Fishing
var kitchen
var dock := Dock.new()
var state := "free"
var float_at := Vector3.ZERO
var ball := Vector3.ZERO
var _cast_time := 0.0
var _carry := 0.0
var _shot := {}
var _arc: Dictionary={}
var _would_miss:=false
var _water_step := 0.0
var _direction := Vector3.ZERO
var _hold := 0.0
var _refocus := 0.0
var _auto := false
var _found := false
const PLACES := [Vector3(-25,1.2,41),Vector3(-16,1.9,27),Dock.CUP]
const NAMES := ["黄瓜架","晒衣绳","搪瓷杯"]
const CUCUMBER := Vector3(-25.2,2.45,41.72)
var _desired := -1
var _choice := -1
var _pixel := Vector2.ZERO
var _notified := false

func initial() -> Dictionary:
	return {"tube":false,"open":false,"leak":0.68,"done":false,"method":"","rain":0.0,"rain_at":Vector3.ZERO,
		"grown":false,"shade":false,"spray":false,"swept":false,"yesterday":false,"mimic":false,
		"stool":false,"cool_cup":false,"guest":false}

func build() -> void:
	kitchen = host.sites.delivery
	line = Fishing.new(diary)
	dog = Dog.new(diary,host.paths)
	water.sipped = data.done
	add_child(dock)
	add_child(uncle)
	uncle.setup(self)
	tick(0.0)

func nearby_whale() -> bool:
	return kitchen.data.pond and host.feet.distance_to(Flight.PIER)<15

func spots() -> void:
	var r: Dictionary = dog.data
	if r.owner=="dog":
		spot("dog","从前面接蔗",r.at+Vector3.UP*0.72,0.73,"耳朵先动，看它要往哪边拐。",0.1)
	elif r.owner=="dock":
		spot("cane","捡空心蔗",dock.cane.position,0.66,"插进水桶试试。")
	if state!="free": return
	uncle.spots()
	if data.grown and data.get("picked",0)!=diary.state.day:
		spot("cucumber","跳起来摘瓜",CUCUMBER,0.45,"风把瓜带高了。")
	if data.cool_cup:
		spot("wet_cloth","接水润湿布巾",Dock.CUP+Vector3.UP*0.3,0.43,"可以带去地下电台。",0.2)
	spot("rod","拿起鱼竿",Dock.ROD,0.57,"看准鱼影，按住左键，再松开。")
	spot("bamboo","装竹筒" if not data.tube else "拆竹筒",Dock.BAMBOO,0.44,"竹筒和甘蔗都能通水。")
	spot("valve","再喂一次" if data.done else ("关水" if data.open else "拧开水阀"),Dock.VALVE+Vector3.UP*0.19,0.44,"留意接头哪端漏水。")
	if data.tube and not data.done: spot("turn","扭半圈",Dock.VALVE+Vector3.UP*0.72,0.33,"转准饮水口，等水流稳住。",0.09)
	spot("cup","舀一杯清水",Dock.CUP,0.49,"瞄着蓝色水圈把杯子送过去。")
	spot("taste","尝口水，给大黄看",Vector3(-30,0.54,49.25),0.6,"狗也会学你喝水。")
	spot("start_dog","放一截甜蔗梢",Dog.FIELD+Vector3.UP*0.96,0.58,"叫大黄再跑一圈。")
	if dog.data.owner=="dog":
		spot("other_scent","收回草边的蔗梢" if r.side_scent.is_finite() else "在草边留蔗梢",Dog.GRASS+Vector3(0.1,0.48,0.21),0.38,"离桶近还是离草地近？大黄停下吃甜头时，能从前面接蔗。")
		spot("scent","收回蔗梢" if r.scent.is_finite() else "引大黄到桶边",Vector3(-29.06,0.6,43.81),0.46,"放下有甜味的蔗梢。")

func use(id: String,_hold: bool) -> void:
	match id:
		"uncle_catch": uncle.look(); return
		"dog","cane":
			if not host.item().is_empty(): say("先腾出一只手。"); return
			if id=="dog" and not dog.grab(host.feet):
				say("绕到大黄前面去接。")
				return
			if id=="cane" and dog.data.owner!="dock": return
			dog.data.owner = "hand"
			take("cane","空心蔗",dog.data.uid)
			say("蔗里是空的，送到塘边桶口试试。","knock")
		"cucumber":
			if host.feet.y<0.51: say("瓜长得高，跳到半空再伸手。"); return
			data.picked=diary.state.day
			diary.state.bag["黄瓜"]=diary.state.bag.get("黄瓜",0)+1
			host.gesture("wave",0.4)
			say("黄瓜摘到了。看，大黄在田埂那边。","accept")
			host.guide.follow_dog()
		"wet_cloth":
			if host.sites.crater.data.cool or host.sites.crater.data.cloth:
				say("已经有了，给下一位留点水吧。")
				return
			data.cool_cup=false
			host.sites.crater.data.cloth=true
			say("带一块湿巾。下坑拿原件时，记得按住 E 包好。","water")
		"taste":
			data.mimic = true
			dog.data.scent = Dog.BUCKET
			if not data.tube and dog.data.owner=="dock": _install(true)
			say("大黄舔舔嘴，奔着水桶去了。","water")
		"scent","other_scent":
			var key:="scent" if id=="scent" else "side_scent"
			var offered:bool=not dog.data[key].is_finite()
			dog.data[key]=(Dog.BUCKET if id=="scent" else Dog.GRASS) if offered else Vector3.INF
			if not offered: say("收好这一截了。看看大黄的耳朵。","paper")
			elif dog.data.scent.is_finite() and dog.data.side_scent.is_finite(): say("两边都甜，它会挑哪条路？","bird")
			else: say("十二米内，大黄闻得到这截甜蔗梢。","bird")
			diary.save()
		"start_dog":
			if dog.data.owner in ["hand","tube","pup"] or dog.data.dive!="":
				say("还有事没做完。等大黄回来，蔗也放下了再跑。")
				return
			dog.restart()
			_notified=false
			say("大黄在往蔗田跑，拐弯前先看耳朵。","bird")
		"rod": _begin()
		"cup":
			if take("water","清水杯","cup:pond",{"light":true,"cool":true}):
				kitchen.data.pond = true
				kitchen.call_cat(Vector3(-29,0,45.3))
				say("瞄准蓝圈，按住左键把水送过去。","water")
		"valve":
			kitchen.data.pond = true
			if data.done:
				host.menu("drink_again","大黄又渴了吗","把管子收起来，换一次喂水办法。",[["重新接水",restart],["等会再来",host.ui.dismiss]])
				return
			if not data.tube:
				if holds("cane"): _install(true)
				else: say("先装空心蔗，或用旁边的竹筒。"); return
			data.open = not data.open
			say("接头在漏水。瞧瞧上端。","water") if data.open and data.leak>0.3 else say("阀门转动了。","ratchet")
		"bamboo":
			if data.done: return
			if data.tube:
				data.open = false
				data.tube = false
				if dog.data.owner=="tube": dog.data.owner = "dock"
				say("竹筒放回了原处。")
			else: _install(holds("cane"))
		"turn":
			data.leak = 0.0 if data.leak>0.3 else 0.68
			say("两头对正了，等水流过去。" if data.leak==0 else "上端偏了，水漏出来了。","ratchet")
	diary.save()

func _install(cane: bool) -> void:
	kitchen.data.pond = true
	data.tube = true
	data.start_day=diary.state.day
	data.stream_id=diary.identity("E01")
	data.open = false
	data.leak = 0.68
	if cane:
		dog.data.owner = "tube"
		if holds("cane"): host.drop()
	say("水桶接好了。开阀试试。","knock")

func restart() -> void:
	host.ui.dismiss()
	data.done = false
	data.mimic=false
	data.open = false
	data.leak = 0.68
	data.tube = false
	if dog.data.owner=="tube": dog.data.owner="dock"
	water = Water.new()
	diary.save()

func _sip(method: String) -> void:
	var cup:=method=="杯子"
	if data.done:
		if cup and holds("water"):
			host.drop()
			say("鲸又抿了一口。上次已记过了。","water")
			diary.save()
		return
	var today: int=diary.state.day
	var uid: String="cup:pond" if cup else dog.data.uid if method=="甘蔗" else "pipe:bamboo"
	var evidence: Dictionary
	if cup:
		evidence=_arc.duplicate(true)
		if not holds("water") or host.item().uid!=uid: return
	else:
		var first: int=data.get("start_day",today)
		evidence=Trail.start(data.get("stream_id","E01/"+uid),uid,"空心蔗" if method=="甘蔗" else "竹筒",first)
		Trail.link(evidence,"接到水桶","我",first,{"act":"装管","own":true})
		Trail.link(evidence,"对准接头","我",today,{"act":"旋正"})
		Trail.link(evidence,"连流一秒","活水",today,{"reaction":"引水"})
	if not Trail.seal(evidence,uid,"鲸喝了水",today): return
	var commit := func():
		data.done = true
		data.open = false
		data.method = method
		diary.meet("G04","给云鲸喝了水",2)
		if holds("water"): host.drop()
	var by_dog:=method=="甘蔗"
	var title: String="大黄歇业，吸管自己上班" if by_dog else "天上掉下一只空杯子" if cup else "二叔把天上的水接通了"
	var line_text: String="桶边湿了一圈，大黄嘴边还沾着甜味。" if by_dog else "吨吨说，杯盖扣得严，路上连一口都没少。" if cup else "一根竹筒就够了，明天替它留片阴凉。"
	if not mark("E01",title,line_text,[],method,commit,[evidence],"鲸影"):
		water = Water.new()
		return
	dock.swivel.rotation.y = 0
	kitchen.view.burst(Dock.TOP)
	host.audio.play_cue("water")

func _begin() -> void:
	if not host.item().is_empty() or host.locked!="":
		say("先把手里的东西放下。")
		return
	host.locked = code
	host.eye.yaw = PI
	host.eye.tilt = 0.38
	state = "cast"
	_auto = diary.state.prefs.get("easy",false)
	host.sites.people.visitor.rotation.y = PI
	say("看水面。按住左键送远，松开落漂，右键收竿。","water")

func shadow_at(i: int) -> Vector3:
	var p: Vector2 = Fishing.PLACES[i]
	return Vector3(p.x,0.14,p.y)

func _cast_at(t: float) -> Vector3:
	var p: Vector3 = host.eye.floor_hit(host.cursor,0.14)
	var origin: Vector3 = host.feet
	origin.y = 0.14
	return origin+origin.direction_to(p)*line.range_m(t)

func _hook() -> void:
	var from: Vector3 = host.feet
	from.y = 0.14
	float_at = _cast_at(_cast_time)
	var index := line.find(Vector2(float_at.x,float_at.z))
	if not line.start(index,from.distance_to(float_at)):
		say("只捞到水草。靠近一圈鱼影再试，没费饵。","water")
		return
	state = "pull"
	float_at = shadow_at(index)
	host.audio.play_cue("water")

func release_item(_throwing: bool) -> void:
	if state=="cast":
		_hook()
	elif holds("water") and state in ["free","pass"]:
		var target: Vector3 = host.eye.floor_hit(host.cursor,0.0)
		if host.eye.visible_at(Dock.TOP) and host.cursor.distance_to(host.eye.screen(Dock.TOP))<83: target = Dock.TOP
		if not _throwing and state!="pass":
			host.drop()
			say("水杯放回去了。","water")
			return
		kitchen.data.pond = true
		var relay := state=="pass"
		if target!=Dock.TOP and host.eye.visible_at(kitchen.data.leaf) and host.cursor.distance_to(host.eye.screen(kitchen.data.leaf))<65:
			target = kitchen.data.leaf
		_shot = kitchen.flight.launch(ball if relay else host.feet+Vector3.UP*1.66,target,2)
		_shot.relay = relay
		_shot.water = true
		if relay:
			Trail.link(_arc,"朝蓝圈送水","我",diary.state.day,{"act":"二传"})
		else:
			_arc=Trail.start(diary.identity("E01"),host.item().uid,"清水杯",diary.state.day)
			Trail.link(_arc,"带盖抛出","我",diary.state.day,{"act":"抛杯"})
		state = "pour"
		host.locked = code
		_carry = 0.0
		ball = _shot.p
		host.gesture("throw",0.35)
	elif holds("cane") and state=="free":
		if close(Dock.VALVE,2.5): _install(true)
		else: recall()

func _landing() -> void:
	state = "caught"
	host.press.clear()
	var fish: String = Catalog.FISH[line.landed]
	var guest: bool = line.index==3
	if guest:
		host.menu("catch","有朵云在扯线","这道云影连着喝水的鲸。让它在塘边歇一歇。",[["请到塘边",_keep.bind(false)]],"这一次不费饵，也不占野钓首获")
		return
	host.menu("catch","上岸了   /   "+fish,"原来是"+fish+"。"+Fishing.USES[line.landed]+"。\n第一次钓到就能记账，放生也算。",[["请它去院里",_keep.bind(true)],["放回塘里",_keep.bind(false)]],"能带走的收进竹篓，巨客在院子外等你。")

func _keep(keep: bool) -> void:
	var fish: int = line.landed
	var task := line.index==3
	var points := line.bring_home(kitchen.data,keep)
	if points<0:
		say("暂时没法记账，再试试。")
		return
	host.ui.dismiss()
	if fish==3:
		state = "rain"
		_hold = 0.0
		_desired = -1
		_choice = -1
		_pixel=host.cursor
		host.eye.yaw = -0.51
		host.eye.tilt = 0.34
		say("朝菜架、晒绳或搪瓷杯稳住 0.6 秒。","water")
		return
	_finish()
	say("鲸把嘴低了下来。" if task else Catalog.FISH[fish]+("   +2 工分" if points>0 else "   这次也记下了。"),"accept")

func _finish() -> void:
	_arc={}
	_would_miss=false
	if state in ["pass","pour"] and host.sites.square.data.cat_home=="kitchen":
		host.sites.square.data.cat_at = Vector3(-29,0,45.3)
	host.locked = ""
	state = "free"
	host.press.clear()
	host.pose_time = 0.0
	line.index = -1
	line.landed = -1

func keypress(k: int) -> bool:
	if state=="free": return false
	if state=="rain" and k in [KEY_1,KEY_2,KEY_3]:
		_choice=k-KEY_1
		_pixel=host.cursor
		return true
	if k==KEY_SPACE and state=="pour":
		var sq = host.sites.square
		if not host.item().get("relayed",false) and sq.data.cat_home=="kitchen" and kitchen.flight.can_relay(_shot,host.item(),sq.cat.position,host.focus.clear_line(sq.cat.position+Vector3.UP*0.75,ball)):
			_would_miss=not _heads_for_mouth()
			host.item().relayed=true
			Trail.link(_arc,"阿柚接杯","阿柚",diary.state.day,{"reaction":"接力","partner":"G01","saved":_would_miss})
			diary.save()
			var tip := ball+Vector3.UP*1.38
			var hit: float = kitchen.barrier(ball,tip)
			ball = tip if hit<0 else ball.lerp(tip,hit)
			sq.data.cat_at = ball-Vector3.UP*1.12
			state = "pass"
			host.press.clear()
			say("杯盖扣牢了，阿柚接住！再瞄准蓝圈。","cat")
		return true
	if k==KEY_ESCAPE:
		_finish()
		return true
	if state=="pull" and line.data.slips>=2 and k==KEY_F:
		_auto = not _auto
		return true
	return k in [KEY_E,KEY_Q,KEY_F,KEY_G,KEY_SPACE,KEY_R]

func recall() -> void:
	if holds("cane"):
		dog.data.owner = "dock"
		host.drop()
		say("甘蔗留在了塘边。")
	elif holds("water"):
		host.drop()
		say("空杯回到了竹套边。")
	_finish()

func on_shift(new_day: bool) -> void:
	if state!="free": _finish()
	_water_step = 0.0
	if not data.done: water = Water.new()
	if new_day: uncle.dawn()
	if new_day and data.done:
		data.shade = true
		data.yesterday = true

func motion(v: Vector3,_dt: float) -> Vector3:
	if state in ["cast","pull","rain","caught"]: return Vector3(0,v.y,0)
	return v

func _fishing(dt: float) -> void:
	host.gesture("fish",0.1)
	if state=="cast":
		_cast_time = host.press.elapsed if host.press.code==MOUSE_BUTTON_LEFT else 0.2
		float_at = _cast_at(_cast_time)
		host.hud.hint = "左键蓄力  %.1f 米      松手落漂      右键收竿"%line.range_m(_cast_time)
	elif state=="pull":
		var result := line.pull(dt,host.press.code==MOUSE_BUTTON_LEFT,_auto)
		var text := "按住收线，松开缓力" if not _auto else "正在稳线"
		if line.warning: text = "鱼要冲刺了，快松手"
		host.hud.hint = "%s    还剩 %.1f 米"%( [text,maxf(0,line.distance)] )
		if result=="land": _landing()
		elif result=="slip":
			state = "cast"
			host.press.clear()
			say("脱钩了。松开缓力，别一直绷紧。"+("再上钩时按 F 可稳线。" if line.data.slips>=2 else ""),"water")
	elif state=="caught" and not host.ui.opened(): _keep(false)

func _rain(dt: float) -> void:
	var spots := PLACES
	var selected := -1
	var best := 90.0
	for i in 3:
		if not host.eye.visible_at(spots[i]): continue
		var d: float = host.eye.screen(spots[i]).distance_to(host.cursor)
		if d<best:
			best = d
			selected = i
	if _pixel.distance_to(host.cursor)>5.0: _choice=-1
	if _choice>=0: selected=_choice
	if selected!=_desired: _hold=0.0
	_desired = selected
	host.hud.hint = "雨龙   1  黄瓜架    2  晒衣绳    3  搪瓷杯"
	if selected<0: return
	_hold += dt
	host.hud.hint += "    ·    "+NAMES[selected]+"   %.1f 秒"%_hold
	if _hold+0.0000001>=0.6:
		data.rain = 4.0
		data.rain_at = spots[selected]
		match selected:
			0: data.grown = true
			1: data.spray = true
			2: data.cool_cup = true
		host.guide.track(NAMES[selected],spots[selected])
		say(["瓜架长高了。跳起来摘一根。","湿布压弯了晒绳，移开夹子试试。","接一块湿巾，可以带到坑底。"][selected],"water")
		diary.save()
		_finish()

func _drink(dt: float) -> void:
	_water_step += dt
	while _water_step+0.0000001>=Flight.STEP:
		_water_step -= Flight.STEP
		var tip: Vector3 = Dock.TOP-Vector3.RIGHT*data.leak
		var angle := rad_to_deg((tip-Dock.VALVE).angle_to(Dock.TOP-Dock.VALVE))
		water.contact(0,tip.distance_to(Dock.TOP),angle,data.open and data.tube and kitchen.data.pond)
		if water.sipped:
			_sip("甘蔗" if dog.data.owner=="tube" else "竹筒")
			break

func _heads_for_mouth() -> bool:
	var probe:=_shot.duplicate(true)
	var trial:=Water.new()
	for i in 420:
		if not kitchen.flight.step(kitchen.data,probe,0.0).is_empty(): return false
		if probe.v.y<0 and trial.pour(probe.p,Dock.TOP,true): return true
	return false

func _pour(dt: float) -> void:
	_carry += dt
	while _carry+0.0000001>=Flight.STEP and state=="pour":
		_carry -= Flight.STEP
		var bounced: bool=_shot.bounce
		var hit: Dictionary = kitchen.flight.step(kitchen.data,_shot,0.0)
		ball = _shot.p
		if not hit.is_empty():
			host.drop()
			_finish()
			say("水洒了，再舀一回。","water")
		elif _shot.v.y<0 and water.pour(ball,Dock.TOP,true):
			_sip("杯子")
			_finish()
		elif _shot.bounce and not bounced:
			kitchen.view.leaf.laugh()
			var moved: bool=kitchen.data.get("moved",false)
			var why: Dictionary={"reaction":"弹力","partner":"G02","own":moved}
			if moved: why.act="挪叶"
			Trail.link(_arc,"借荷叶向上","笑禾",diary.state.day,why)

func tick(dt: float) -> void:
	var was_fishing: bool=dog.data.fish>0
	dog.step(dt,host.feet)
	if not was_fishing and dog.data.fish>0 and close(Dog.PIER,18):
		say("大黄，你头顶那条是二叔的吗？","water")
	if dog.data.owner=="dog" and dog.data.at.distance_to(host.people.all[2].p)<5.0 and close(Dog.PIER,16):
		var r: Dictionary=host.people.all[2]
		if r.again<=0 and r.act=="fish" and r.pause<=0:
			host.people.react(2,"大黄，嘴下留蔗！",1.31,"wave",dog.data.at)
	if data.mimic and dog.data.owner=="dock" and not data.done and not data.tube: _install(true)
	if dog.data.laps>=2 and not _notified:
		_notified = true
		if close(Dog.PIER,13): say("大黄把蔗留在了钓台。吴二叔正打它的主意。","bird")
	if host.feet.distance_to(Flight.PIER)<9 and not kitchen.data.pond and not kitchen.holds("rice"):
		kitchen.data.pond = true
	if data.tube and not data.done:
		if nearby_whale(): _drink(dt)
		else:
			_water_step = 0.0
			water.wet = 0
	if state in ["cast","pull","caught"]: _fishing(dt)
	if state=="rain": _rain(dt)
	if state=="pour": _pour(dt)
	data.rain = maxf(0,data.rain-dt)
	dock.animate(self,dt)
	uncle.tick(dt)

func overlay(h) -> void:
	if state=="rain":
		for i in 3:
			if not host.eye.visible_at(PLACES[i]): continue
			var at: Vector2 = host.eye.screen(PLACES[i])
			h.patch(at-Vector2(48,17),Vector2(96,34),h.Cream if i==_desired else h.Green)
			h.print_at(at+Vector2(0,6),str(i+1)+"  "+NAMES[i],16,h.Ink if i==_desired else h.Cream,true)
			if i==_desired: h.draw_arc(at,57,-PI/2,-PI/2+TAU*_hold/0.6,48,h.Yellow,3)
	if state in ["cast","pull"] and host.eye.visible_at(float_at):
		var pos: Vector2 = host.eye.screen(float_at)
		h.draw_circle(pos,15,h.Yellow,false,2.3,true)
		if state=="cast":
			var within := line.find(Vector2(float_at.x,float_at.z))>=0
			h.draw_circle(pos,8,Color("a6ffae") if within else h.Cream,false,3.0)
	if state=="pull":
		var xy: Vector2 = Vector2(h.size.x*0.5-153,h.size.y-121)
		h.patch(xy,Vector2(306,41),h.Green)
		h.draw_rect(Rect2(xy+Vector2(10,18),Vector2(286,7)),Color("657666"))
		h.draw_rect(Rect2(xy+Vector2(95,14),Vector2(128,15)),Color("95be65"))
		for i in [96,223]: h.draw_line(xy+Vector2(i,10),xy+Vector2(i,32),h.Cream,2)
		h.draw_rect(Rect2(xy+Vector2(8+286*line.tension,6),Vector2(5,29)),h.Yellow if line.tension<0.9 else Color("ff6239"))
