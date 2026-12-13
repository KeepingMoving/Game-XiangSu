extends "site.gd"
const Talents = preload("../domain/talents.gd")
const RELEASE:=2.0
const FALL_TIME:=sqrt(2.0*RELEASE/preload("updraft.gd").GRAVITY)
const TIPS := [
	"","朝前闪六米，五秒内能再来一次。","空格升，Ctrl 降，五秒后缓缓落地。","五只鸡排队，再按能叫回来。",
	"前方落下一片阴凉，八秒内还能挪一次。","把十秒内刚敲的铃、推的板再做一遍。","前方垫一卷钢，能站人、压板。",
	"六秒内响三次，附近八米一起听。","把面前一件可借的大件带走，再按放下。"
]
var talent
var cloud: Node3D
var flock: Array[Node3D] = []
var shade: Node3D
var coil: Node3D
var solid: StaticBody3D
var trumpet: Node3D
var beat: Node3D
var clock := 0.0
var descending := false
var started := 0.0
var _red: Node3D
var _blocked := 0.0

func initial() -> Dictionary:
	return {"flight":0.0,"takeoff":0.0,"flock":0.0,"shade":0.0,"roll":0.0,"speaker":0.0,
		"flock_at":Vector3.ZERO,"shade_at":Vector3.ZERO,"roll_at":Vector3.ZERO,"speaker_at":Vector3.ZERO,
		"next":0.0,"echo":{},"echo_left":0.0,"boost":0.0,"egg":0}

func build() -> void:
	talent = Talents.new(diary)
	data.merge({"fall":0.0,"press":false})
	_red = Model.root(self,Vector3.ZERO,"Unsafe")
	for i in 5:
		Model.cube(_red,Vector3((i-2)*0.43,0.069,0),Vector3(0.032,0.03,1.86),"e3472e",0.72)
		Model.cube(_red,Vector3(0,0.069,(i-2)*0.43),Vector3(1.86,0.03,0.032),"e3472e",0.72)
	_red.hide()
	cloud = Model.blocks(self,Vector3.ZERO,"Cloud",[
		[0,-12,0,142,15,67,"afe7e5"],[-20,-7,0,80,14,84,"f1ffff"],[47,-6,-5,44,19,46,"d6fbff"]])
	for i in 5:
		var hen := Model.blocks(self,Vector3.ZERO,"Hen%d"%i,[
			[0,23,0,28,28,32,["ffd67b","fbfaf1","ce783c","ffe6a5","ae4c28"][i]],
			[0,39,-12,19,21,21,"fff4c9"],[0,52,-12,9,6,13,"c9321b"],
			[0,36,-25,9,6,8,"ff9d32"],[-8,41,-22,4,5,4,"331d1c"],[8,41,-22,4,5,4,"331d1c"],
			[-7,5,0,4,12,5,"de8a37"],[7,5,0,4,12,5,"de8a37"],[0,32,15,8,21,10,"834525"]])
		flock.append(hen)
	shade = Model.root(self,Vector3.ZERO,"Shade")
	Model.cube(shade,Vector3.UP*0.035,Vector3(3,0.012,3),"253442",0,0.48)
	Model.cube(shade,Vector3.UP*3.7,Vector3(3,0.1,3),"5c967e",0,0.66)
	for i in 6: Model.cube(shade,Vector3((i-2.5)*0.5,3.58,1.47),Vector3(0.42,0.2,0.08),"e9d996")
	coil = Model.root(self,Vector3.ZERO,"BorrowedRoll")
	Model.dish(coil,Vector3.UP*0.68,0.95,0.95,1.36,"626c73")
	for i in 6: Model.hoop(coil,Vector3.UP*1.37,0.42+0.1*i,0.082,"94a8a6")
	for i in [-1,1]: Model.cube(coil,Vector3(0.52*i,1.37,0),Vector3(0.085,0.05,1.7),"b6693c")
	solid = Model.body(coil,Vector3.UP*0.67,Vector3(1.56,1.34,1.56))
	trumpet = Model.root(self,Vector3.ZERO,"Speaker")
	Model.cube(trumpet,Vector3.UP*0.8,Vector3(0.09,1.6,0.09),"553728")
	Model.dish(trumpet,Vector3.UP*1.7,0.42,0.11,0.59,"c64423").rotation.x = 1.23
	beat = Model.hoop(trumpet,Vector3.UP*0.09,1,0.04,"ffd46e",0.5)
	tick(0.0)

func choose() -> void:
	var options := []
	for i in range(1,9):
		if talent.ready(i): options.append([Catalog.SIGNS[i],equip.bind(i)])
	var a: int = diary.state.signs[diary.state.active]
	host.menu("charms","槐树下的本事","手里是「"+Catalog.SIGNS[a]+"」。"+TIPS[a]+"\n点一张替换主签，副签用 X 换到手里。",options,"三签免费    ·    其余五种在小卖部慢慢挑")

func equip(n: int) -> void:
	if not talent.equip(n):
		host.ui.dismiss()
		say("先把蛇皮袋里的东西放下。")
		return
	host.ui.dismiss()
	diary.save()
	say("F    "+Catalog.SIGNS[n]+"    "+TIPS[n],"paper",5)

func swap() -> void:
	if not talent.data.bundle.is_empty(): say("袋子装满了，先按 F 放下。"); return
	diary.state.active = 1-diary.state.active
	var n: int = diary.state.signs[diary.state.active]
	say(Catalog.SIGNS[n]+"    "+TIPS[n],"paper")

func remaining() -> float:
	var i: int = diary.state.signs[diary.state.active]
	return 0.0 if talent.again(i) else talent.left(i)

func _free(pos: Vector3) -> bool:
	if not host.paths.walkable(pos) or pos.y< -0.1: return false
	for n in host.people.all:
		if host.people.all[n].p.distance_to(pos)<1.3: return false
	if host.sites.has("home") and pos.distance_to(host.sites.home.TABLE)<1.15: return false
	return true

func _under(pos: Vector3) -> bool:
	if host.feet.distance_to(pos)<1.12: return true
	for r in host.people.all.values():
		if r.p.distance_to(pos)<1.24: return true
	if host.sites.pond.dog.data.at.distance_to(pos)<1.34: return true
	var guests: Array = host.sites.home.seats.guest.values() if host.sites.has("home") else [host.sites.square.cat,host.sites.delivery.view.leaf.frog]
	for guest in guests:
		if guest.global_position.distance_to(pos)<1.04: return true
	return false

func cast() -> void:
	var n: int = diary.state.signs[diary.state.active]
	if remaining()>0:
		say("这张签还要歇 %d 秒。"%ceili(remaining()))
		return
	var dir: Vector3 = host.controls.direction()
	if dir==Vector3.ZERO: dir = Vector3.FORWARD.rotated(Vector3.UP,host.eye.yaw)
	var target: Vector3 = host.feet+dir*([0,6,0,2,2.4,0,2.2,1.5,1.4][n])
	var plate := false
	if n==6:
		var pit = host.sites.crater
		if pit.plate_at().is_finite():
			target = pit.plate_at()
			plate = true
		else:
			if host.feet.y < -0.3 and not pit.can_impact(target):
				say("先在板端架好，再压钢卷。")
				return
			target.y = pit.surface_at(target)
	else: target.y = 0
	var ok := true
	match n:
		1: ok = _free(target) and host.feet.distance_to(target)<=6.01
		2: ok = host.player.is_on_floor() and host.feet.y>=-0.1 and not host.item().get("heavy",false) and not host.controls.driving
		3: ok = talent.again(3) or _free(target)
		4,7: ok = _free(target)
		5: ok = data.echo_left>0 and host.sites.has(data.echo.get("owner",""))
		6:
			ok = (_free(target) or host.sites.crater.can_impact(target)) and not _bearing() and not _under(target)
			if not ok:
				_blocked = 1.7
				_red.position = target
				if plate:
					say("脚太靠近板端。先按 Esc，退半步再架板。","knock")
					return
		8: ok = host.locked=="" and host.item().is_empty() and _bundle(target)
	var repeat: bool = talent.again(n)
	if not talent.try_use(n,ok):
		say("这里使不上。"+TIPS[n],"knock")
		return
	match n:
		1:
			host.player.position = target
			host.controls.velocity_y = 0
			say("借过！" if repeat else "五秒内还能再借过一次。","spring")
		2:
			data.takeoff = host.feet.y
			data.flight = 5.0
			started = 0.38
			say(TIPS[n],"spring")
		3:
			data.flock = 0.0 if repeat else 5.0
			data.flock_at = target
			say("散会！" if repeat else "咕咕，排成一列。","bird")
		4:
			data.shade = 20.0
			data.shade_at = target
			say("阴凉落下了。","paper")
		5: host.sites[data.echo.owner].replay(data.echo.id)
		6:
			data.roll = 15.0
			data.roll_at = target
			data.press = plate
			data.fall = FALL_TIME
			say("钢卷能垫脚十五秒。","drop")
		7:
			data.speaker = 6.0
			data.speaker_at = target
			data.next = 4.0
			say("附近的伙伴都听得见了。","ratchet")
	diary.save()

func _bundle(at: Vector3) -> bool:
	var bag: Dictionary = talent.data.bundle
	if bag.is_empty():
		for key in host.sites:
			var site = host.sites[key]
			if site.has_method("lend"):
				var cargo: Dictionary = site.lend()
				if cargo.is_empty(): continue
				bag.merge(cargo)
				bag.owner = key
				say("装好了。再按 F 放下。","paper")
				return true
	elif _free(at) and host.sites[bag.owner].unpack(bag,at):
		bag.clear()
		say("放稳了。","drop")
		return true
	return false

func _bearing() -> bool:
	return data.roll>0 and Vector2(host.feet.x-data.roll_at.x,host.feet.z-data.roll_at.z).length()<1.15 and host.feet.y-data.roll_at.y>0.8

func recall_birds(origin: Vector3) -> void:
	if data.flock>0 and data.flock_at.distance_to(origin)<=8.0:
		data.flock=0.0

func remember(owner: String,id: String) -> void:
	data.echo = {"owner":owner,"id":id}
	data.echo_left = 10.0

func tick(dt: float) -> void:
	talent.update(dt)
	clock += dt
	started -= dt
	if _bearing() and data.roll<=dt and dt>0:
		if data.roll_at.y< -0.2: host.sites.crater.recover()
		else: host.move_to(host.paths.near(data.roll_at,[data.roll_at],1.9))
	for field in ["shade","roll","flock","speaker","flight","echo_left","boost"]:
		data[field] = maxf(0,data[field]-dt)
	shade.visible = data.shade>0
	shade.position = data.shade_at
	_blocked = maxf(0.0,_blocked-dt)
	_red.visible = _blocked>0.0
	if data.fall>0.0:
		data.fall = maxf(0.0,data.fall-dt)
		if data.fall<=0:
			if _under(data.roll_at):
				data.roll=0
				say("有人走过，钢卷先收了。")
			else:
				var pit = host.sites.crater
				pit.impact(data.roll_at,RELEASE)
				if not data.press: data.roll_at.y=pit.surface_at(data.roll_at)
				host.audio.play_cue("drop")
				diary.save()
	coil.visible = data.roll>0
	var t: float = FALL_TIME-data.fall
	coil.position = data.roll_at+Vector3.UP*maxf(0.0,RELEASE-0.5*preload("updraft.gd").GRAVITY*t*t)
	solid.collision_layer = 1 if coil.visible and data.fall<=0 and not data.press else 0
	if data.speaker<=data.next+0.000001 and data.next>=0 and trumpet.visible and dt>0:
		recall_birds(data.speaker_at)
		for s in host.sites.values():
			if s.has_method("pulse"): s.pulse(data.speaker_at,true)
		data.next -= 2.0
		host.audio.play_cue("knock")
	trumpet.visible = data.speaker>0
	trumpet.position = data.speaker_at
	beat.scale = Vector3.ONE*(0.05+4*fmod(6-data.speaker,2.0))
	cloud.visible = data.flight>0 or descending
	cloud.position = host.feet
	host.controls.speed_factor = 1.30 if data.boost>0 else 1.0
	for i in flock.size():
		var bird := flock[i]
		bird.visible = data.flock>0
		if bird.visible:
			bird.position = data.flock_at+Vector3((i-2)*0.64,absf(sin(9*clock+i))*0.07,0)
			bird.rotation.y = clock*0.16+0.23*sin(clock*2+i)

func motion(velocity: Vector3,dt: float) -> Vector3:
	if data.flight>0:
		var lift := float(host.controls.keys.has(KEY_SPACE) or started>0)-float(host.controls.keys.has(KEY_CTRL))
		velocity.y = clampf(lift*4.0,-4,maxf(0,(data.takeoff+6-host.feet.y)/dt))
		host.controls.velocity_y = 0.0
		descending = true
	elif descending:
		velocity.y = -2.0
		host.controls.velocity_y = -2.0
		if host.player.is_on_floor(): descending = false
	return velocity

func spots() -> void:
	if data.flock>0: spot("hen","摸一摸鸡",flock[2].position+Vector3.UP*0.34,0.6,"每天第一枚蛋能跑快一点。")

func use(_id: String,_hold: bool) -> void:
	if data.egg==diary.state.day: say("今天已经收过蛋了。","bird"); return
	data.egg = diary.state.day
	data.boost = 30.0
	say("鸡蛋趁热吃，脚步快了三成。","bird")
