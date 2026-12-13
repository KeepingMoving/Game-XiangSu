extends "../activities/site.gd"
## 角色装配、职业动作、近处招呼及正式对话。日程和预约均由 Population 决定。
const Person = preload("../people/person.gd")
const Roster = preload("roster.gd")
var actors := {}
var poses := {}
var body_shape := CapsuleShape3D.new()
var visitor
var window
var memories := preload("memories.gd").new()
var _talk := {}
var _t := 0.0

func build() -> void:
	visitor = Person.new()
	add_child(visitor)
	visitor.setup(0)
	window=preload("../people/sightline.gd").new(visitor)
	visitor.name = "Guest"
	Model.shadow(visitor)
	body_shape.height=1.58
	body_shape.radius=0.36
	for n in host.people.all:
		var actor := Person.new()
		add_child(actor)
		actor.setup(n)
		actor.name = "Resident%02d"%n
		Model.shadow(actor,0.4,0.36)
		# 使用独立的居民层。只挡旅客的身体，不挡镜头、谈话、取件和薄板通行检测。
		var person := StaticBody3D.new()
		person.name="Shoulders"
		person.collision_layer=8
		person.collision_mask=0
		var hull:=CollisionShape3D.new()
		hull.shape=body_shape
		hull.position.y=0.79
		person.add_child(hull)
		actor.add_child(person)
		actors[n] = actor
		var bubble := Model.label(actor,Vector3.UP*2.26,"","fff7d5",2.88)
		bubble.font_size = 54
		bubble.outline_size = 16
		bubble.hide()
		_talk[n] = bubble
		poses[n] = 0.0
	add_child(memories)
	memories.setup(self)
	tick(0.0)

func clear_view() -> void:
	window.restore()

func showing_target() -> bool:
	return window.active

func tick(dt: float) -> void:
	_t += dt
	var v: Vector3 = host.player.velocity
	var pace := Vector2(v.x,v.z).length()
	visitor.position = host.feet
	visitor.visible = host.eye.mode!="first" and not host.eye.in_wall
	if pace>0.08:
		visitor.rotation.y = lerp_angle(visitor.rotation.y,atan2(-v.x,-v.z),minf(1,dt*16))
	elif host.press.aiming():
		visitor.rotation.y = lerp_angle(visitor.rotation.y,host.eye.yaw,minf(1,dt*20))
	var action := "walk" if pace>0.1 else "idle"
	if not host.item().is_empty(): action = "hold"
	if host.controls.driving: action = "sit"
	if host.pose_time>0.0: action = host.pose_name
	visitor.pose(action,pace,dt)
	window.tick(host,dt)
	for n in actors:
		var r: Dictionary = host.people.all[n]
		var actor: Node3D = actors[n]
		var d: float = r.p.distance_squared_to(host.feet)
		actor.visible = d<6400 or n==1
		if actor.position!=r.p: actor.position = r.p
		if not actor.visible: continue
		actor.rotation.y = r.yaw if dt==0 else lerp_angle(actor.rotation.y,r.yaw,minf(1.0,13*dt))
		var bubble: Label3D = _talk[n]
		var viewpoint: Vector3 = host.eye.position
		bubble.visible = r.say!="" and r.get("reply_in",0.0)<=0.0 and r.pause>r.get("quiet_after",-1.0) and d<90 and host.locked=="" and not host.press.aiming() and viewpoint.distance_squared_to(bubble.global_position)>17
		bubble.pixel_size = minf(0.0042,0.00045*viewpoint.distance_to(bubble.global_position))
		if bubble.visible and bubble.text!=r.say: bubble.text = r.say
		poses[n] += dt
		if d<450 or poses[n]>0.14 or dt==0 or n==1:
			actor.pose(r.act,r.speed,poses[n])
			poses[n] = 0.0

	memories.tick(dt)

func spots() -> void:
	memories.spots()
	for n in actors:
		var r: Dictionary = host.people.all[n]
		if r.p.distance_squared_to(host.feet)>190: continue
		spot("r%02d"%n,"找"+Roster.call_name(n)+"说话",r.p+Vector3.UP*1.29,0.49,host.people.location(n),-0.12)

func use(id: String,_hold: bool) -> void:
	if id.begins_with("memory_"):
		memories.open(int(id.right(2)))
		return
	var n := int(id.substr(1))
	var row: Array = Roster.TALK[n]
	var previous: Dictionary = diary.state.people.get(id,{})
	var header: String = row[4]
	if previous.get("day",diary.state.day)<diary.state.day:
		header = row[11]+"\n"+row[4]
	if n==1 and host.sites.pond.dog.data.splash_day==diary.state.day-1 and diary.state.day>1:
		header="大黄托我问问，今天还得下水不？\n"+header
	var choices := []
	for j in 3: choices.append([row[5+j*2],_respond.bind(n,j)])
	if n==1 and host.sites.pond.dog.data.owner=="dog":
		choices.append(["帮我喊一声大黄",_hail])
	if host.sites.has("market"):
		var thing: String = host.sites.market.give_owner(n)
		if n==3: choices.append(["想问问旧物箱的事",host.sites.market.helpers.talk])
		if thing!="": choices.insert(0,["还给您"+thing,host.sites.market.handback.bind(n,thing)])
	choices.append(["您忙，我先走了",host.ui.dismiss])
	host.menu("talk",Roster.caption(n),header,choices,host.people.location(n))

func _hail() -> void:
	host.ui.dismiss()
	if host.sites.pond.dog.look_back(host.people.all[1].p):
		host.guide.follow_dog()
		host.tell("大黄回头了。绕到它前面接住甘蔗！","bird")
	else: host.tell("它这会儿忙着呢，等一等。")

func _respond(n: int,j: int) -> void:
	var row: Array = Roster.TALK[n]
	var id := "r%02d"%n
	var reply: String = row[6+j*2]
	var old: Dictionary = diary.state.people.get(id,{})
	diary.meet(id,row[5+j*2],0 if old.get("day",0)==diary.state.day else 2)
	host.people.react(n,"",1.3,"talk",host.feet)
	if n==1 and close(Vector3(6,0,4),3):
		host.people.react(1,"",1.3,"read")
		host.people.all[1].yaw = PI
		if j==0: host.sites.square.use("assist",false)
	diary.save()
	host.menu("reply",row[1],reply,[["回头见",host.ui.dismiss],["再问一句",use.bind(id,false)]],"记在了旅行本上   /   "+host.people.location(n))
