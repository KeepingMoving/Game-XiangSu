extends RefCounted
## 三位来访散客出门找茶、寄东西或逛鱼塘。路径与乡亲读同一张路网。
const ROUND := {
	"G17":[[Vector3(-8,0,-3),"听翻译","槐荫"],[Vector3(-20,0,-19),"找茶壶","街头茶摊"],[Vector3(-28,0,-9),"送纸盒","代销点"],[Vector3(-7,0,-14),"学广播","广播站"]],
	"G22":[[Vector3(-20,0,12),"整理小行李","借住屋"],[Vector3(-30,0,1),"找纸箱","旧仓"],[Vector3(-35,0,-20),"买糖","小卖部"],[Vector3(-14,0,-7),"晒明信片","旧仓路口"]],
	"G03":[[Vector3(-26,0,43),"等二叔提竿","钓台"],[Vector3(-16,0,27),"借凳子","晒衣院"],[Vector3(6,0,34),"拿蒸屉","水泵房"],[Vector3(25,0,-8),"送空笼屉","公厨"]]
}
var host
var roads
var all := {}

func _init(h) -> void:
	host=h
	roads=host.paths
	all=host.diary.state.world.get_or_add("strolls",{})
	for id in ROUND:
		if not all.has(id):
			var p:=_dest(id,0)
			all[id]={"p":p,"path":PackedVector3Array(),"node":0,"stop":0,"left":float(8+3*all.size()),"yaw":0.0,"wait":0.0,"walking":false}
		host.people.passing[id]=all[id].p

func _dest(id: String,index: int) -> Vector3:
	var avoid: Array=host.people.passing.values()
	for r in host.people.all.values():
		avoid.append(r.p)
		avoid.append(r.goal)
	return roads.near(ROUND[id][index][0],avoid,1.24)

func description(id: String) -> String:
	var w: Dictionary=all[id]
	var action: Array=ROUND[id][w.stop]
	return ("去" if not w.path.is_empty() else "")+action[2]+" · "+action[1]

func _crowd(id: String,p: Vector3) -> Vector3:
	if p.distance_squared_to(host.feet)<0.95: return host.feet
	for r in host.people.all.values():
		if p.distance_squared_to(r.p)<0.90: return r.p
	for other in host.people.passing:
		if other!=id and p.distance_squared_to(host.people.passing[other])<1.21:
			return host.people.passing[other]
	return Vector3.INF

func _plan(id: String,w: Dictionary,avoid:=Vector3.INF) -> void:
	var dest:=_dest(id,w.stop)
	var route: PackedVector3Array=roads.route(w.p,dest,avoid)
	if route.is_empty() and avoid.is_finite(): route=roads.route(w.p,dest)
	if route.is_empty():
		w.left=0.62
		return
	w.path=route
	w.node=0 if route[0].distance_to(w.p)>0.05 else 1
	w.wait=0.0

func step(id: String,dt: float,at_table: bool) -> void:
	var w: Dictionary=all[id]
	w.walking=false
	if at_table:
		host.people.passing.erase(id)
		return
	host.people.passing[id]=w.p
	if host.feet.distance_squared_to(w.p)<4.8:
		var v: Vector3=host.feet-w.p
		w.yaw=lerp_angle(w.yaw,atan2(v.x,v.z),minf(1,dt*7))
		return
	if w.left>0:
		w.left-=dt
		return
	if w.path.is_empty():
		w.stop=(w.stop+1)%ROUND[id].size()
		_plan(id,w)
		return
	var length:=dt*(2.91 if id=="G17" else (1.71 if id=="G22" else 2.43))
	while length>0.0001 and w.node<w.path.size():
		var goal: Vector3=w.path[w.node]
		var next: Vector3=w.p.move_toward(goal,length)
		var block:=_crowd(id,next)
		if block.is_finite():
			w.wait+=dt
			if w.wait>=0.92: _plan(id,w,block)
			break
		var motion: Vector3=next-w.p
		if motion.length()>0.00001:
			w.yaw=lerp_angle(w.yaw,atan2(motion.x,motion.z),minf(1,dt*8))
			w.walking=true
		w.wait=0.0
		length-=motion.length()
		w.p=next
		if next.distance_to(goal)>0.001: break
		w.node+=1
	if w.node>=w.path.size() and not w.path.is_empty():
		w.path=PackedVector3Array()
		w.node=0
		w.left=10.0+float((w.stop*7+host.diary.state.day+id.hash()%9)%13)
	host.people.passing[id]=w.p
