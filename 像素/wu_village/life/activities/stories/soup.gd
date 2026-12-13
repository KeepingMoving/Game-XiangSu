extends "story.gd"
## 汤路沿 X 轴，宽度从两排实物的包围盒边缘读取。过窄或有人拦路时退回起点。
const Luggage = preload("luggage.gd")
const START := Vector3(30,0,-12)
const END := Vector3(38,0,-12)
const SEATS := [Vector3(32.4,0,-11.35),Vector3(33.58,0,-12.65)]
const OWNERS := {"cloud":Vector3(35.31,0,-9.37),"feather":Vector3(37.6,0,-9.22)}
const SHOP := Vector3(-33,0,-21)
const DOT := Vector3(31.5,0,-9.39)
const FULL := 1200
const SIDE := FULL/2
var line
var lineup=preload("lineup.gd").new()
var seats: Array = []
var sides: Array = []
var cases := {}
var guests := {}
var tent: Node3D
var bell: Node3D
var curtain: Node3D
var board: Node3D
var basket: Node3D
var catcher: Node3D
var tracks: Node3D
var ladle: Node3D
var _scan := PhysicsShapeQueryParameters3D.new()
var _shape := SphereShape3D.new()
var _tray := 0.0
var _last_pos := START
var _art := 0.0
var _label: Label3D
var _shadow: Node3D
var _cheese: Node3D
var _wait_for_shade:=Gate.new(60)
var _quiet_now:=false
const TOOTH:=Vector3(36.42,0,-14.25)
const SNACK:=Vector3(35.90,0,-10.75)
const PLANK:=Vector3(35.13,0.46,-9.33)

func initial() -> Dictionary:
	return {"started":false,"shifted":[false,false],"line":{},"stage":"waiting","width":9999,
		"board":false,"open":false,"shade_asked":false,"scent_asked":false,"tried":false,"turns":0,"bell":false,"met":false,"locked":false}

func build() -> void:
	prepare("E14",Vector3(34,0,-12))
	line = Luggage.new(data.line)
	data.merge({"shade_asked":data.board,"scent_asked":false})
	_shape.radius = 0.60
	_scan.shape = _shape
	_scan.collision_mask = 1
	for i in 2:
		var stool := Scenery.seat(self,SEATS[i])
		seats.append(stool)
		var body := Model.body(stool,Vector3.UP*0.31,Vector3(0.66,0.62,0.5))
		sides.append(body)
		var left := i==0
		var bag := Model.blocks(self,Vector3.ZERO,"Parcel",[
			[0,31,0,65,54,39,"498974" if left else "be7329"],[0,59,0,67,6,42,"304e44" if left else "874722"],
			[0,62,0,22,14,8,"d49a4a"],[-19,30,0,6,59,43,"ebd79e"],[19,30,0,6,59,43,"ebd79e"]])
		var shape := "叶" if left else "梳"
		Model.label(bag,Vector3(0,0.45,0.227),shape,"fff9c3",0.32)
		var id := "leaf" if left else "comb"
		cases[id] = bag
		var which: String = Luggage.CLAIM[id]
		guests[which] = Ensemble.make(self,"N07" if left else "N05",OWNERS[which])
		Model.label(guests[which],Vector3(0,1.31,0),shape+"  号","ffe4a7",0.69)
	curtain = Model.root(self,Vector3(34.29,1.46,-13.32),"SideScreen")
	for j in 7:
		Model.cube(curtain,Vector3(0.23*j,0,0),Vector3(0.242,2.41,0.07),"bf4a30" if j%2 else "a34025")
	board = Model.blocks(self,Vector3(34.38,0.29,-9.33),"PlankSide",[
		[0,0,0,235,13,71,"a9713a"],[0,-12,0,24,24,76,"724327"]])
	tent = Scenery.umbrella(self,Vector3(36.27,0,-8.24),["92522e","e6bb73"])
	bell = Model.dish(self,DOT+Vector3.UP*1.13,0.17,0.27,0.35,"e5a630")
	Model.cube(self,DOT+Vector3.UP*0.65,Vector3(0.1,1.3,0.12),"855424")
	Model.signpost(self,DOT+Vector3.LEFT,"行李铃",1.33)
	_cheese=Model.blocks(self,Vector3(36.62,0,-10.1),"Cheese",[
		[0,27,0,58,54,46,"894127"],[0,67,0,22,24,24,"ffee78"]])
	guests.tooth = Ensemble.make(self,"N06",SNACK if data.open else TOOTH)
	_shadow=Model.dish(self,Vector3(36.27,0.033,-8.24),1.23,1.23,0.012,"243837",0.0,0.42)
	add_child(lineup)
	lineup.setup(self)
	if data.board: guests.cloud.position=PLANK
	if data.shade_asked: tent.position=Vector3(-1.14,2.24,-1.09)
	basket = Model.dish(self,Vector3(33.34,0.64,-9.35),0.41,0.31,0.43,"b37b3b")
	tracks = Model.root(self,Vector3(34.3,0.052,-14.6),"Tracks")
	for j in 9:
		var foot := Model.blocks(tracks,Vector3(0.19*(j%2)+0.11*j,0,0.51*j),"Print",[[0,0,0,13,1,21,"efc96b"],[0,0,15,11,1,5,"cf9c44"]])
		foot.rotation.y = 0.09*(j%3)
	catcher = Model.hoop(self,Vector3(37.49,2.17,-12.89),0.78,0.11,"dea566")
	Scenery.table(self,END+Vector3.RIGHT)
	Scenery.table(self,START-Vector3.RIGHT)
	ladle = Model.dish(self,END+Vector3(1,1.08,0),0.31,0.12,0.23,"e5e6b2")
	Model.dish(ladle,Vector3.UP*0.11,0.26,0.26,0.024,"cf6017")
	_label = Model.label(self,Vector3(33.04,0.72,-12),"","ffe097",1.96)
	for i in 8: Model.cube(self,Vector3(30.5+i,0.028,-12),Vector3(0.41,0.01,0.07),"e8c791")
	lines = "吴婶端着一碗汤，等大家让条路。"
	if data.stage=="across" and not line.data.soup:
		data.stage="return"
		host.people.all[4].wait=false
		host.people.assign(4,code,START,"回桌放稳汤","serve")
	_update(0.0)

func customer(who: String) -> Vector3:
	return guests[who].position

func bag_at(id: String) -> Vector3:
	var holder: String = line.data[Luggage.FIELDS[id]]
	if holder=="hand": return host.feet
	if holder=="shop": return SHOP+(Vector3.RIGHT*1.38 if id=="comb" else Vector3.ZERO)
	if holder=="door": return Vector3(31.98 if id=="leaf" else 33.02,0,-8.55)
	return customer(holder)+Vector3.RIGHT*0.78

func spots() -> void:
	spot("bell","再试一次" if data.done else "摇行李铃",DOT+Vector3.UP,0.42,"短按转身，按住 0.6 秒收队。")
	if data.egg_at.is_finite() and not data.nest_spot: spot("beat_egg","拿节拍蛋",data.egg_at,0.36,"放在铃边，替你收队。")
	if data.done: return
	for i in 2:
		spot("seat%d"%(i+1),"搬开红凳" if not data.shifted[i] else "把凳子放回",seats[i].position+Vector3.UP*0.67,0.41,"托盘要一米二净宽。")
	for id in Luggage.CLAIM:
		var who: String = Luggage.CLAIM[id]
		var label := "叶" if id=="leaf" else "梳"
		var holder: String = line.data[Luggage.FIELDS[id]]
		if holder=="shop" or (holder=="door" and data.started):
			spot("bag_"+id,"取"+label+"字包",bag_at(id)+Vector3.UP*0.42,0.41,"按行李牌上的字找主人。",0.13)
		spot("guest_"+who,"交给"+("卧云" if id=="leaf" else "金梳"),customer(who)+Vector3.UP*0.83,0.47,"它挂着"+label+"字牌。")
	spot("awning","挪遮布压长板",Vector3(35.37,1.14,-8.77),0.57,"卧云喜欢凉快的板端。")
	spot("cheese","拿奶酪引路",Vector3(36.62,0.75,-10.1),0.44,"缺牙在侧帘后嗅气味。")
	spot("apron","拉侧帘",Vector3(34.48,1.33,-13.26),0.51,"留条小路，别挡端汤。")

func use(id: String,hold: bool) -> void:
	if id=="beat_egg": lineup.take_egg(); return
	if id=="bell" and holds("beat_egg"): lineup.put_egg(true); return
	if data.done: replay_here(); return
	if id.begins_with("bag_"):
		var tag := id.trim_prefix("bag_")
		var field: String = Luggage.FIELDS[tag]
		if line.data[field] not in ["door","shop"]: return
		if take(tag,"叶字行李" if tag=="leaf" else "梳字行李","luggage:"+tag,{"heavy":true}):
			line.data[field] = "hand"
			say("看行李牌上的字。按 E 交给它的主人。","paper")
			touch()
		return
	if id.begins_with("guest_"):
		var who := id.trim_prefix("guest_")
		var carrying: String = host.item().get("id","")
		if not Luggage.CLAIM.has(carrying): say("客人看看你的空手，又看看自己的号码牌。"); return
		if host.item().get("uid","")!="luggage:"+carrying or host.item().get("source","")!=code: return
		if not line.hand(carrying,who): say("递回来了。包上的字对不上。","knock"); return
		note("bag_"+carrying,"对上号牌",{"act":"交包"})
		var owner: String="卧云" if who=="cloud" else "金梳"
		var tag: String="叶字包" if carrying=="leaf" else "梳字包"
		line.data[carrying+"_proof"]=trace(host.item().uid,tag,["bag_"+carrying],"交还"+owner,owner)
		diary.meet("N07" if who=="cloud" else "N05","替它找到了行李",2)
		host.drop()
		say("包交还了。还有汤路要照看。","accept")
		touch()
		return
	match id:
		"seat1","seat2":
			var idx := int(id.right(1))-1
			data.shifted[idx] = not data.shifted[idx]
			note("side"+str(idx),("让开靠近"+("铃" if idx==0 else "帘")+"的红凳") if data.shifted[idx] else "",{"act":"搬凳","own":true})
			say("吴婶的托盘要一米二宽。" if not data.shifted.has(false) else "一边让出了一点空。","step")
		"awning":
			data.shade_asked=true
			say("把遮布挪到长板上。卧云闻到凉快了。","paper")
		"cheese":
			data.scent_asked=true
			say("奶酪留在侧门，墙后有脚步声。","bird")
		"apron":
			if not data.shifted[1]: note("side1","拉开侧帘",{"act":"拉帘"})
			data.open=true
			data.shifted[1]=true
			say("侧帘被牵开了，那里通风了。","ratchet")
		"bell":
			if not lineup.ring(DOT,hold,true): return
			host.sites.skills.remember(code,"gather" if hold else id)
	touch()

func release_item(_throwing: bool) -> void:
	if holds("beat_egg"): lineup.put_egg(true); return
	if host.item().get("id") in Luggage.CLAIM: recall()

func recall() -> void:
	if holds("beat_egg"): lineup.put_egg(false); return
	var tag: String = host.item().get("id","")
	if not Luggage.CLAIM.has(tag): return
	line.data[Luggage.FIELDS[tag]] = "shop" if line.data.sent else "door"
	host.drop()
	diary.save()
	say("行李放回寄存地了。")

func replay(id: String) -> void:
	if id in ["bell","gather"] and lineup.ring(DOT,id=="gather"): host.audio.play_cue("ratchet")

func pulse(pos: Vector3,long_ring:=false) -> void:
	lineup.ring(pos,long_ring)

func _arrivals(dt: float) -> void:
	var destination:=Vector3(-1.14,2.24,-1.09) if data.shade_asked else Vector3.UP*2.24
	tent.position=tent.position.move_toward(destination,dt*4.82)
	_shadow.position=tent.global_position*Vector3(1,0,1)+Vector3.UP*0.033
	var area: float=1.0-smoothstep(0.62,1.27,_shadow.position.distance_to(PLANK*Vector3(1,0,1)))
	var skills: Dictionary=host.sites.skills.data
	if skills.shade>0:
		var v: Vector3=skills.shade_at-PLANK
		area=maxf(area,Gate.coverage(v.x,3,1.27)*Gate.coverage(v.z,3,1.07))
	if area<0.6: _quiet_now=false
	if _wait_for_shade.feed(area>=0.8,dt): _quiet_now=true
	var target: Vector3=PLANK if data.board or _quiet_now else OWNERS.cloud
	guests.cloud.position=guests.cloud.position.move_toward(target,dt*1.58)
	if _quiet_now and not data.board and not data.done and guests.cloud.position.distance_to(PLANK)<0.01:
		data.board=true
		if not data.shifted[0]: note("side0","卧云压板",{"act":"挪影","partner":"N07","reaction":"重压","own":true},"卧云")
		data.shifted[0]=true
		_art=1.18
		say("卧云一翻身，竹筐飞过了头顶。","spring")
		diary.save()
	_cheese.visible=not data.open
	if data.scent_asked and not data.open:
		_cheese.position=SNACK
		guests.tooth.position=guests.tooth.position.move_toward(SNACK,dt*2.25)
		if guests.tooth.position.distance_to(SNACK)<0.01:
			data.open=true
			if not data.shifted[1]: note("side1","缺牙牵开帘子",{"act":"引路","partner":"N06","reaction":"气味","own":true},"缺牙")
			data.shifted[1]=true
			say("缺牙找到近路，把侧帘拉开了。","ratchet")
			diary.save()
	else:
		_cheese.position=Vector3(36.62,0,-10.1)
		guests.tooth.position=guests.tooth.position.move_toward(SNACK if data.open else TOOTH,dt*2.25)
	curtain.scale.x=move_toward(curtain.scale.x,0.1 if data.open or line.data.sent else 1.0,dt*3)

func _update(dt: float) -> void:
	for i in 2:
		var dest: Vector3 = SEATS[i]
		if data.shifted[i]: dest.z += 0.38 if i==0 else -0.38
		seats[i].position = seats[i].position.move_toward(dest,dt*3.0) if dt>0 else dest
	for tag in cases:
		cases[tag].visible = line.data[Luggage.FIELDS[tag]]!="door" or data.started
		cases[tag].position = bag_at(tag)
		if holds(tag): cases[tag].position = host.sites.people.visitor.socket("serve").global_position-Vector3.UP*0.17
	_arrivals(dt)
	board.rotation.z = -0.23 if data.board else 0.0
	_art = maxf(0,_art-dt)
	basket.position.y = 0.65+2.3*sin(PI*_art/1.18)
	catcher.visible = data.routes.has("过顶")
	tracks.visible = data.routes.has("侧门") or data.open or data.scent_asked
	for part in tracks.get_children():
		part.visible=data.routes.has("侧门") or data.open or tracks.position.z+part.position.z<=guests.tooth.position.z
	ladle.visible = line.data.soup
	_label.visible = data.started and not line.data.soup and close(center,7)
	if _label.visible: _label.text = "汤路   %.2f 米"%(space_mm()/1000.0)

func space_mm() -> int:
	var a: CollisionShape3D = sides[0].get_child(0)
	var b: CollisionShape3D = sides[1].get_child(0)
	var front: float = a.global_position.z-a.shape.size.z*0.5
	var back: float = b.global_position.z+b.shape.size.z*0.5
	return roundi(1000*(front-back))

func _sweep(a: Vector3,b: Vector3) -> bool:
	# 对两面凳沿用整数毫米精确做线段膨胀，再用物理扫掠检查其余实心障碍。
	# Jolt 的接触容差不能区分相切和仅差 1 mm 的两组实物。
	if space_mm()<FULL: return false
	for side: StaticBody3D in sides:
		var box: CollisionShape3D = side.get_child(0)
		var gap: float = absf(box.global_position.z-START.z)-box.shape.size.z*0.5
		if roundi(gap*1000)<SIDE: return false
	_scan.exclude = [sides[0].get_rid(),sides[1].get_rid()]
	_scan.transform = Transform3D(Basis.IDENTITY,a+Vector3.UP*0.67)
	_scan.motion = b-a
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(_scan,1).is_empty(): return false
	return space.cast_motion(_scan)[0]>=0.99999

func _human(a: Vector3,b: Vector3) -> bool:
	if lineup.crowd_in_lane(a,b): return true
	for guest in guests.values():
		if Geometry3D.get_closest_point_to_segment(guest.position,a,b).distance_to(guest.position)<0.98: return true
	if host.sites.has("home"):
		var book=host.sites.home.seats
		for id in book.MEETING:
			var at: Vector3=book.guest[id].global_position
			if Geometry3D.get_closest_point_to_segment(at,a,b).distance_to(at)<0.93: return true
	var p: Vector3 = host.feet
	if Geometry3D.get_closest_point_to_segment(p,a,b).distance_to(p)<1.01: return true
	for n in host.people.all:
		if n==4: continue
		p = host.people.all[n].p
		if Geometry3D.get_closest_point_to_segment(p,a,b).distance_to(p)<0.96: return true
	return false

func _escort() -> void:
	var folk = host.people
	var aunt: Dictionary = folk.all[4]
	if data.stage=="waiting":
		if folk.assign(4,code,START,"在桌边等汤路","serve"): data.stage = "to_start"
		return
	if aunt.owner!=code: return
	if data.stage in ["to_start","return"]:
		if not folk.arrived(4,code): return
		aunt.yaw = -PI/2
		var width := space_mm()
		if width<1200 or not _sweep(START,END) or _human(START,END): return
		if folk.assign(4,code,END,"端稳走过汤路","serve"):
			data.stage = "across"
			data.width = width
			_last_pos = START
			_tray = 0
		return
	if data.stage!="across": return
	var at: Vector3 = aunt.p
	var width := space_mm()
	data.width = mini(data.width,width)
	if data.width<1200 or (at.distance_to(END)>0.001 and (not _sweep(at,END) or _human(at,END))) or absf(at.z-START.z)>0.38:
		data.stage = "return"
		folk.assign(4,code,START,"把汤放回近桌","serve")
		return
	_tray += _last_pos.distance_to(at)
	_last_pos = at
	if folk.arrived(4,code) and at.distance_to(END)<0.08 and _tray>=7.9:
		if line.step(data.width,true):
			line.data.soup_proof=trace("B022/soup","托盘",["side0","side1"],"走过 %.2f 米宽的通道"%(data.width/1000.0),"吴婶")
			folk.release(4,code)
			data.stage = "settled"
			diary.save()
			say("汤端到了。行李按花纹找主人。","accept")

func reopen() -> void:
	_wait_for_shade.reset()
	_quiet_now=false
	data.gathered=false
	data.crowd=false
	data.heard=0
	data.quarter=0
	line = Luggage.new(data.line)
	data.stage = "waiting"

func on_shift(next: bool) -> void:
	super(next)
	_wait_for_shade.reset()
	_quiet_now=false
	if next: lineup.dawn()
	if not line.data.soup and data.stage=="across":
		_tray = 0.0
		data.stage = "return"
		host.people.assign(4,code,START,"换班前把汤放回桌边","serve")

func tick(dt: float) -> void:
	lineup.tick(dt)
	if not data.started and close(center,8): data.started = true
	var active: bool = data.started and live(dt,20)
	if not active:
		_wait_for_shade.reset()
		_quiet_now=false
	if data.started and not line.done():
		var sent: bool = line.data.sent
		if active: line.clock(dt)
		if not sent and line.data.sent:
			data.shifted = [true,true]
			data.open = true
			data.crowd=false
			data.gathered=true
			diary.news("E14","午车到站了","吴婶让开了侧门，余下的行李转寄小卖部。",1)
			diary.save()
			if active: say("行李已转交小卖部，侧门留了条路。","paper")
		if not line.data.soup:
			var aunt: Dictionary = host.people.all[4]
			if active: _escort()
			elif aunt.owner==code:
				host.people.release(4,code)
				data.stage="waiting"
	if active or holds("leaf") or holds("comb") or close(SHOP,9) or dt==0: _update(dt if active else 0.0)
	if active and line.done():
		var method := "过顶" if data.board else "侧门" if data.open else "搬凳"
		var facts: Array=[]
		for key in ["soup_proof","leaf_proof","comb_proof"]:
			if line.data.has(key): facts.append(line.data[key])
		if done("一碗汤疏通了午班车","行李各归其主，吴婶一滴也没洒。",method,facts):
			if data.open: data.routes["侧门"] = true
			if data.board: data.routes["过顶"] = true
			_update(0)
			diary.meet("N06","厨房门前让出半步",2)
			diary.save()
