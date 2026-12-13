extends Node3D
## 金梳听见的是发声处。短铃、长铃只走一次。小鸡实走到墙脚后才算让路。
const M=preload("../../scenery/shapes.gd")
const Flight=preload("../delivery/flight.gd")
const RADIUS:=8.0
const FAMILY:=Vector3(38.26,0,-8.01)
const LANE:=Vector3(36.98,0,-11.96)
const COOP:=Vector3(37.62,0,-8.54)
const EXIT:=Vector3(31.61,0,-7.40)
var chicks: Array[Node3D]=[]
var echoes: Array[Node3D]=[]
var egg: Node3D
var site
var d: Dictionary
var _pulse:=1.0
var _count:=0
var _age:=0.0

func setup(source) -> void:
	site=source
	d=site.data
	d.merge({"bell_wait":0.0,"heard":0,"quarter":d.turns%4,"crowd":false,"egg_at":Vector3.INF,"egg_t":0.0,
		"egg_vel":Vector3.ZERO,"egg_day":0,"egg_turn":false,"nest_spot":false,"rhythm":false})
	for i in 4:
		var c:=M.blocks(self,_perch(i),"Chick%d"%i,[
			[0,19,0,34,26,32,"f7ce54" if i%2 else "fff3ba"],[0,31,6,28,19,25,"ffdc6b"],
			[-10,34,18,4,5,4,"3b3737"],[10,34,18,4,5,4,"3b3737"],[0,28,22,9,5,8,"e98337"],
			[0,44,3,10,9,12,"d95530"],[-8,4,1,5,10,6,"d6772f"],[8,4,1,5,10,6,"d6772f"],
			[-17,18,-2,6,12,21,"e9ad42"],[17,18,-2,6,12,21,"e9ad42"]])
		M.shadow(c,0.17,0.21)
		chicks.append(c)
	for i in 2:
		var rim:=M.hoop(self,Vector3.ZERO,1,0.036,"ffef97" if i else "f5b345",0.47)
		rim.hide()
		echoes.append(rim)
	egg=M.blocks(self,Vector3.ZERO,"RhythmEgg",[
		[0,0,0,29,33,31,"ffe9b1"],[0,-2,0,34,23,36,"fff5d8"],[0,15,0,18,8,22,"f5da9a"],
		[-6,2,18,3,5,2,"4f3535"],[6,2,18,3,5,2,"4f3535"],[0,-4,18,8,3,3,"da7327"]])
	egg.visible=d.egg_at.is_finite()
	if egg.visible: egg.position=d.egg_at

func _perch(i: int) -> Vector3:
	if d.crowd: return LANE+Vector3(-i*0.59,0,0.14 if i%2 else -0.14)
	return FAMILY+Vector3(-i*0.57,0,0.42 if i%2 else 0)

func _goal() -> Vector3:
	return COOP if d.get("gathered",false) else site.OWNERS.feather

func crowd_in_lane(a: Vector3=Vector3(30,0,-12),b: Vector3=Vector3(38,0,-12)) -> bool:
	for c in chicks:
		var at:=c.position
		at.y=0
		if Geometry3D.get_closest_point_to_segment(at,a,b).distance_to(at)<0.805: return true
	return false

func ring(at: Vector3,long_ring: bool,manual:=false) -> bool:
	if d.done or (manual and d.bell_wait>0.000001): return false
	if manual: d.bell_wait=1.0
	if at.distance_squared_to(site.guests.feather.position)>RADIUS*RADIUS+0.000001: return false
	d.bell=true
	d.turns+=1
	_count=2 if long_ring else 1
	_pulse=0.0
	for wave in echoes:
		wave.position=at+Vector3.UP*0.10
	d.gathered=long_ring
	if long_ring:
		d.crowd=false
		d.heard=0
		site.host.sites.skills.recall_birds(at)
		if manual: site.say("两圈铃声。金梳把小鸡领回门边。","schoolbell")
	else:
		d.quarter=(d.quarter+1)%4
		d.heard+=1
		if d.heard==2:
			if not d.egg_at.is_finite() and not site.holds("beat_egg") and not d.nest_spot and d.egg_day!=site.diary.state.day:
				d.egg_at=site.guests.feather.position+Vector3(-0.29,0.54,0.04)
				d.egg_t=2.65
				d.egg_vel=Vector3(-2.55,0,0.24)
				d.egg_turn=false
				d.egg_day=site.diary.state.day
				egg.position=d.egg_at
				egg.show()
			if manual: site.say("听，蛋自己接了第三下。","bird")
		elif d.heard>=3:
			d.crowd=true
			if manual: site.say("小鸡也挤来了。按满0.6 秒，再松开收队。","bird")
		elif manual: site.say("金梳转了个弯。再短按一次试试。","ratchet")
	return true

func take_egg() -> void:
	if not d.egg_at.is_finite(): return
	if site.take("beat_egg","节拍蛋","egg:"+str(d.egg_day),{"light":true,"cool":true}):
		d.egg_at=Vector3.INF
		d.egg_t=0.0
		site.say("把蛋放到行李铃旁边，它会替你叫小鸡回去。","accept")
		site.diary.save()

func put_egg(by_bell: bool) -> void:
	if not site.holds("beat_egg"): return
	if by_bell and not site.close(site.DOT,2.34):
		site.say("靠近行李铃，轻轻放下。")
		return
	site.host.drop()
	d.egg_at=site.DOT+Vector3(0.42,0.19,0.11) if by_bell else EXIT+Vector3.UP*0.19
	if by_bell:
		d.nest_spot=true
		d.rhythm=ring(site.DOT,true)
		site.say("蛋在铃座上轻轻蹦了一下。","schoolbell")
	else: site.say("蛋滚回了门边。","paper")
	site.diary.save()

func dawn() -> void:
	d.heard=0
	d.bell_wait=0.0
	d.crowd=false
	d.gathered=true
	if not site.holds("beat_egg"):
		d.nest_spot=false
		d.rhythm=false
		d.egg_at=Vector3.INF
		d.egg_t=0.0
		egg.hide()

func tick(dt: float) -> void:
	d.bell_wait=maxf(0,d.bell_wait-dt)
	_age+=dt
	_pulse+=dt
	for i in echoes.size():
		var t:=(_pulse-i*0.13)/0.60
		echoes[i].visible=i<_count and t>=0 and t<1
		if echoes[i].visible: echoes[i].scale=Vector3(0.22+3.5*t,1,0.22+3.5*t)
	site.bell.rotation.z=sin(_pulse*29)*0.43*maxf(0,1-_pulse*1.72)
	var hen: Node3D=site.guests.feather
	var turn: float=PI*0.5*d.quarter if not d.get("gathered",false) else 0.0
	hen.rotation.y=lerp_angle(hen.rotation.y,turn,minf(1,dt*7))
	hen.position=hen.position.move_toward(_goal(),dt*2.1)
	for i in chicks.size():
		var c:=chicks[i]
		var target:=_perch(i)
		var step:=c.position.move_toward(target,dt*3.54)
		step.y=0
		c.position=step
		var towards:=step.direction_to(target)
		var angle: float=atan2(towards.x,towards.z) if towards.length_squared()>0.01 else turn
		c.rotation.y=lerp_angle(c.rotation.y,angle,minf(1,dt*8))
		c.rotation.z=sin(_age*(12 if towards.length_squared()>0.01 else 3)+i)*0.085
	var held: bool=site.holds("beat_egg")
	egg.visible=held or d.egg_at.is_finite()
	if not held and d.egg_at.is_finite(): _roll(dt)
	if site.host.sites.has("market"):
		var wake=site.host.sites.market.wake
		var ground:=Vector3(d.egg_at.x,0.19,d.egg_at.z) if d.egg_at.is_finite() else Vector3.INF
		var blown:Vector3=wake.sample("egg",ground,dt,not held and not d.nest_spot and d.egg_t<=0)
		if not held and not d.nest_spot and d.egg_t<=0: d.egg_at=blown
	if held:
		egg.position=site.host.sites.people.visitor.socket("serve").global_position+Vector3.UP*0.18
		egg.rotation=Vector3.ZERO
	elif egg.visible:
		egg.position=d.egg_at
		if d.nest_spot: egg.position.y+=0.16*pow(maxf(0,sin(_age*4)),5)
	if d.crowd and site.close(site.DOT,4) and not d.done: site.host.hud.hint="行李铃    按住 E  0.6 秒  ·  收队"

func _roll(dt: float) -> void:
	if d.egg_t<=0: return
	d.egg_t=maxf(0,d.egg_t-dt)
	var at: Vector3=d.egg_at
	d.egg_at+=d.egg_vel*dt
	d.egg_at.y=maxf(0.19,at.y-dt*1.05)
	egg.rotation.z+=dt*7.54
	var mounts: Dictionary=site.host.sites.letters.frames()
	if mounts.has("L") and not d.egg_turn:
		var board: Dictionary=mounts.L
		var leg: Vector3=board.p
		leg.y=d.egg_at.y
		if leg.distance_to(d.egg_at)<=Flight.RAIL_RADIUS.L:
			d.egg_turn=true
			d.egg_vel=Flight.turn_horizontal(d.egg_vel,board.mode)
			site.host.audio.play_cue("knock")
	if d.egg_t<=0: egg.rotation=Vector3.ZERO
