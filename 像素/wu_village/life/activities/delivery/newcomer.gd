extends "../site.gd"
## v7 第 3、6 页。小帽子照做时用同一个积分器。只读真实布置，练习份不占正餐的口。
const Person=preload("../../people/person.gd")
const Costume=preload("22_newcomer.glb")
const Flight=preload("flight.gd")
const ENTRY:=Vector3(31,0,-3)
const MEET:=Vector3(24.94,0,-5.29)
const PILE:=Vector3(26.32,0,-5.61)
const NET:=Vector3(23.11,0,-10.32)
const WALK:=[MEET,Vector3(31,0,-3),Vector3(32,0,7),Vector3(16,0,7),Vector3(13,0,-7)]
const LABEL:="newcomer"
const BOWL:="spare"
var guest
var bowl_stack: Node3D
var kit:Node3D
var gift: Node3D
var cue: Label3D
var net: Node3D
var practice:Node3D
var _bowl: Node3D
var _k
var _timer:=0.0
var _left:=0.0
var _demonstrating:=""
var _flight:={}
var _settings:={}
var _wait:=0.0
var _contact: StaticBody3D

func initial() -> Dictionary:
	return {"p":ENTRY,"yaw":0.0,"invited":false,"ways":{},"last_uid":"",
		"first":0,"loan":"","lending":false,"approach":PackedVector3Array(),"index":0,"question":false,
		"pending":"","net":false,"last":"","walk":0,"stop_time":0.0,"to":MEET}

func build() -> void:
	_k=host.sites.delivery
	data.merge({"walk":0,"stop_time":0.0,"to":MEET})
	gift=Model.blocks(self,Vector3(-17.62,1.52,9.43),"CloudSpoon",[
		[0,6,0,7,58,6,"a56234"],[0,-24,0,17,16,12,"b87536"],[0,-32,0,10,9,7,"ffc974"],
		[0,-23,7,12,9,3,"eca448"],[0,-22,9,10,4,2,"fff1c8"],[1,-20,9,5,5,2,"fff7ea"],
		[0,35,0,11,8,7,"eea34e"],[0,41,0,4,7,3,"e5452d"]])
	gift.rotation=Vector3(0,PI/2,-0.18)
	gift.visible=data.first>0 and diary.state.day>data.first
	if diary.state.day>=5: _arrive()

func _arrive() -> void:
	if guest!=null: return
	guest=Person.new()
	add_child(guest)
	guest.name="Newcomer"
	guest.visiting(Costume)
	guest.position=data.p
	guest.rotation.y=data.yaw
	Model.shadow(guest)
	_contact=StaticBody3D.new()
	_contact.collision_layer=8
	_contact.collision_mask=0
	guest.add_child(_contact)
	var hull:=CollisionShape3D.new()
	hull.shape=host.sites.people.body_shape
	hull.position.y=0.79
	_contact.add_child(hull)
	cue=Model.label(guest,Vector3(0,2.21,0),"它也在等菜？","fff6da",2.68)
	cue.hide()
	kit=Model.root(self,PILE,"BlueBowls")
	Model.blocks(kit,Vector3.UP*0.51,"Tray",[
		[0,21,0,76,11,64,"bf8542"],[-26,-18,0,9,66,42,"845238"],[26,-18,0,9,66,42,"845238"]])
	bowl_stack=Model.dish(kit,Vector3.UP*0.84,0.23,0.12,0.13,"367985")
	Model.shadow(kit,0.47,0.35)
	Model.signpost(self,PILE+Vector3(0.71,0,-0.17),"空 碗",0.96)
	_bowl=Model.root(self,Vector3.ZERO,"Spare")
	Model.dish(_bowl,Vector3.UP*0.105,0.28,0.15,0.21,"ffedc4")
	Model.hoop(_bowl,Vector3.UP*0.21,0.28,0.037,"246684")
	Model.dish(_bowl,Vector3.UP*0.211,0.265,0.254,0.017,"ebcf9b")
	for i in 7:
		var theta:=i*TAU/7
		Model.cube(_bowl,Vector3(0.23*cos(theta),0.149,0.23*sin(theta)),Vector3.ONE*0.047,"377897")
	net=Model.root(self,NET,"HomeNet")
	Model.hoop(net,Vector3.UP*0.87,0.78,0.063,"d3a058")
	for i in 12:
		var a:=Vector3(0.78*sin(i*PI/6),0.87,0.78*cos(i*PI/6))
		Model.span(net,a,Vector3.UP*0.32,0.025,"fff3c9")
		if i%3==0: Model.span(net,a,Vector3(a.x,0,a.z),0.066,"925735")
	for i in 3: Model.hoop(net,Vector3.UP*(0.42+0.13*i),0.14+0.18*i,0.025,"edc491")
	net.visible=data.net
	practice=Model.blocks(self,Vector3.ZERO,"Practice",[[0,0,0,30,29,26,"f7be55"],[0,-1,0,25,22,32,"ffda83"],[-4,15,1,11,5,8,"d96a23"]])
	practice.hide()
	host.people.passing[LABEL]=guest.position
	if data.approach.is_empty() and not data.invited and data.stop_time<=0: _plan()
	if data.pending=="" and not held(): data.loan=""
	if data.pending!="": _begin(data.pending)
	_draw_bowl()

func _plan(avoid:=Vector3.INF) -> void:
	data.approach=host.paths.route(data.p,data.to,avoid)
	data.index=0
	if not data.approach.is_empty(): data.approach.append(data.to)

func _walk(dt: float) -> bool:
	if data.invited or data.stop_time>0.00001:
		if _demonstrating!="" or held(): return false
		data.stop_time=maxf(0.0,data.stop_time-dt)
		if data.stop_time>0.0: return false
		data.invited=false
		cue.hide()
		data.walk=(data.walk+1)%WALK.size()
		data.to=MEET if data.walk==0 else host.paths.near(WALK[data.walk],[host.feet],1.8)
		_plan()
		return false
	if data.approach.is_empty():
		_wait+=dt
		if _wait>0.85:
			_plan()
			_wait=0
		return false
	var aim:Vector3=data.approach[data.index]
	var next:Vector3=data.p.move_toward(aim,2.45*dt)
	if next.distance_squared_to(host.feet)<0.87:
		_wait+=dt
		if _wait>=0.72:
			_plan(host.feet)
			_wait=0
		return false
	for other in host.people.passing:
		if other!=LABEL and next.distance_squared_to(host.people.passing[other])<1.12:
			_wait+=dt
			if _wait>=0.72:
				_plan(host.people.passing[other])
				_wait=0
			return false
	for r in host.people.all.values():
		if next.distance_squared_to(r.p)<0.94:
			_wait+=dt
			if _wait>0.92:
				_plan(r.p)
				_wait=0
			return false
	var dir:Vector3=next-data.p
	if dir.length_squared()>0.00001: data.yaw=atan2(-dir.x,-dir.z)
	data.p=next
	if next.distance_to(aim)<0.01:
		data.index+=1
		if data.index>=data.approach.size():
			data.invited=data.walk==0
			data.stop_time=95.0 if data.invited else 7.0
			data.question=false
			data.approach=PackedVector3Array()
	host.people.passing[LABEL]=data.p
	return true

func held() -> bool:
	return holds(BOWL) and host.item().get("uid","")==data.loan

func _net_ready() -> bool:
	var home=host.sites.home.visit.data
	return home.keeps.has("H01") or home.keeps.has("H06") or "D05" in home.placed

func _method() -> String:
	if held() or data.lending: return "端碗"
	if data.net: return "接网"
	if _k.data.get("moved",false): return "挪叶"
	return "试一手"

func spots() -> void:
	if gift.visible: spot("cloud_spoon","看看云纹勺",gift.position,0.36,"第五天新来的那位托人捎来的。",-0.43)
	if guest==null or not data.invited or not close(MEET,13): return
	if host.locked!="" or _demonstrating!="": return
	if host.item().is_empty() and data.loan=="":
		spot("lend_bowl","递个空碗",PILE+Vector3.UP*0.96,0.51,"拿在手上，再交给橙帽子。",-0.17)
	if not held() and not host.item().is_empty(): return
	var verb: String={"端碗":"把碗递给他","挪叶":"教他弹上檐","接网":"让他试试网","试一手":"看看他怎么投"}[_method()]
	spot("teach",verb,guest.position+Vector3.UP*1.35,0.51,"他正看着云鲸。可以送碗给他，或按 Q 挪荷叶。",-0.12)
	if not held() and (_net_ready() or data.net):
		spot("practice_net","收回院里的网" if data.net else "拉出院里的网",MEET+Vector3(0.78,0.67,0),0.39,"把网兜架在练习份落下的地方。",-0.36)

func use(id: String,_hold: bool) -> void:
	if id=="cloud_spoon":
		say("勺子柄上刻了一朵云。小帽子说，多亏你给他示范过。","paper")
		return
	if _demonstrating!="" or not data.invited: return
	if id=="lend_bowl" and data.loan=="" and take(BOWL,"搪瓷小碗"):
		data.loan=host.item().uid
		host.gesture("hold",0.41)
		say("空碗递给戴橙帽的客人，他会自己试。","click")
	elif id=="practice_net" and not held() and (data.net or _net_ready()):
		data.net=not data.net
		net.visible=data.net
		say("接网架好了。" if data.net else "网兜收好了。","ratchet")
	elif id=="teach" and (host.item().is_empty() or held()):
		var way:=_method()
		if held():
			host.drop()
			data.lending=true
		_begin(way)
	diary.save()

func release_item(_throwing: bool) -> void:
	if held() and close(MEET,2.24) and host.focus.clear_line(host.feet+Vector3.UP,MEET+Vector3.UP):
		use("teach",false)
	elif held(): say("靠近一点，把这只碗递给他。")

func recall() -> void:
	if not held(): return
	host.drop()
	data.loan=""
	diary.save()
	say("碗放回小摊了。","click")

func _begin(way: String) -> void:
	data.pending=way
	_demonstrating="ready"
	if data.loan=="": data.loan=diary.identity("practice")
	_timer=0.74
	_left=0.0
	_flight={}
	var prompt: String={"端碗":"我先试试离地最近的那桌。","挪叶":"我照你挪的位置，瞄那片叶子。","接网":"这回不用怕落地了！","试一手":"这么高……我试一手。"}[way]
	cue.text=prompt
	host.audio.play_cue("click")

func _launch() -> void:
	var target: Vector3
	match data.pending:
		"端碗": target=Flight.DISHES[0]
		"挪叶":
			# 下穿叶面比低桌多飞一截。略收手朝近缘投，叶挪偏时仍会弹空。
			var offset:Vector3=guest.position-_k.data.leaf
			offset.y=0
			target=_k.data.leaf+offset.normalized()*1.12
		"接网": target=NET
		_: target=_k.flight.bowl(_k.data,2)
	_settings=_k.data.duplicate()
	_settings.dishes=["","",""]
	_settings.pond=false
	# 学员在自己的练习桌练习，沿用真碗的口径和高度，不检查玩家碗里的份号。
	_flight=_k.flight.launch(guest.position,target,0)
	_flight.frames=host.sites.letters.frames().duplicate(true)
	if data.net: _flight.frames.U={"p":NET,"mode":0}
	_demonstrating="flight"
	_timer=0
	guest.pose("throw",0,0.1)
	host.audio.play_cue("spring")

func _settle(hit: Dictionary) -> void:
	var outcome:String="落地"
	if hit.hit in [0,1,2]: outcome=_k.NAMES[hit.hit]
	if hit.hit==Flight.NET: outcome="网兜"
	var method: String=data.pending
	var success: bool=outcome!="落地"
	if success:
		data.ways[method]=outcome
		data.last_uid=data.loan
		if not data.first: data.first=diary.state.day
		diary.news("teacher","你教会了新来的客人","他学着"+method+"，金黄的那颗到了"+outcome+"。",3)
		diary.meet("visitor_5","跟着学会了"+method,1)
		_k.view.burst(hit.p)
		host.audio.play_cue("accept")
		cue.text="原来，"+outcome+"也能接住！"
		data.stop_time=0.05 if data.ways.has_all(["端碗","挪叶","接网"]) else 44.0
	else:
		cue.text="我用力了，怎么还差一点？"
		say("试试挪荷叶、递空碗，或拿家里的网。","drop")
	data.last=outcome
	data.loan=""
	data.pending=""
	data.lending=false
	_demonstrating="reply"
	practice.position=hit.p
	_timer=1.68
	diary.save()

func _draw_bowl() -> void:
	bowl_stack.visible=not (held() or data.lending)
	_bowl.visible=held() or data.lending or bowl_stack.visible
	if held():
		_bowl.position=host.sites.people.visitor.socket("serve").global_position+Vector3.UP*0.04
	elif data.lending:
		_bowl.position=guest.socket("serve").global_position+Vector3.UP*0.04
	else: _bowl.position=PILE+Vector3.UP*0.9

func on_shift(_new_day: bool) -> void:
	if diary.state.day>=5: _arrive()
	gift.visible=data.first>0 and diary.state.day>data.first

func tick(dt: float) -> void:
	if guest==null: return
	if not close(MEET,35) and _demonstrating!="": return
	# 玩家还没来过这里时，在近景之外等待第一次登场。
	if not close(MEET,35) and not data.question and data.invited and not held(): return
	var walking:=_walk(dt)
	guest.position=data.p
	var near:=close(data.p,7)
	var pose:="walk" if walking else "idle"
	if data.invited:
		var sight:Vector3=host.feet if _demonstrating=="" else Flight.DISHES[0]
		if near and not data.question and _demonstrating=="":
			cue.text="天上那位……也在等菜？"
			data.question=true
			_timer=6.4
		if _demonstrating=="" and near and _timer>3.1:
			pose="point"
			sight=_k.bowls[2].position
		elif near and _demonstrating=="": pose="wave" if _timer>0 else "idle"
		guest.rotation.y=lerp_angle(guest.rotation.y,atan2(guest.position.x-sight.x,guest.position.z-sight.z),minf(1,dt*5.2))
	else:
		guest.rotation.y=lerp_angle(guest.rotation.y,data.yaw,minf(1,dt*8))
	_timer=maxf(0,_timer-dt)
	if _demonstrating=="ready":
		pose="hold"
		practice.position=(guest.socket("serve").global_position+Vector3.UP*0.36).lerp(guest.position+Vector3.UP*2.14,smoothstep(0.49,0.73,0.74-_timer))
		if _timer<=0: _launch()
	elif _demonstrating=="flight":
		pose="throw" if _flight.time<0.55 else "wave"
		_left+=dt
		while _left+0.0000001>=Flight.STEP and _demonstrating=="flight":
			_settings.leaf=_k.data.leaf
			_settings.phase=_k.data.phase
			_settings.pause=_k.data.pause
			var hit:Dictionary=_k.flight.step(_settings,_flight,0)
			_left-=Flight.STEP
			practice.position=_flight.p
			if not hit.is_empty(): _settle(hit)
	elif _demonstrating=="reply":
		pose="wave" if data.last!="落地" else "talk"
		if _timer<=0: _demonstrating=""
	practice.visible=_demonstrating!=""
	cue.pixel_size=minf(0.0038,0.00048*cue.global_position.distance_to(host.eye.position))
	cue.visible=near and _timer>0.0 and host.locked=="" and not host.press.aiming() and host.eye.position.distance_to(cue.global_position)>1.8
	guest.pose(pose,2.45 if walking else 0.0,dt)
	_draw_bowl()
