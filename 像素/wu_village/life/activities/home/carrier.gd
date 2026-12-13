extends RefCounted
## 小卖部的三种委托有唯一原物。车斗保存 UID、出借者与座位顺序；散客仍由住处那一份模型表持有。
const MAX_RIDE:=6.0
const STAND:=Vector3(0,0.95,0.98)
const M=preload("../../scenery/shapes.gd")
var site
var host
var contents:Dictionary
var display:Dictionary={}
var _past:Dictionary={}
var _boarding:Dictionary={}

func _init(market) -> void:
	site=market
	host=market.host
	contents=market.data.get_or_add("boot",{"cargo":[],"seats":[]})
	_refresh()

static func fits(guests:int,cargo:int)->bool:
	return guests>=0 and cargo>=0 and guests<=2 and cargo<=[3,1,0][guests]

func carries(tag:String)->bool:
	for row in contents.cargo:
		if row.task==tag: return true
	return false

func aboard(id:String)->bool:
	return id in contents.seats

func can_transport(extra:int=0)->bool:
	return fits(contents.seats.size(),contents.cargo.size()+extra)

func _ready_to_lift(id:String)->bool:
	var home=host.sites.home
	if id not in home.seats.MEETING or aboard(id) or not home.visit.seen(id): return false
	if home.visit.data.dinner and id in home.visit.data.invited: return false
	var actor:Node3D=home.seats.guest[id]
	var rear:Vector3=site.bike.to_global(STAND)
	return actor.global_position.distance_to(rear)<=MAX_RIDE and host.focus.clear_line(rear,actor.global_position+Vector3.UP*0.6)

func _space()->String:
	return "%d 位乘客     %d 件货物"%( [contents.seats.size(),contents.cargo.size()] )

func inspect() -> void:
	if host.controls.driving: return
	var list: Array=[]
	var home=host.sites.home
	var msg: String=_space()+"\n两人坐满，一人可再放一件，空车装三件。"
	if site.holds("parcel"):
		if can_transport(1): list.append(["装车  "+str(host.item().title),load_item])
		else: msg+="\n手里这件先放不下。"
	if host.item().is_empty():
		for row in contents.cargo:
			list.append(["取回  "+str(row.title),take_back.bind(row.uid)])
	for id in contents.seats: list.append(["下车  "+home.seats.title(id),alight.bind(id)])
	var count:=0
	for id in home.seats.MEETING:
		if not _ready_to_lift(id): continue
		count+=1
		if fits(contents.seats.size()+1,contents.cargo.size()):
			list.append(["搭车  "+home.seats.title(id),board.bind(id)])
	if count==0 and contents.seats.is_empty(): msg+="\n熟悉的散客走到六米内，就能捎一段。"
	if list.is_empty(): list.append(["散客现在在哪儿",host.guide.strollers])
	list.append(["合上车栏",host.ui.dismiss])
	host.menu("load","吴六哥的三轮   /   车斗",msg,list,"手里拿着帮忙的货，可从这里装车。对准车把直接骑。")

func load_item()->void:
	host.ui.dismiss()
	if not site.holds("parcel") or not can_transport(1): return
	var original:Dictionary=host.item()
	var tag: String=original.get("task","")
	if tag not in site.FAVORS or carries(tag) or original.uid!="parcel:"+tag: return
	var row:=original.duplicate(true)
	contents.cargo.append(row)
	host.drop()
	if host.diary.save()!=OK:
		contents.cargo.pop_back()
		host.item().merge(row)
		site.say("车栏没扣紧。东西还在手上。")
		return
	_refresh()
	site.clear_tray()
	site.say("装好了。   "+_space(),"ratchet")

func take_back(uid:String)->void:
	host.ui.dismiss()
	if not host.item().is_empty(): return
	for i in contents.cargo.size():
		var row:Dictionary=contents.cargo[i]
		if row.uid!=uid: continue
		contents.cargo.remove_at(i)
		host.item().merge(row)
		if host.diary.save()!=OK:
			contents.cargo.insert(i,row)
			host.drop()
			site.say("没能卸货。原物还在车里。")
			return
		_refresh()
		host.guide.track("交回托盘",site.FAVORS[row.task][1]+Vector3.LEFT*1.45)
		site.say("提下了"+str(row.title)+"。","click")
		return

func _refresh()->void:
	for tag in display.keys():
		if carries(tag): continue
		display[tag].hide()
		display[tag].queue_free()
		display.erase(tag)
	for row in contents.cargo:
		if row.task in display: continue
		var item:Node3D=M.root(site.bike,Vector3.ZERO,"Cargo_"+row.task)
		display[row.task]=item
		item.set_meta("uid",row.uid)
		M.blocks(item,Vector3.ZERO,"Case",[
			[0,11,0,40,22,36,"8d532d"],[0,17,0,42,5,37,"d08d4e"],
			[0,7,0,42,5,37,"af7342"],[0,20,0,29,5,23,"69402f"]])
		match row.task:
			"cooler":
				M.dish(item,Vector3(0,0.29,0),0.14,0.12,0.18,"4094a2")
				M.hoop(item,Vector3(0,0.39,0),0.142,0.02,"d7dcd7")
				M.dish(item,Vector3(0,0.38,0),0.139,0.126,0.02,"9bd7ee")
			"pins":
				for i in 6: M.cube(item,Vector3(i*0.056-0.14,0.24,sin(2.5*i)*0.08),Vector3(0.045,0.18,0.049),"ffd063" if i%2 else "d86241").rotation.z=i*0.24-0.57
			"dozen":
				M.blocks(item,Vector3.UP*0.23,"Sugar",[[-9,3,6,16,12,15,"fdf0c0"],[8,3,4,16,12,16,"edd9a9"],[3,6,-9,24,16,11,"fff1cf"],[0,11,-3,4,5,27,"c74b3a"]])
	_position_items()

func _position_items()->void:
	var spots:Array=[Vector3(-0.26,0.605,0.34),Vector3(0.26,0.605,0.34),Vector3(0,0.605,0.81)]
	if contents.seats.size()==1: spots=[Vector3(0.31,0.605,0.65)]
	for i in contents.cargo.size():
		display[contents.cargo[i].task].position=spots[i]

func board(id:String)->void:
	host.ui.dismiss()
	if not _ready_to_lift(id) or not fits(contents.seats.size()+1,contents.cargo.size()): return
	var walker:Dictionary=host.sites.home.seats.walkers.all[id]
	contents.seats.append(id)
	if host.diary.save()!=OK:
		contents.seats.pop_back()
		site.say("没能记下座位。")
		return
	_boarding[id]=[1.0,walker.p]
	host.people.passing.erase(id)
	_position_items()
	site.say("给"+host.sites.home.seats.title(id)+"留了个靠窗位。","ratchet")

func waiting()->bool:
	return not _boarding.is_empty()

func dry(p:Vector3)->bool:
	var soil=host.sites.crater.soil
	if soil.depth(Vector2i(floori(p.x),floori(p.z)))!=0: return false
	return not host.sites.delivery.is_water(p)

func clear_ahead(dir:Vector3,advance:float)->bool:
	# 车头不能探进水塘或开挖格。零速转向和向后退始终按新方向检查。
	var side:=dir.cross(Vector3.UP)*0.48
	var nose:Vector3=host.feet+dir*(1.15+advance)
	for point:Vector3 in [nose,nose+side,nose-side]:
		if not dry(point) or not dry(point-dir*0.65): return false
	return true

func standing(p:Vector3)->bool:
	if not dry(p): return false
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=host.player.get_node("Body").shape
	query.collision_mask=host.player.collision_mask
	query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*0.93)
	return site.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func exit_at(side:float)->Vector3:
	var origin:Vector3=site.data.vehicle
	var avoid:Array=[origin,host.feet]
	for r in host.people.all.values(): avoid.append(r.p)
	avoid.append_array(host.people.passing.values())
	for n in [side,-side,0.0]:
		var p:Vector3=origin+Vector3(1.94*n,0,0.39 if n!=0 else 2.0).rotated(Vector3.UP,site.bike.rotation.y)
		var road:Vector3=host.paths.near(p,avoid,1.18)
		if not road.is_finite() or road.distance_to(origin)>4: continue
		if standing(road) and host.focus.clear_line(origin+Vector3.UP,road+Vector3.UP): return road
	return Vector3.INF

func alight(id:String)->void:
	host.ui.dismiss()
	if not aboard(id) or host.controls.driving: return
	var p:=exit_at(-1)
	if not p.is_finite(): site.say("路边太挤。靠宽一点的地方再停。"); return
	var walker:Dictionary=host.sites.home.seats.walkers.all[id]
	var old:=walker.duplicate(true)
	var which:int=contents.seats.find(id)
	contents.seats.remove_at(which)
	walker.p=p
	walker.path=PackedVector3Array()
	walker.node=0
	walker.left=4.5
	walker.wait=0.0
	if host.diary.save()!=OK:
		contents.seats.insert(which,id)
		walker.merge(old,true)
		site.say("车门还没打开，客人仍在车上。")
		return
	_boarding.erase(id)
	host.people.passing[id]=p
	_position_items()
	site.say(host.sites.home.seats.title(id)+"下了车。多谢顺路！","step")

func seat_pose(id:String,actor:Node3D,dt:float)->void:
	if not _past.has(id):
		_past[id]=actor.scale
		for child in actor.get_children():
			if child is Label3D: child.hide()
	var slot:int=contents.seats.find(id)
	var center:Vector3=site.bike.to_global(Vector3(-0.286 if slot==0 else 0.286,0.607,0.58))
	# 旅客收起随身物，靠在两边的木栏坐。附近保留原来的那个节点。
	var ratio:float={"G03":0.61,"G17":0.62,"G22":0.64}[id]
	if _boarding.has(id):
		var transition:Array=_boarding[id]
		transition[0]=maxf(0,transition[0]-dt/0.84)
		var t:float=1.0-transition[0]
		center=transition[1].lerp(center,t)+Vector3.UP*0.47*sin(t*PI)
		ratio=lerpf(1.0,ratio,t)
		if t>=1.0: _boarding.erase(id)
	actor.global_position=center
	actor.rotation.y=site.bike.rotation.y+(-0.15 if slot==0 else 0.15)
	actor.scale=_past[id]*ratio

func reset_size(id:String,actor:Node3D)->void:
	if _past.has(id):
		actor.scale=_past[id]
		for child in actor.get_children():
			if child is Label3D: child.show()
		_past.erase(id)
