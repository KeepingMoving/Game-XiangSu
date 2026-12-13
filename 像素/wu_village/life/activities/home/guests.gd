extends RefCounted
## 持有同一个来客节点。原场每步读取自己的位置，落座发生在玩法结算之后。
const Visit = preload("visit.gd")
const Model = preload("../../scenery/shapes.gd")
const Props = preload("../stories/story_props.gd")
const MEETING := {"G17":Vector3(-7.8,0,-3.1),"G22":Vector3(-20,0,12.4),"G03":Vector3(-26.3,0,42.6)}
const LINES := {"G17":["你说开饭？我听成开门了。","我敲两下，你听几下？","下回拿着铃来，一下我就知道。"],
	"G22":["我在等我里面那一位。","你还有几双筷子？","一双。一人一头，正好。"],
	"G03":["御剑太累了，今天只坐板凳。","一起去钓板凳？","你下钩，我帮你问它愿不愿意。"]}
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
	var s: Dictionary = host.sites
	guest = {"G01":s.square.cat,"G02":s.delivery.view.leaf.frog,"G04":s.delivery.view.whale,
		"G05":s.parking.ship,"G06":s.movie.lantern,"G11":s.movie.guest,"G21":s.dragon.bath,
		"G24":s.dragon.blower,"N05":s.soup.guests.feather,"N06":s.soup.guests.tooth,"N07":s.soup.guests.cloud}
	var bird := Props.guest(home,MEETING.G17,"feather")
	Model.blocks(bird,Vector3.UP*0.86,"Phones",[[-40,-9,0,11,26,29,"40557c"],[40,-9,0,11,26,29,"40557c"],[0,17,0,77,8,14,"2a4165"]])
	var octo := Props.guest(home,MEETING.G22,"soup")
	for i in 8:
		var toe := Model.blocks(octo,Vector3(0.54*sin(i*PI/4),0.17,0.54*cos(i*PI/4)),"Foot",[
			[0,0,0,21,29,26,"c65c50"],[0,-7,10,14,14,13,"ef9f76"],[0,4,13,7,7,4,"f5c9a3"]])
		toe.rotation.y = i*PI/4
	var guest3 := Props.guest(home,MEETING.G03,"bamboo")
	Model.dish(guest3,Vector3.UP*1.12,0.13,0.65,0.27,"e9c468")
	guest.merge({"G17":bird,"G22":octo,"G03":guest3})
	for id in MEETING:
		Model.label(guest[id],Vector3.UP*1.51,Visit.NAMES[id],"ffedaf",0.63)
	for i in 3:
		var note := Model.blocks(home,Vector3.ZERO,"PlaceCard",[
			[0,9,0,49,4,21,"b06b32"],[0,26,0,48,36,4,"ffe9bd"],[0,42,1,50,4,5,"cc4828"]])
		var tag := Model.label(note,Vector3(0,0.26,0.04),"留座","672b1f",0.41)
		note.hide()
		waiting[i] = [note,tag]

func title(id: String) -> String:
	if id.begins_with("r"): return host.people.title(int(id.substr(1)))
	return Visit.NAMES.get(id,"客人")

func greet(id: String) -> void:
	var line: Array = LINES[id]
	var name := title(id)
	host.menu("stopover",name,line[0],[[line[1],_reply.bind(id)],["回头再说",host.ui.dismiss]],"客人住得近，聊过就能邀来坐。")

func _reply(id: String) -> void:
	host.diary.meet(id,LINES[id][1])
	host.diary.save()
	host.menu("reply",title(id),LINES[id][2],[["到我那儿坐坐",host.guide.track.bind("借住屋",site.TABLE)],["回头见",host.ui.dismiss]],"翻翻小院里的留座册。")

func gather_spots() -> void:
	for id in MEETING:
		if not assigned.has(id):
			site.spot("passing_"+id,"问问"+title(id),MEETING[id]+Vector3.UP*0.8,0.61,"它就住在庄上。")

func restore_pose() -> void:
	for id in remembered:
		var actor: Node3D = guest[id]
		actor.global_transform = remembered[id]
	remembered.clear()

func _reserved(id: String) -> bool:
	var s: Dictionary = host.sites
	match id:
		"G01": return s.square.data.cat_home in ["off","busy","quiet"] or s.delivery.state not in ["free"] or s.pond.state in ["pour","pass"]
		"G02": return s.delivery.state!="free" or host.locked in ["delivery","crater"]
		"G04": return s.delivery.state!="free" or s.delivery.data.issued!="" or s.pond.state!="free"
		"G05": return s.parking.data.participated and not s.parking.data.done
		"G06","G11": return s.movie.data.participated and not s.movie.data.done
		"G21","G24": return s.dragon.data.participated and not s.dragon.data.done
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
	var at: Vector3 = start.lerp(p+Vector3.UP*0.49,t)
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
	actor.global_position = at+Vector3.UP*(0.02+0.033*sin(elapsed*(4 if t>=1 else 12)))
	actor.global_rotation = Vector3(0,[PI/2,0,-PI/2][i] if not id in site.landings else 0.08,0)
	if id=="G05": actor.scale=Vector3.ONE*0.65
	elif id=="G01": actor.scale=Vector3(0.82,0.61 if id in site.landings else 0.82,0.82)
	return t>=1.0

func tick(dt: float) -> void:
	for id in MEETING:
		if not assigned.has(id): guest[id].rotation.y = 0.46*sin(host.diary.state.elapsed*1.24+MEETING[id].x)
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
