extends "../site.gd"
const Salvage = preload("salvage.gd")
const Scenery = preload("../stories/story_props.gd")
const SHOP := Vector3(-35.87,1.26,-20.13)
const STATION := Vector3(4.61,1.98,-93.10)
const GARAGE := Vector3(71.41,0,-34.45)
const FAVORS := {"pins":["收一篮夹子",Vector3(-18.6,0.8,26.71),3],"cooler":["给摊上添凉水",Vector3(-35.25,0.84,-23.66),5],
	"dozen":["给吴婶捎一份糖",Vector3(28.86,0.83,-15.69),4]}
var boxes: Salvage
var helpers
var haze=preload("heat_haze.gd").new()
var _holes := []
var bike: Node3D
var basket: Node3D
var fan: Node3D
var goose: Node3D
var _old := {}
var _scattered := {}
var _steer := 0.0
var _grips: Node3D
var _time := 0.0
var _breeze := []
var parcel: Node3D
var boot
var wake
var _edge_warning := 0.0

func initial() -> Dictionary:
	return {"vehicle":GARAGE,"gust":0.0,"wait":0.0,"geese":0.0,"ice":0.0,"sample":0,
		"hat":false,"angle":0.0,"box":Vector3.INF,"supplies":{}}

func build() -> void:
	boxes = Salvage.new(diary)
	haze.name="HeatHaze"
	add_child(haze)
	haze.setup(host,data)
	for n in boxes.BOXES:
		var at: Vector3 = boxes.BOXES[n][0]
		var colour := "62876b" if n==17 else "bb8148"
		var shell := Model.blocks(self,at,"OldBox%d"%n,[
			[0,36,0,87,72,72,colour],[0,5,0,90,8,74,"76502c"],[0,65,0,91,6,76,"88572f"],
			[0,37,37,62,27,4,"efc47d"],[0,38,40,28,6,2,"994323"]])
		_old[n] = Model.blocks(shell,Vector3(0,0.71,-0.39),"Lid",[[0,3,41,94,7,82,colour],[0,9,70,19,7,6,"7f4937"]])
		Model.label(shell,Vector3(0,0.97,0),"旧物","fcdd97",0.57)
	for id in FAVORS:
		_scattered[id] = Model.blocks(self,FAVORS[id][1],"Handy",[
			[0,-43,0,15,74,15,"6f422b"],[0,-7,0,56,14,52,"af723e"],[0,4,0,45,11,39,"e4bc78"],[-6,15,-4,18,18,24,"d9b41e"],[14,15,9,12,31,13,"459f94"]])
		Model.shadow(_scattered[id]).position.y = -0.73
		Model.blocks(self,FAVORS[id][1]+Vector3.LEFT*1.45,"Tray",[
			[0,-43,0,15,74,15,"694731"],[0,-8,0,66,10,52,"ba925f"],[0,0,0,51,7,45,"53939c"],
			[-27,4,0,5,7,49,"efeee0"],[27,4,0,5,7,49,"efeee0"],[0,4,22,53,7,5,"eee2d2"],[0,4,-22,53,7,5,"eee2d2"]])
	parcel = Model.blocks(self,Vector3.ZERO,"Carry",[[0,0,0,36,28,38,"ce7843"],[0,13,0,36,6,41,"f5bc5a"],[0,25,0,17,23,16,"50868c"]])
	_mount()
	boot=preload("carrier.gd").new(self)
	wake=preload("wake.gd").new(self)
	if data.get("riding",false):
		var pos:Vector3=boot.exit_at(1)
		if pos.is_finite():
			host.player.position=pos
			host.player.last_safe=pos
			diary.state.position=pos
		else:
			host.controls.driving=true
			host.locked=code
		data.riding=host.controls.driving
		data.gust=0.0
	var north:=Model.signpost(self,STATION-Vector3.UP*1.25,"折路班车",1.47,-0.89)
	Model.cube(north,Vector3(0,-0.41,0),Vector3(0.105,0.89,0.115),"745233")
	Model.signpost(self,Vector3(GARAGE.x-1.12,0,GARAGE.z),"免费借车",1.46)
	fan = Model.root(self,Vector3.ZERO,"CoolingFan")
	Model.dish(fan,Vector3.UP*0.035,1.12,1.11,0.023,"212b32",0,0.57)
	Model.hoop(fan,Vector3.UP*0.056,0.88,0.08,"dcc474")
	for i in 7:
		_holes.append(Model.dish(fan,Vector3(0.57*sin(i*TAU/7),0.06,0.57*cos(i*TAU/7)),0.077,0.077,0.01,"fcd989",0.36))
	basket = Model.blocks(self,Vector3.ZERO,"KittenBox",[
		[0,15,0,93,30,75,"a26440"],[0,32,0,86,5,70,"efaa64"],[0,69,-36,96,84,6,"b87239"],
		[0,64,-32,12,76,5,"edbe76"],[-44,45,0,7,84,76,"c58248"],[44,45,0,7,84,76,"d39651"],
		[0,46,34,89,21,5,"df9949"],[0,43,38,35,11,5,"fbd784"]])
	goose = Scenery.goose(self,Vector3.ZERO)
	helpers=preload("helpers.gd").new(self)
	for i in 8: _breeze.append(Model.cube(self,Vector3.ZERO,Vector3(0.045,0.052,0.48),"b4fafa",0.49,0.56))
	tick(0.0)

func _mount() -> void:
	bike = preload("../../companions/trike.gd").new()
	add_child(bike)
	bike.name="Trike"
	bike.position=data.vehicle
	bike.rotation.y=data.get("heading",0.0)
	data.merge({"heading":0.0,"travel":0.0})
	_grips=bike.find_child("Handlebars",true,false)
	Model.shadow(bike,0.87,1.11)

func on_shift(new_day: bool) -> void:
	if new_day:
		helpers.new_day()
		boxes.dawn()

func _quick() -> String:
	return diary.state.prefs.get("quick","")

func tick(dt: float) -> void:
	_time += dt
	var drive: bool = host.controls.driving
	var guest: Node3D = host.sites.people.visitor
	var turn := 0.0
	if drive:
		data.travel+=data.vehicle.distance_to(host.feet)
		data.vehicle = host.feet
		turn=clampf(angle_difference(bike.rotation.y,guest.rotation.y)*4.0,-1.0,1.0)
		bike.rotation.y = guest.rotation.y
		data.heading=bike.rotation.y
		guest.position = host.feet+Vector3(0,0.41,-0.34).rotated(Vector3.UP,bike.rotation.y)
		host.hud.hint = "三轮车    E 下车"
		if diary.state.owned.has("T08"):
			host.hud.hint+="     "+("尾风 %.1f 秒"%data.gust if data.gust>0 else "再等 %.1f 秒"%data.wait if data.wait>0 else "Shift 加速送风")
	bike.position = data.vehicle
	_steer=move_toward(_steer,turn,dt*5.0)
	bike.move(data.travel,_steer,drive and data.gust>0)
	if drive:
		guest.show_stool(false)
		guest.hold_bars(_grips.to_global(Vector3(-0.286,0.09,0.024)),_grips.to_global(Vector3(0.286,0.09,0.024)))
	goose.visible = data.geese>0
	basket.visible = data.box.is_finite()
	if basket.visible: basket.position = data.box
	fan.visible = data.hat
	if data.hat:
		fan.position = shadow_at()
		fan.rotation.y=data.angle
	haze.step(dt,wind_blocked)
	for n in _old:
		var lid: Node3D = _old[n]
		lid.rotation.x = lerpf(lid.rotation.x,-1.12 if boxes.data.searched.has(n) else 0.0,minf(1,dt*4))
	parcel.visible = holds("parcel")
	if parcel.visible:
		parcel.position = bike.to_global(Vector3(0.32 if boot.contents.seats else 0.0,0.74,0.83 if boot.contents.cargo else 0.53)) if drive else host.feet+Vector3(0,1.05,-0.55).rotated(Vector3.UP,guest.rotation.y)
	helpers.tick(dt)
	for key in _scattered:
		_scattered[key].visible = available(key) and not (helpers.page.back and helpers.page.bring==key)
	for key in ["geese","ice","wait","gust"]: data[key] = maxf(0.0,data[key]-dt)
	for i in _breeze.size():
		_breeze[i].visible = data.gust>0 or (data.ice>0 and host.controls.keys.has(KEY_SHIFT))
		if _breeze[i].visible:
			var offset := Vector3(sin(i*22.5)*0.56,0.78+cos(i*6.7)*0.51,1.01+fmod(_time*4.7+i*0.5,2.6))
			_breeze[i].position = host.feet+offset.rotated(Vector3.UP,guest.rotation.y)
			_breeze[i].rotation.y = guest.rotation.y
	if host.sites.pond.dog.guarding(host.feet) and host.hud.hint=="":
		host.hud.hint = "大黄把风    还剩 %d 秒"%ceili(host.sites.pond.dog.data.guard)

func shadow_at() -> Vector3:
	return host.feet+Vector3.FORWARD.rotated(Vector3.UP,data.angle)*1.43

func covers(point: Vector3) -> bool:
	return data.hat and shadow_at().distance_to(point)<0.97

func wind_blocked(a: Vector3,b: Vector3) -> bool:
	if not data.box.is_finite(): return false
	var extents:=Vector3(0.54,0.63,0.48)
	var box:=AABB(data.box+Vector3.UP*0.59-extents,2*extents)
	return box.intersects_segment(a,b)!=null

func motion(v: Vector3,dt: float) -> Vector3:
	_edge_warning=maxf(0.0,_edge_warning-dt)
	if host.controls.driving:
		var speed := 16.0 if data.gust>0 and diary.state.owned.has("T08") else 10.0
		var floor_motion:=Vector3.UP*minf(0.0,v.y)
		var dir:Vector3=host.controls.direction()
		if dir==Vector3.ZERO: return floor_motion
		if not boot.clear_ahead(dir,speed*dt):
			if _edge_warning<=0.0:
				say("留一点刹车的地方。转弯，或按 E 下车。","knock")
				_edge_warning=3.0
			return floor_motion
		return dir*speed+floor_motion
	return v

func available(tag:String)->bool:
	return data.supplies.get(tag,0)!=diary.state.day and host.item().get("task","")!=tag and not boot.carries(tag)

func spots() -> void:
	if host.controls.driving: return
	if data.box.is_finite():
		spot("pack_box","折起纸箱",data.box+Vector3.UP*0.73,0.55,"收好就不挡风了。")
	spot("shop","在小卖部换东西",SHOP,0.77,"只花余额，院子等级不变。",0.19)
	if host.detail.anchors.has("ice"):
		spot("freezer","尝一口冰棍",host.detail.anchors.ice,0.53,"村口每天一份。正店在 B002。")
	spot("station","搭折路车",STATION,0.62,"摸过站牌的地方可以直达。")
	spot("trike","免费借三轮",bike.to_global(Vector3(0,1.08,-0.28)),0.83,"车尾能装货或请人搭车。E 下车。",0.42)
	spot("boot","查看车斗",bike.to_global(boot.STAND),0.45,"两个人或三件货物，一个人还能捎一件。",-0.56)
	for n in boxes.BOXES:
		var details: Array = boxes.BOXES[n]
		spot("old"+str(n),"查看旧物" if boxes.data.searched.has(n) else "看标签 · 长按翻找",details[0]+Vector3.UP*0.82,0.55,details[1]+"，保持不动一会儿。")
	for k in FAVORS:
		if available(k) and not holds("parcel") and not (helpers.page.back and helpers.page.bring==k):
			spot("favor_"+k,FAVORS[k][0],FAVORS[k][1],0.38,"把东西递到旁边的托盘。")
	if holds("parcel"):
		var tag: String=host.item().get("task","")
		if tag in FAVORS and host.item().get("uid","")=="parcel:"+tag:
			spot("handoff","把东西放稳",FAVORS[tag][1]+Vector3.LEFT*1.45,0.54,"贴着筐边放。",0.22)

func use(id: String,hold: bool) -> void:
	if id.begins_with("old"):
		var n := int(id.substr(3))
		if boxes.data.searched.has(n):
			say("今天翻过了，明天再来。"); return
		if not hold and not diary.state.prefs.get("touch",false):
			say(boxes.BOXES[n][1]+"    站稳后按住 E 1.2 秒翻找。","paper")
			return
		_scavenge(n)
		return
	if id.begins_with("favor_"):
		var tag := id.trim_prefix("favor_")
		if not available(tag) or (helpers.page.bring==tag and helpers.page.back): return
		if take("parcel",FAVORS[tag][0],"parcel:"+tag,{"task":tag}):
			say("往左手边走一点，把它放上托盘。")
		return
	match id:
		"handoff": _give()
		"boot": boot.inspect()
		"trike":
			if boot.waiting():
				say("等客人坐稳再走。"); return
			if not host.item().is_empty() and not boot.can_transport(1):
				say("车斗满了，先腾出一个位置吧。"); return
			if host.locked!="" or host.item().get("heavy",false):
				say("先把手里这件交给主人。"); return
			host.move_to(data.vehicle)
			host.sites.people.visitor.rotation.y=bike.rotation.y
			host.controls.driving = true
			data.riding=true
			host.locked = code
			say("车钥匙在座垫下，坐稳咯。","ratchet")
		"station":
			host.sites.stops.touch(host.sites.stops.NORTH)
		"freezer":
			if data.sample!=diary.state.day:
				data.sample = diary.state.day
				data.ice = 30.0
				data.gust_available=true
				say("凉快三十秒，跑起来带风。正店在西北。","accept")
			else: say("今天尝过了。想再吃可以去 B002。")
		"pack_box":
			data.box=Vector3.INF
			if host.sites.square.data.cat_home=="box": host.sites.square.data.cat_home="nest"
			say("收起来了，纸箱还能再摆。","paper")
		"shop": shop()
	diary.save()

func _give() -> void:
	if not holds("parcel"): return
	var task: String = host.item().get("task","")
	if task not in FAVORS or host.item().get("uid","")!="parcel:"+task:
		say("货单认不出来，按 R 先送回原处。")
		return
	var to: Vector3 = FAVORS[task][1]+Vector3.LEFT*1.45
	if not close(to,2.31): say("放在旁边的托盘。"); return
	var remember := func():
		var id := "r%02d"%FAVORS[task][2]
		data.supplies[task] = diary.state.day
		diary.meet(id,FAVORS[task][0],5)
		host.drop()
		diary.news(task,FAVORS[task][0],"多谢搭把手，给你留个位置。",1)
	var gain: int = diary.confirm("favor",FAVORS[task][0],[],remember)
	if gain>=0:
		clear_tray()
		say("已经放好。"+("    +3 工分" if gain>0 else ""),"accept")

func clear_tray()->void:
	if host.hud.guide=="交回托盘": host.guide.track("",Vector3.INF)

func release_item(_throwing: bool) -> void:
	if holds("parcel") and not host.controls.driving: _give()

func recall() -> void:
	if host.controls.driving:
		say("停车按 E，卡住了就按住 R 两秒。")
		return
	if holds("parcel"):
		clear_tray()
		host.drop()
		say("东西送回了原处。")

func _scavenge(n: int) -> void:
	var rows := []
	for i in host.people.all:
		var r: Dictionary = host.people.all[i]
		if i==3 and helpers.page.cover>0 and r.owner==code: continue
		rows.append({"id":"r%02d"%i,"p":r.p+Vector3.UP*1.49,"dir":Vector3.FORWARD.rotated(Vector3.UP,r.yaw)})
	var who := boxes.spotted(rows,host.feet+Vector3.UP*1.06,helpers.visible)
	var guard: bool = host.sites.pond.dog.guarding(boxes.BOXES[n][0])
	var result := boxes.search(n,1.2,host.feet.distance_to(host.controls.pressed_at),true,who,guard)
	if not result.ok: say("没翻成，站稳一点再试。"); return
	var copy: String = result.id+("  ×2" if result.count==2 else "")
	if who!="" and not guard:
		var k := int(who.substr(1))
		host.people.react(k,"找什么呢？",3.0,"talk",host.feet)
		copy += "    "+host.people.title(k)+"看见了。"
		if k==3: copy += "奶奶又塞给你一个馒头。"
	elif guard: copy += "    大黄替你守着。"
	if result.id in Salvage.OWNER: copy += "    失主是"+host.people.title(int(Salvage.OWNER[result.id].substr(1)))
	say(copy,"paper",5.2)

func give_owner(n: int) -> String:
	var id := "r%02d"%n
	for thing in Salvage.OWNER:
		if Salvage.OWNER[thing]==id and diary.state.bag.get(thing,0)>0: return thing
	return ""

func handback(n: int,thing: String) -> void:
	var gain := boxes.give(thing,"r%02d"%n)
	host.ui.dismiss()
	if gain>=0: say("东西认领了，熟悉度回升。"+("   +3 工分" if gain>0 else ""),"accept")

func _park(p:Vector3)->void:
	host.locked=""
	host.controls.driving=false
	data.riding=false
	data.gust=0.0
	host.player.position=p
	host.player.velocity=Vector3.ZERO
	host.player.last_safe=p
	host.controls.velocity_y=0.0
	diary.state.position=p
	diary.save()

func recover()->void:
	if not host.controls.driving: return
	var p:Vector3=boot.exit_at(1)
	if not p.is_finite():
		var near:Vector3=host.paths.near(host.player.last_safe,[data.vehicle],1.8)
		if near.is_finite() and boot.standing(near): p=near
	if not p.is_finite():
		say("这里太挤。挪到宽一点的地方再停。")
		return
	_park(p)
	say("回到路边了，人和货都在车上。","step")

func keypress(k: int) -> bool:
	if host.controls.driving:
		if k==KEY_E:
			var pos: Vector3=boot.exit_at(1)
			if not pos.is_finite() or absf(host.feet.y)>=0.28:
				say("路边挤着呢。换处空地再停。")
				return true
			_park(pos)
			say("三轮停在这儿了。","step")
		if k==KEY_SHIFT and data.wait<=0 and diary.state.owned.has("T08"):
			data.gust = 2.0
			data.wait = 8.0
			host.audio.play_cue("spring")
		return k in [KEY_E,KEY_SHIFT,KEY_SPACE,KEY_Q,KEY_F,KEY_G]
	if k==KEY_G:
		quick()
		return true
	return false

func shop() -> void:
	var v: Dictionary = diary.state
	host.menu("shop","吴家小卖部","可用 %d 工分，累计 %d。\n摊上买的是方便，村里的工具可以先借。"%[v.balance,v.total],
		[["吃食与帮手",wares.bind("C")],["常用工具",wares.bind("T")],["五种本事",wares.bind("A")],["院里摆件",wares.bind("D")]],"永久物品只收一次钱。")

func wares(prefix: String) -> void:
	var opts := []
	for id in Catalog.GOODS:
		if not id.begins_with(prefix): continue
		var row: Array = Catalog.GOODS[id]
		var info := "  ·  已有" if id in diary.state.owned else "    %d 分"%row[1]
		opts.append([row[0]+info,buy_card.bind(id)])
	host.menu("wares","价签   /   余 %d 工分"%diary.state.balance,"点一下看用处，再决定要不要带走。",opts,"需要累计资格的摆件会在价签上注明。",shop)

func buy_card(id: String) -> void:
	var row: Array = Catalog.GOODS[id]
	var ask := "要花 %d 工分，手里有 %d 分。"%[row[1],diary.state.balance]
	if row[2]>0: ask += "  需累计 %d 分。"%row[2]
	host.menu("buy",row[0],row[3]+"。\n"+ask,[["带走",purchase.bind(id)],["再看看",wares.bind(id.left(1))]],"买走后按 G 取用。",wares.bind(id.left(1)))

func purchase(id: String) -> void:
	host.ui.dismiss()
	if diary.buy(id):
		diary.state.prefs.quick = id
		diary.save()
		say("收下"+Catalog.GOODS[id][0]+"。按 G 取用。","accept")
	else: say("已经有了，或工分还不够。没有扣款。","knock")

func quick() -> void:
	var id := _quick()
	var bag: Dictionary = diary.state.bag
	var label: String = Catalog.GOODS[id][0] if id in Catalog.GOODS else id
	if not diary.state.owned.has(id) and bag.get(id,0)<1:
		host.guide.bag()
		return
	var dog = host.sites.pond.dog
	var ok := true
	var at: Vector3 = host.feet+Vector3.FORWARD.rotated(Vector3.UP,host.eye.yaw)*1.5
	match id:
		"C01":
			dog.guard()
			if not dog.guarding(host.feet): label="火腿肠，大黄正往这儿跑，等它到身边再翻"
		"C02": helpers.feed()
		"C03":
			if host.sites.pond.line.data.light: ok = false
			else: host.sites.pond.line.data.light = true
		"C04":
			data.ice=30.0
			data.gust_available=true
		"T01": ok=dog.call_back()
		"T02":
			if not data.hat:
				data.angle=host.eye.yaw
				data.start=host.eye.yaw
				data.hat=true
				data.turns=0
			else:
				data.turns=data.get("turns",0)+1
				data.angle=data.get("start",0.0)+data.turns*PI/2
				if data.turns>=4:
					data.hat=false
					label="竹筛帽，已经收好"
		"T03":
			var which := 0
			var best := INF
			for i in 3:
				var gap: float = host.feet.distance_to(host.sites.delivery.bowls[i].position)
				if gap<best: which=i; best=gap
			if best>9.0: ok=host.sites.has("crater") and host.sites.crater.widen()
			else:
				host.sites.delivery.data.wide=which
				if host.sites.has("crater"): host.sites.crater.data.wide=-1
		"T04":
			if not host.paths.walkable(at) or not host.focus.clear_line(host.feet+Vector3.UP,at+Vector3.UP*0.5):
				say("纸箱没摆下。换个空地方再试。")
				return
			data.box = at
			if host.sites.square.data.cat_home not in ["yard","quiet","busy"] and host.sites.delivery.state=="free":
				host.sites.square.data.cat_home = "box"
				host.sites.square.data.cat_at = at+Vector3.UP*0.35
		"T05":
			host.sites.parking.data.chalk=true
			host.guide.track("画个车位",Vector3(30,0,10))
		"T08":
			host.guide.track("借三轮",GARAGE)
		"T09":
			host.guide.map()
			return
		_:
			if id.begins_with("A"): host.sites.skills.equip(int(id.substr(1))); return
			if id.begins_with("D"):
				if host.sites.has("home"): host.sites.home.decorate(id)
				return
			if id in Salvage.OWNER: host.guide.friend_card(int(Salvage.OWNER[id].substr(1))); return
			host.guide.bag()
			return
	if not ok: say("这里暂时用不上，先收好。"); return
	if id.begins_with("C"):
		bag[id]-=1
		if bag[id]==0: bag.erase(id)
	diary.save()
	say("已用上"+label+"。","accept")
