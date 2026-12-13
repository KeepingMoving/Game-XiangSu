extends "../site.gd"
## 塘边一只盆。院里、提在手中、落在路边的都是同一件。
const Mirror=preload("reflection.gd")
const Scene=preload("porch_view.gd")
const Layout=preload("footprint.gd")
const RACK:=Layout.RACK
const RAIN:=Layout.RAIN
const SHADOW:=Layout.SHADOW
const BENCH:=Layout.BENCH
const GUEST:=Layout.GUEST
const WATER:="eaves"
const NOTE:="它喜欢背对人群看热闹。"
var mirror:=Mirror.new()
var view:=Scene.new()
var second:Node3D
var pouring:=0.0
var cover:=0.0
var _seated:=false
var _together:=0.0
var _anchor:=Vector3.INF
var _responded:=false

func initial() -> Dictionary:
	return {"uid":"basin:1","full":false,"set_down":false,"placed":Vector3.INF,"roll":false,"angle":0.0,"visited":0}

func build() -> void:
	add_child(view)
	view.setup(self)
	for row in Layout.FURNITURE:
		Model.body(self,row[0]+Vector3.UP*row[1].y*0.5,row[1])
	second=view.second
	cover=float(data.roll)
	tick(0)

func held() -> bool:
	return holds(WATER) and host.item().get("uid","")==data.uid

func available() -> bool:
	var home=host.sites.home
	var other=host.sites.movie
	return close(SHADOW,18) and not (home.visit.data.dinner and "G11" in home.visit.data.invited) and not (other.data.participated and not other.data.done)

func reflected() -> bool:
	return data.set_down and data.full and mirror.progress()>=1.0

func spots() -> void:
	if held():
		if not data.full: spot("catch_rain","接屋檐水",RAIN+Vector3.UP,0.55,"小屋的水槽在滴答响。",0.4)
		spot("leave_basin","把水放到帘后",SHADOW+Vector3.UP*0.63,0.57,"帘后的茶几还空着。",0.31)
	elif host.item().is_empty():
		if data.set_down:
			spot("turn_basin","轻轻转盆",SHADOW+Vector3.UP*0.65,0.45,"抬走要长按。转动后等一会儿，月亮会回来。",0.06)
		else:
			var p: Vector3=data.placed+Vector3.UP*0.17 if data.placed.is_finite() else RACK+Vector3.UP*0.74
			spot("blue_basin","端起檐水" if data.full else "提搪瓷盆",p,0.42,"裁缝社屋檐下有水。",0.24)
	if not close(SHADOW,8): return
	spot("roll_reed","卷起竹帘" if data.roll else "放下竹帘",SHADOW+Vector3(0.53,1.33 if data.roll else 2.19,-0.37),0.55,"水面要有一半落在阴影里。")
	spot("quiet_seat","起身" if _seated else "挨着坐" if reflected() else "坐会儿",BENCH+Vector3.UP*0.49,0.44,"背后有风，旁边留个空位。",-0.11)
	if second.visible: spot("warm_cup","捧起暖手杯",second.position+Vector3.UP*0.17,0.19,"有一只杯子是给你的。")

func _pick() -> void:
	if not take(WATER,"一盆檐水" if data.full else "搪瓷盆",data.uid): return
	data.set_down=false
	data.placed=Vector3.INF
	mirror.disturb()
	_stand()
	_hint()
	diary.save()

func _hint() -> void:
	if data.full:
		host.guide.track("借住屋竹帘",SHADOW)
		say("水接好了。背阴的茶几在借住屋窗下。","water",5.0)
	else:
		host.guide.track("屋檐水",RAIN)
		say("听，裁缝社屋檐下在滴水。","click")

func _shelter() -> void:
	if not held(): return
	if not data.full:
		say("还是空的。塘边屋檐下能接到水。")
		return
	host.drop()
	data.set_down=true
	data.placed=Vector3.INF
	host.guide.track("",Vector3.INF)
	mirror.disturb()
	say("竹帘上的红绳够得着。" if not data.roll else "水面还在晃。","step")
	diary.save()

func use(id: String,hold: bool) -> void:
	match id:
		"blue_basin": _pick()
		"catch_rain":
			if held() and not data.full:
				pouring=0.001
				_anchor=host.feet
				host.gesture("hold",1.0)
				say("先别动，让这一滴也落进去。","water")
		"leave_basin": _shelter()
		"turn_basin":
			if hold:
				_pick()
				return
			data.angle=fposmod(data.angle+PI/3,TAU)
			mirror.disturb()
			diary.save()
			say("月亮转了个身。" if data.roll else "帘子还没放下来。","water")
		"roll_reed":
			data.roll=not data.roll
			mirror.disturb()
			diary.save()
			say("这下不刺眼了。" if data.roll else "光又照了进来。","paper")
		"quiet_seat":
			if _seated:
				_stand()
			elif host.item().is_empty() and not host.controls.driving:
				_seated=true
				_anchor=host.feet
				say("给谁留的座？杯子先来了。" if not reflected() else "谁也不催谁。","step")
		"warm_cup":
			host.gesture("tea",2.7)
			diary.meet("G11",NOTE+"留了一杯暖手茶。",0)
			diary.save()
			say("杯底刻了两个字。留座。","water")

func release_item(_throwing: bool) -> void:
	if not held(): return
	if close(SHADOW,2.13) and host.focus.clear_line(host.feet+Vector3.UP,SHADOW+Vector3.UP*0.7):
		_shelter()
		return
	if close(RAIN,1.98) and not data.full:
		use("catch_rain",false)
		return
	var p: Vector3=host.feet+Vector3.FORWARD.rotated(Vector3.UP,host.eye.yaw)*1.12
	if not host.paths.walkable(p) or absf(p.y)>0.16 or not host.focus.clear_line(host.feet+Vector3.UP,p+Vector3.UP*0.17):
		say("这里不平，换个地方再放。")
		return
	data.placed=Vector3(p.x,0,p.z)
	host.drop()
	pouring=0.0
	host.guide.track("搪瓷盆",data.placed)
	diary.save()
	say("盆就放在这儿。","step")

func recall() -> void:
	if not held(): return
	host.drop()
	pouring=0.0
	data.placed=Vector3.INF
	host.guide.track("搪瓷盆",RACK)
	diary.save()
	say("盆放回塘边了。","water")

func _stand() -> void:
	if not _seated: return
	_seated=false
	if host.pose_name=="sit": host.pose_time=0.0
	host.sites.people.visitor.show_stool(true)
	_together=0.0

func on_shift(_next_day: bool) -> void:
	_stand()
	mirror.disturb()
	pouring=0.0

func _sit(dt: float) -> void:
	if host.feet.distance_to(_anchor)>0.12 or host.controls.direction()!=Vector3.ZERO or not host.item().is_empty() or host.locked!="" or host.controls.driving:
		_stand()
		return
	var visitor=host.sites.people.visitor
	host.gesture("sit",0.1)
	visitor.show_stool(false)
	visitor.position=BENCH+Vector3(-0.08,0,0.056)
	visitor.rotation.y=PI*0.88
	if not reflected() or not available() or data.visited:
		_together=0.0
		return
	_together+=dt
	if _together+0.000001>=10.0:
		data.visited=diary.state.day
		diary.meet("G11",NOTE,1)
		diary.news("together","帘子背后的位子",NOTE+"明早再摸摸杯底。",2)
		diary.save()
		say("柳一人把杯子往你这边推了推。","water",5.2)

func tick(dt: float) -> void:
	if pouring>0:
		if not held() or not close(RAIN,2.2) or host.feet.distance_to(_anchor)>0.22:
			pouring=0.0
		else:
			pouring+=dt
			if pouring>=1.0:
				data.full=true
				pouring=0.0
				host.item().title="一盆檐水"
				diary.save()
				_hint()
	if held(): host.hud.hint=host.item().title+"    E  "+("放到帘后" if data.full else "接檐水")+"    左键  放下    R  归还"
	cover=move_toward(cover,float(data.roll),dt*1.85)
	var shade: float=cover if data.roll else 0.0
	var abilities: Dictionary=host.sites.skills.data
	if host.sites.market.covers(SHADOW) or (abilities.shade>0 and abilities.shade_at.distance_to(SHADOW)<1.1): shade=1.0
	var done:bool=mirror.feed(data.set_down and data.full,shade,dt)
	if done and close(SHADOW,5) and not _responded and not data.visited:
		_responded=true
		say("你听见另一只杯子在响。" if available() else "水面映出一场球，柳一人还在水塔。","bird",3.1)
	if not done: _responded=false
	if _seated: _sit(dt)
	view.tick(dt)
