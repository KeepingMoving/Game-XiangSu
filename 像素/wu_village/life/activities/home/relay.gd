extends RefCounted
## H04 复用公厨抛物线、相对下穿与一次改向。空格只在弹过之后接住原来那颗。
const Flight = preload("../delivery/flight.gd")
const View = preload("meal_view.gd")
var home
var host
var flight := Flight.new()
var state := ""
var shot := {}
var date := {}
var balance := 0.0
var from := Vector3.ZERO
var trace := PackedVector3Array()

func _init(site) -> void:
	home=site
	host=home.host

func start() -> void:
	if state!="" or home.data.given or not host.item().is_empty() or host.locked!="": return
	if not home.visit.eligible("H04",home.present(),true):
		home.say("阿柚和笑禾得先入座。")
		return
	home.data.work+=1
	host.locked="home"
	state="drop"
	balance=0
	if home.data.date=="": home.data.date=host.diary.identity("枣")
	date={"uid":home.data.date,"light":true,"cool":true,"miss":false,"leaf":false,"cat":false}
	host.diary.save()
	shot={"p":View.START,"v":Vector3(-3.74,0.86,0.05),"bounce":false,"time":0.0,"relay":false}
	home.say("等荷叶弹一下，再按空格。","click")

func stop() -> void:
	if host.locked=="home": host.locked=""
	state=""
	shot.clear()
	date.clear()
	trace.clear()
	home.view.fruit.position=View.BOWL-Vector3.UP*0.078 if home.data.given else View.START

func _will_miss() -> bool:
	var top: float = shot.v.y*shot.v.y+32.0*(shot.p.y-View.BOWL.y)
	if top<=0.0: return true
	var time: float = (shot.v.y+sqrt(top))/16.0
	if time<=0: return true
	var crossing: Vector3 = shot.p+shot.v*time-Vector3.UP*8.0*time*time
	return flight.horizontal(crossing,View.BOWL)>0.58

func catch_once() -> void:
	if state!="drop": return
	if not shot.bounce:
		home.say("还没弹呢。")
		return
	var cat: Vector3 = host.sites.square.cat.position+Vector3.UP*0.54
	if not flight.can_relay(shot,date,cat,host.focus.clear_line(cat,shot.p)): return
	date.miss=_will_miss()
	date.cat=true
	state="caught"
	host.press.clear()
	from=shot.p
	host.eye.tilt=minf(0.055,host.eye.tilt)
	home.say("阿柚接住了。左键对着檐碗把枣送过去。","cat",4.3)

func _aim() -> Dictionary:
	var target: Vector3 = host.eye.aim_near(host.cursor,View.BOWL,0.58)
	if host.eye.visible_at(View.BOWL) and host.eye.screen(View.BOWL).distance_to(host.cursor)<60:
		target=View.BOWL
	return flight.launch(from,target,2)

func release() -> void:
	if state!="caught": return
	shot=_aim()
	state="pass"
	host.gesture("throw",0.39)
	host.audio.play_cue("spring")

func _integrate(step: float) -> void:
	var a: Vector3=shot.p
	var b: Vector3=a+shot.v*step-Vector3.UP*8*step*step
	shot.time+=step
	shot.v.y-=16*step
	shot.p=b
	if state=="drop" and not shot.bounce:
		var mat: Vector3=home.view.leaf.position+Vector3.UP*0.09
		var u:=flight.cross(a,b,mat,mat,0.93)
		if u>=0 and home.data.raised:
			shot.p=a.lerp(b,u)
			shot.bounce=true
			date.leaf=true
			shot.v=Vector3(shot.v.x*0.64,13.28,shot.v.z*0.64)
			host.sites.delivery.view.leaf.laugh()
			host.audio.play_cue("spring")
			home.say("弹起来了！    空格喊阿柚","",1.14)
			return
	if state=="pass" and shot.relay and date.uid==home.data.date and date.leaf and date.cat and flight.cross(a,b,View.BOWL,View.BOWL,0.58)>=0:
		home.data.given=true
		home.data.passed=date.duplicate()
		home.data.passed.day=host.diary.state.day
		home.data.passed.turn=home.visit.data.turn
		stop()
		host.audio.play_cue("accept")
		return
	if b.y<0.035 or shot.time>3:
		stop()
		home.say("枣滚回桌上了。挪一挪荷叶，再试。","knock")

func tick(dt: float) -> void:
	if state=="":
		home.view.fruit.position=View.BOWL-Vector3.UP*0.078 if home.data.given else View.START
		return
	if not home.close(home.TABLE,9) or home.data.kit!="leaf" or not home.visit.eligible("H04",home.present(),true):
		stop()
		return
	if state=="caught":
		home.landings.G01=from-Vector3.UP*0.81
		host.hud.hint="左键    点檐碗二传    ·    R 收回"
		if host.press.aiming():
			trace=PackedVector3Array()
			var path:=_aim()
			for n in 31:
				var t:=n*0.036
				trace.append(from+path.v*t-Vector3.UP*8*t*t)
		return
	balance+=dt
	while balance+0.0000001>=Flight.STEP and state!="":
		balance-=Flight.STEP
		_integrate(Flight.STEP)
	if state!="":
		home.view.fruit.position=shot.p
		home.view.fruit.rotation.x+=dt*8

func draw(h) -> void:
	if state!="caught" or not host.eye.visible_at(View.BOWL): return
	var p: Vector2=host.eye.screen(View.BOWL)
	h.draw_circle(p,27,h.Yellow,false,3,true)
	if not host.press.aiming(): return
	for q in trace:
		if host.eye.visible_at(q): h.draw_circle(host.eye.screen(q),3,h.Cream)
