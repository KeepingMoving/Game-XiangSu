extends SceneTree
## P1 的 delivery 验收，用非零退出码和运行时错误双重检查。
var failures := 0
var finished := false
var Flight

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, reason: String) -> void:
	if not valid:
		push_error(reason)
		failures += 1

func run() -> void:
	if not ResourceLoader.exists("res://wu_village/life/activities/delivery/flight.gd"):
		push_error("Missing activities/delivery/flight.gd")
		quit(1)
		return
	Flight = load("res://wu_village/life/activities/delivery/flight.gd")
	if not Flight or not Flight.can_instantiate():
		quit(1)
		return
	await exercise()
	check(finished, "Incomplete exercise")
	print("P1 delivery failures ",failures)
	quit(int(failures != 0))

func exercise() -> void:
	var s = Flight.new()
	var start := Vector3(23,0,-6.3)
	var low := Vector3(23,1.42,-12)
	check(is_equal_approx(start.distance_to(Vector3(low.x,0,low.z)),5.7),"Low at 5.7m")
	var data: Dictionary = s.initial()
	var aim: Vector3 = s.bowl(data,0)
	var portion := {"uid":"pot1:2","kind":"rice","pot":1,"light":true,"cool":true}
	check(s.accept(data,portion,0)==false,"No receipt without serving a live UID")
	check(s.take(data,portion),"Issued fresh dumpling")
	check(not s.take(data,portion),"Unique in hand")
	var shot: Dictionary = s.launch(start,aim,0)
	var direct: Dictionary = s.preview(data,shot)
	check(direct.hit==0 and shot.p.y>2.13 and shot.p.y<2.15,"Low projection")
	var p: Dictionary = shot.duplicate(true)
	var result: Dictionary = {}
	for i in 132:
		result=s.step(data,p,i/120.0)
		if not result.is_empty(): break
	check(result.get("hit",-1)==0 and result.p.distance_to(direct.p)<0.002,"Flight is the preview")
	check(s.accept(data,portion,0) and not s.accept(data,portion,1),"One UID one dish")
	var wrong := {"uid":"pot0:3","kind":"rice","pot":0}
	check(not s.take(data,wrong) and not s.place(data,portion,low,1),"Stale and duplicated hand reject")
	portion.uid = "pot1:4"
	s.take(data,portion)
	check(not s.place(data,portion,start,1),"Refuse airborne hand")
	check(not s.place(data,portion,start,0),"Already eaten")
	data.leaf = Vector3(20.9,0.15,-10.75)
	var jump: Dictionary = s.launch(start,data.leaf,0)
	var bounced: Dictionary = s.preview(data,jump)
	check(bounced.hit==1 and bounced.bounce,"Roof by leaf")
	data.leaf += Vector3.RIGHT*4.6
	check(s.preview(data,jump).hit!=1,"Moving leaf changes outcome")
	var first: Dictionary = s.launch(start,s.bowl(data,1),0)
	for i in 35: s.step(data,first,i/120.0)
	var reject: Dictionary = portion.duplicate()
	reject.cool=false
	check(not s.can_relay(first,reject,start,true),"Hot thing refused")
	check(not s.can_relay(first,portion,start,false),"Wall refused")
	check(s.can_relay(first,portion,start,true),"Comfortable relay")
	var high: Vector3 = first.p+Vector3.UP*1.38
	var relay: Dictionary = s.launch(high,s.bowl(data,2,1.04),2)
	check(not s.can_relay(relay,portion,high,true),"Relay once")
	check(s.preview(data,relay).hit==2,"Roof to whale")
	var fake: Dictionary = portion.duplicate()
	fake.kind = "water"
	check(not s.accept(data,fake,2),"Bowl does not drink")
	check(s.accept(data,portion,2),"Whale accepted")
	s.wet(data)
	var place: Vector3 = s.bowl(data,2)
	s.clock(data,17.99)
	check(place.distance_to(s.bowl(data,2))<0.001 and data.sweet,"Paused phase")
	s.clock(data,0.51)
	check(place.distance_to(s.bowl(data,2))>0.1,"Resumes after 18")
	var trial: Dictionary = s.initial()
	s.take(trial,portion)
	check(s.place(trial,portion,Vector3(23,1.55,-11.1),0),"Valid hand place")
	check(s.cross(Vector3(0,2,0),Vector3(0,0,0),Vector3(-1,1,0),Vector3(1,1,0),0.001)==0.5,"Moving plane interpolates")
	check(s.cross(Vector3(0,0,0),Vector3(0,2,0),Vector3(0,1,0),Vector3(0,1,0),2.0)<0,"Up-crossing")
	var contacts := [[0.4,"roof",0],[0.5,"wall",1],[0.4,"low",0]]
	check(s.earliest(contacts)[1]=="low","Stable ID")
	contacts.append([0.39,"wall",1])
	check(s.earliest(contacts)[1]=="wall","Solid wins when earlier")
	var blocked = Flight.new()
	blocked.barrier = func(a: Vector3,b: Vector3): return 0.5 if a.z>=-8 and b.z< -8 else -1.0
	check(blocked.preview(s.initial(),shot).hit==-3,"Wall in front of dish")
	var shelter: Dictionary = s.initial()
	shelter.leaf = Vector3(100,0,100)
	for i in [2,0,1]:
		portion.uid="retry:"+str(i)
		check(s.take(shelter,portion) and s.accept(shelter,portion,i),"Any order")
	check(s.complete(shelter),"All three")
	finished = true
