extends RefCounted
## 持有同一个来客节点。原场每步读取自己的位置，落座发生在玩法结算之后。
const Roster=preload("../tour/company_list.gd")
const Visit = preload("visit.gd")
const Model = preload("../../scenery/shapes.gd")
const Ensemble = preload("../../visitors/ensemble.gd")
const Walkers=preload("strolls.gd")
const Hellos=preload("hellos.gd")
const MEETING := Walkers.ROUND
const LINES := {
	"G17":["您要打包？包在哪儿，我打轻点。","把菜单画出来","它叼来了同样形状的云。","学它倒着说话","这回端来的茶还冒着气。","纸箱，纸箱。它往旅馆的方向倒着飞。","隔天把昨天漏的那口茶单送来。"],
	"G22":["把我装进去之前先数一遍。","给小的分床","最大的自己钻进了床底。","拿透明饭盒装行李","总算知道是谁偷吃糖了。","咚咚咚。最小的那只把旅馆门牌从箱缝里塞了出来。","回寄八张大小不同的明信片。"],
	"G03":["替我跟它说一句，下班了。","剑兄，收工","它先把最后一屉送了。你看这脾气。","给它系条红围裙","好，今天它值堂，我去摸鱼。","往蔗叶子倒下的地方去。道友若瞧见我的鞋，也请一并捎来。","回村改坐大巴，给剑单买靠窗座。"]
}
var walkers: Walkers
var site
var host
var visit
var guest := {}
var remembered := {}
var assigned := {}
var curled := {}
var waiting := {}
var elapsed := 0.0
var unspoken := {}
var waiting_time := 0.0

func _init(home) -> void:
	site = home
	host = home.host
	visit = home.visit
	walkers=Walkers.new(host)
	var s: Dictionary = host.sites
	guest = {"G01":s.square.cat,"G02":s.delivery.view.leaf.frog,"G04":s.delivery.view.whale,
		"G05":s.parking.ship,"G06":s.movie.lantern,"G11":s.movie.guest,"G13":s.parking.mirror,"G20":s.dragon.dragon,"G21":s.dragon.bath,
		"G24":s.dragon.blower,"N05":s.soup.guests.feather,"N06":s.soup.guests.tooth,"N07":s.soup.guests.cloud}
	guest.merge(s.tour.actors)
	for id in MEETING:
		guest[id] = Ensemble.make(home,id,walkers.all[id].p)
		Model.label(guest[id],Vector3.UP*1.51,Visit.NAMES[id],"ffedaf",0.63)
	for i in 3:
		var note := Model.blocks(home,Vector3.ZERO,"PlaceCard",[
			[0,9,0,49,4,21,"b06b32"],[0,26,0,48,36,4,"ffe9bd"],[0,42,1,50,4,5,"cc4828"]])
		var tag := Model.label(note,Vector3(0,0.26,0.04),"留座","672b1f",0.41)
		note.hide()
		waiting[i] = [note,tag]

func title(id: String) -> String:
	if id.begins_with("r"): return host.people.title(int(id.substr(1)))
	return Visit.NAMES.get(id,Roster.NAMES.get(id,"客人"))

func lines_for(id: String) -> Array:
	if id in Roster.LINES: return Roster.LINES[id]
	return LINES[id] if id in LINES else Hellos.NEAR[id]

func greet(id: String) -> void:
	var line:=lines_for(id)
	var greeting: String=line[0]
	var previous: Dictionary=host.diary.state.people.get(id,{})
	if previous.get("day",host.diary.state.day)<host.diary.state.day: greeting=line[6]+"\n"+greeting
	var opts: Array=[[line[1],_reply.bind(id,0)],[line[3],_reply.bind(id,1)],[line[7] if id in Roster.LINES else "村里哪儿有热闹？",_reply.bind(id,2)],["回头再说",host.ui.dismiss]]
	var place: String=walkers.description(id) if id in MEETING else "老槐庄来客"
	if id in Roster.GROUND: place=Roster.GROUND[id][2]
	host.menu("stopover",title(id),greeting,opts,place+"    ·    聊过就能邀来坐。")

func _reply(id: String,index: int) -> void:
	var line:=lines_for(id)
	var key: String = (line[7] if id in Roster.LINES else "村里哪儿有热闹？") if index==2 else line[1+index*2]
	if id in Roster.LINES: host.sites.tour.response(id,index)
	host.diary.meet(id,key)
	host.diary.save()
	if id=="G02": host.sites.delivery.view.leaf.laugh()
	if id=="G13": host.sites.parking.observe()
	var answer: String=line[mini(5,2+index*2)]
	if id=="N05" and index<2:
		var q=host.sites.soup.lineup
		var rang: bool=q.ring(host.feet,index==1,true)
		if q.d.done: answer="金梳抬了抬脚。今天收工了。"
		elif not rang: answer="它还在听上一声。等一秒，再拍一下。"
		elif index==0 and q.d.crowd: answer="小鸡挤上了汤路。拉长音能叫它们回来。"
		elif index==0 and q.d.heard==1: answer="金梳转了个圈，等着你接下一拍。"
		elif index==0 and not q.d.egg_at.is_finite(): answer="它拍了拍空窝。明天还有。"
		host.diary.save()
	host.menu("reply",title(id),answer,[["到我那儿坐坐",host.guide.track.bind("借住屋",site.TABLE)],["回头见",host.ui.dismiss]],"翻翻小院里的留座册。")

func stroll(dt: float) -> void:
	for id in MEETING:
		var rack=host.sites.market.boot
		if rack.aboard(id):
			walkers.step(id,dt,true)
			rack.seat_pose(id,guest[id],dt)
			continue
		rack.reset_size(id,guest[id])
		var dining: bool=visit.data.dinner and id in visit.data.invited and site.close(site.TABLE,19)
		walkers.step(id,dt,dining)
		var w: Dictionary=walkers.all[id]
		guest[id].position=w.p
		guest[id].rotation.y=w.yaw

func gather_spots() -> void:
	if host.locked!="" or not host.item().is_empty(): return
	for id in Roster.GROUND:
		if id in curled or id in assigned or host.sites.tour.busy(id): continue
		var body: Node3D=guest[id]
		if not body.visible: continue
		var spot_at: Vector3=body.global_position+Vector3.UP*Roster.HEIGHT[id]
		site.spot("chat_"+id,"问问"+title(id),spot_at,0.44,"先打声招呼，或在旁边安静坐十秒。",-0.16)
	for id in Hellos.NEAR:
		if assigned.has(id) or curled.has(id): continue
		var actor: Node3D=guest[id]
		if not actor.is_visible_in_tree() or actor.global_position.distance_squared_to(host.feet)>37: continue
		var p:=actor.global_position+Vector3.UP*0.67
		if id=="G02": p.y-=0.26
		if id=="G20": p.y-=0.67
		if id=="G01": p+=Vector3(-0.23,-0.28,0.29)
		if id=="G05": p=host.sites.parking.cart.position+Vector3(0.06,1.44,0)
		if id=="G04": p=host.sites.pond.Dock.VALVE+Vector3.UP*0.58
		site.spot("chat_"+id,"问问"+title(id),p,0.36,"说说话，也可以陪它站一会儿。",-0.37)
	for id in MEETING:
		if not assigned.has(id) and not curled.has(id) and not host.sites.market.boot.aboard(id):
			site.spot("passing_"+id,"问问"+title(id),guest[id].global_position+Vector3.UP*0.8,0.61,"它就住在庄上。")

func restore_pose() -> void:
	for id in remembered:
		var actor: Node3D = guest[id]
		actor.global_transform = remembered[id]
	remembered.clear()

func _reserved(id: String) -> bool:
	if id in Roster.GROUND: return host.sites.tour.busy(id)
	if host.sites.market.boot.aboard(id): return true
	var s: Dictionary = host.sites
	match id:
		"G01": return s.square.data.cat_home in ["off","busy","quiet"] or s.delivery.state not in ["free"] or s.pond.state in ["pour","pass"]
		"G02": return s.delivery.state!="free" or host.locked in ["delivery","crater"]
		"G04": return s.delivery.state!="free" or s.delivery.data.issued!="" or s.pond.state!="free"
		"G05","G13": return s.parking.data.participated and not s.parking.data.done
		"G06","G11": return s.movie.data.participated and not s.movie.data.done
		"G20","G21","G24": return s.dragon.data.participated and not s.dragon.data.done
		"N05","N06","N07": return s.soup.data.started and not s.soup.data.done
	return false

func _seat(i: int) -> Vector3:
	return site.TABLE+[Vector3(-1.19,0,0),Vector3(0.01,0,-1.03),Vector3(1.19,0,0)][i]

func dismiss(id: String) -> void:
	if id.begins_with("r"): host.people.release(int(id.substr(1)),"home")
	elif id=="G01" and host.sites.square.data.cat_home=="yard":
		host.sites.square.data.cat_home = "nest"
	assigned.erase(id)
	curled.erase(id)

func close() -> void:
	restore_pose()
	for id in assigned.keys(): dismiss(id)
	curled.clear()
	for i in waiting: waiting[i][0].hide()
	if host.sites.square.data.cat_home=="yard": host.sites.square.data.cat_home="nest"
	for n in host.people.all:
		if host.people.all[n].owner=="home": host.people.release(n,"home")
	elapsed = 0

func _sit(id: String,p: Vector3,i: int) -> bool:
	if id.begins_with("r"):
		var n := int(id.substr(1))
		if not host.people.assign(n,"home",p,"在借住屋吃饭","sit"): return false
		if not host.people.arrived(n,"home"): return false
		host.people.all[n].yaw = [-PI/2,PI,PI/2][i]
		return true
	if not guest.has(id) or _reserved(id): return false
	var actor: Node3D = guest[id]
	var start: Vector3 = site.TABLE + Vector3(-2.06+i*1.56,0.05,2.97)
	var t := clampf((elapsed-0.32*i)/1.6,0,1)
	var human:=id in ["G07","G08"]
	var at: Vector3 = start.lerp(p+Vector3.UP*(0.0 if human else 0.49),t)
	if id=="G01":
		host.sites.square.data.cat_home="yard"
		host.sites.square.data.cat_at=at
	elif id=="G04":
		at += Vector3(0,4.1,-0.9)
	elif id=="G05": at.y += 0.28
	if id in site.landings and t>=1:
		var now: Vector3 = curled.get(id,at)
		at = now.move_toward(site.landings[id],site.step_time*4.8)
	curled[id] = at
	remembered[id] = actor.global_transform
	actor.global_position = at if human else at+Vector3.UP*(0.02+0.033*sin(elapsed*(4 if t>=1 else 12)))
	actor.global_rotation = Vector3(0,[PI/2,0,-PI/2][i] if not id in site.landings else 0.08,0)
	if id=="G05": actor.scale=Vector3.ONE*0.65
	elif id=="G20": actor.scale=Vector3.ONE*0.48
	elif id=="G01": actor.scale=Vector3(0.82,0.61 if id in site.landings else 0.82,0.82)
	return t>=1.0

# 仅做表演，是否在原场、被占用和入席仍由活动本身判定。
func animate() -> void:
	var seconds: float = host.diary.state.elapsed
	for id in guest:
		var actor: Node3D = guest[id]
		if not actor.has_meta("visitor_id"): continue
		if not curled.has(id) and actor.global_position.distance_squared_to(host.feet)>1225: continue
		var action := "idle"
		if assigned.has(id) or host.sites.market.boot.aboard(id): action = "sit"
		elif curled.has(id): action = "walk"
		elif id in Roster.GROUND:
			action=host.sites.tour.action(id)
		elif id in MEETING:
			if walkers.all[id].walking: action="walk"
			else: actor.rotation.y+=0.22*sin(seconds*1.24+walkers.all[id].p.x)
			if unspoken.has(id):
				var d: Vector3 = host.feet - actor.global_position
				actor.rotation.y = atan2(d.x,d.z)
				action = "react"
		elif _reserved(id): action = "work"
		actor.pose(seconds,action)

func tick(dt: float) -> void:
	if not visit.data.dinner or not site.close(site.TABLE,19.0):
		if not assigned.is_empty() or elapsed>0 or host.sites.square.data.cat_home=="yard": close()
		return
	elapsed += dt
	for i in 3:
		var note: Node3D = waiting[i][0]
		note.hide()
		if i>=visit.data.invited.size(): continue
		var id: String = visit.data.invited[i]
		var chair := _seat(i)
		var ok := _sit(id,chair,i)
		if ok: assigned[id] = i
		else:
			assigned.erase(id)
			note.position = chair+Vector3.UP*0.41
			waiting[i][1].text = title(id)+" · 在路上" if not _reserved(id) else title(id)+" · 忙完来"
			note.visible = elapsed>1.5 and not curled.has(id)

func quiet(dt: float) -> void:
	if host.locked!="" or not host.item().is_empty() or host.controls.direction()!=Vector3.ZERO or host.player.velocity.length()>0.15:
		unspoken.clear()
		waiting_time=0.0
		return
	waiting_time+=dt
	if waiting_time<0.016: return
	var nearby: Array = []
	for id in guest:
		var node: Node3D=guest[id]
		if not node.is_visible_in_tree(): continue
		var eye: Vector3 = host.feet+Vector3.UP*1.25
		var p:=node.global_position+Vector3.UP*0.36
		if eye.distance_squared_to(p)>6.4 or not host.eye.visible_at(p): continue
		if visit.seen(id) or not host.focus.clear_line(eye,p): continue
		nearby.append(id)
		unspoken[id]=unspoken.get(id,0.0)+waiting_time
		if unspoken[id]+0.0000001>=10.0:
			host.diary.meet(id,"安静地坐了一会儿")
			host.diary.news("quiet/"+id,"和"+title(id)+"待了一会儿","谁也没说话，凳子往这边挪了一点。",1)
			host.diary.save()
			host.tell(title(id)+"记住你了。熟人可以请回院里坐坐。","bird")
	for id in unspoken.keys():
		if not id in nearby: unspoken.erase(id)
	waiting_time=0.0
