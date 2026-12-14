extends Node3D
## Stage 7 is stepped by the game clock; no independent timers survive pause,
## loss, or a retry. All physical and visual targets are in room coordinates.
signal event(kind: String, value: Variant)

const Hall = preload("res://scripts/boss/corridor_builder.gd")
const Collector = preload("res://scripts/boss/collector.gd")
const Props = preload("res://scripts/boss/chase_props.gd")
const Graph = preload("res://scripts/boss/waypoint_graph.gd")

var targets: Dictionary = {}
var phase := 1
var deposit := 300
var shield := 100
var timer := 0.
var _active := false
var _mobile := false
var _guard := false
var _team:Array=[]
var _solo:=false
var _relay:=0.
var _reflect:=false
var _was_paid:=false
var _damage_count:=0
var _seal_silence:=0.
var _smoke := false
var _hall := Hall.new()
var _boss := Collector.new()
var _fx := Props.new()
var _graph := Graph.new()
var _age := .0
var _phase_time := .0
var _grace := 2.5
var _stun := .0
var _slow := .0
var _vip := .0
var _gaze := .0
var _ritual := 0
var _quiet := .0
var _vulnerable := .0
var _light := true
var _ally_times: Array[float] = [0.,0.,0.]
var _lamp_times: Array[float] = [0.,0.,0.]
var _fire_pressed := false
var _player := Vector3(0,0,2.5)
var _forward := Vector3.BACK
var _next := Vector2.ZERO
var _path_time := .0
var _hazards: Dictionary = {}
var _serial := 0
var _wave_at := 6.
var _special_at := 16.
var _pending := 0
var _shot_at := 0.
var _decree: Node3D
var _decree_left := .0
var _blue := false
var _shadow := 2
var _mirror := 2
var _walnut := false
var _dropping := .0
var _charging := .0
var _power := false
var _sticker := false
var _turns := 0
var _turn := .0
var _stamp := .0
var _impact := .0
var _circuit: Dictionary = {"light":true,"tv":false,"altar":false}
var _party_message := ""
var _message_time := .0
var _salvo := .0
var _smashing := .0


func begin(mobile:bool,items:Dictionary,contacts:Array=["tv","mirror","bed","altar","liu","wang","guard","elder"],solo:bool=false)->void:
	if _boss.root!=null:
		return
	_mobile = mobile
	_solo=solo
	_team=[] if solo else contacts.duplicate()
	_guard=false
	_smoke = int(items.get("smoke",0))>0
	_graph.configure(false)
	_hall.build(self)
	_hall.roster(_team)
	_boss.build(self)
	_boss.root.position = Vector3(.06,0,5.63)
	_boss.root.rotation.y = -PI
	_boss.animate(.0,.0,phase,false,false,.0,.0)
	_active = true
	_update_targets()
	event.emit("sfx","sfx_door_kick_boom")
	event.emit("shake",.65)
	_say("四〇三门口，让她来看看我的键盘。" if "liu" in _team else "走廊里有声控灯。灯暗下来，她就看不见我了。",3.7)


# Use the geometry of the emitting prop, including the three distinct relays.
# Keep the encounter independent of the sound bank and its player lifecycle.
func _audible_at(key:String,point:Vector3)->void:
	event.emit("sound_at",[key,to_global(point)])


func _say(message: String, seconds := 2.4) -> void:
	_party_message = message
	_message_time = seconds
	event.emit("say",message)


func _finish(kind: String,detail:Variant=null) -> void:
	if not _active:
		return
	_active = false
	event.emit(kind,detail)


func damage() -> void:
	if not _active or _grace>0.:
		return
	_grace = 1.94
	event.emit("shake",.32)
	event.emit("sfx","sfx_wechat_pay")
	_damage_count+=1
	deposit = maxi(0,deposit-100)
	event.emit("debit",100)
	if deposit<=0:
		_finish("lose")
	else:
		_say("扣款一百。押金还剩 %d 元。"%deposit)


func eat()->bool:
	if not _active or deposit>=300 or deposit<=0: return false
	deposit=mini(deposit+100,300)
	_say("饺子还热着。押金补回一百块。")
	event.emit("sfx","cash_ding")
	return true

func tender(item:String)->bool:
	if not _active or phase!=3 or not _power or not _walnut or not "elder" in _team or _stun<=0. or item!="money":return false
	_was_paid=true
	event.emit("sfx","stamp_slam")
	_finish("transfer")
	return true

func interact(tag:String,offering:String="smoke")->void:
	if not _active or phase!=2 or tag!="altar" or _solo or offering not in ["smoke","incense"]:
		return
	if not _circuit.altar:
		_say("先给香炉通电，再来上香。")
		return
	_ritual += 1
	if offering=="smoke" and _smoke:
		_smoke = false
		_ritual = 3
		event.emit("smoke",-1)
	elif offering=="incense": event.emit("incense",-1)
	else:
		_ritual-=1
		return
	event.emit("sfx","sfx_wooden_fish")
	if _ritual<3:
		_say("奉香 %d / 3　再来！"%_ritual)
		return
	_ritual = 0
	_clear_hazards()
	_stun = 6.
	event.emit("gold",true)
	event.emit("sfx","sfx_angel_choir")
	_say("老弟，算盘在她左手！" if "bed" in _team else "关二爷现身了，房东动不了了！")


func fire(tag: String) -> void:
	if not _active:
		return
	_fire_pressed = true
	_sticker = false
	# The apartment and the landing use different aim volumes. Empty furniture
	# stays inert when the tenant is unaided or that roommate never joined.
	if not _solo and (tag=="boss_ally" or (tag in ["tv","mirror","bed","altar"] and tag in _team)):
		_finish("betray")
		return
	if _blue and _decree_left>1.:
		damage()
		_remove_notice()
		return
	if tag in _hazards:
		_remove_hazard(tag,true)
		return
	if tag in _hall.props:
		var prop: Node3D = _hall.props[tag]
		event.emit("burst",prop.position+Vector3.UP*.43)
		prop.queue_free()
		_hall.props.erase(tag)
		targets.erase(tag)
		return
	if phase==1 and tag in ["boss_meter","boss_body"]:
		if not _exposed():
			_say("她看得见我。得等灯暗下来。")
			return
		var rear := _boss.root.basis.z.dot((_player-_boss.root.position).normalized())<-.14
		if tag=="boss_body" and not rear and _stun<=0.:
			_say("电表箱在她背后！")
			return
		if not _light and _quiet>=2.:
			_stun=maxf(_stun,2.6)
		_vulnerable = .68
		_hit(13)
	elif phase==2:
		if tag=="boss_clause" and _decree_left>0. and not _blue:
			_remove_notice()
			_stun = maxf(_stun,2.5)
			_say("房东代章是假的！打她的算盘！")
		elif tag=="boss_abacus" or (tag=="boss_body" and _stun>0.):
			_hit(15)
		elif tag=="boss_body":
			_say("算盘挂在她左手。")
	elif phase==3:
		if tag=="boss_bell" and _near_cross() and _shadow==0 and _mirror==0:
			_drop_walnut()
		elif tag=="boss_shadow" and _shadow>0:
			if _dark_seal():
				_shadow-=1
				_seal_silence=.88
				event.emit("burst",Hall.LEASE+Vector3.LEFT)
				if _shadow==0:
					_relay=.64
					_reflect=true
					_audible_at("seal_release",Hall.LEASE+Vector3.LEFT)
					_audible_at("mirror_turn",Hall.LEASE+Vector3.RIGHT)
					_say("老周推来了镜子，顺着反光打！" if "mirror" in _team else "应急镜翻了过来，反光照在右印上。")
			else:_say("等声控灯灭了再试。")
		elif tag=="boss_mirror" and _mirror>0:
			if _shadow==0 and _reflect and _relay<=0.:
				_mirror-=1
				event.emit("burst",Hall.LEASE+Vector3.RIGHT)
				if not _mirror:
					_audible_at("seal_release",Hall.LEASE+Vector3.RIGHT)
					_say("楼梯口有红叉。把她引过来！")
			else:_say("镜面还没有反光。")
		_check_seals()


func _hit(amount: int) -> void:
	shield = maxi(0,shield-amount)
	event.emit("sfx","sfx_voxel_shatter")
	if shield>0:
		return
	phase += 1
	_phase_time = 0.
	_stun = .0
	_vulnerable = .0
	_grace = 2.
	_slow = 0.
	_vip = 0.
	_gaze = 0.
	_hall.bowl.visible="wang" in _team
	_clear_hazards()
	_remove_notice()
	_pending = 0
	_path_time = 0.
	if phase==2:
		shield = 120
		_wave_at = 10.
		_special_at = 12.
		_graph.configure(true)
		_smashing = 1.22
		_boss.root.position = Vector3(-6.45,0,1.34)
		_boss.root.rotation.y = PI*.5
		event.emit("sfx","sfx_wall_smash")
		event.emit("burst",Vector3(-4.,1.4,.8))
		event.emit("shake",.52)
		_say("好哇！敢砸老娘的商业电表！全楼都别想安生！")
	else:
		_wave_at = 4.5
		_special_at = 10.
		_smashing = 0.
		timer = 33.6 if _mobile else 28.
		event.emit("sfx","abacus_clear")
		_fx.final_scene(self,"mirror" in _team,"elder" in _team)
		_boss.root.position = Vector3(7.7,0,-1.43)
		_boss.root.rotation.y = 0.
		_say("合同在东楼梯间。先关灯破左印。",3.2)
	_update_targets()


func advance(dt: float, player: Dictionary) -> void:
	if not _active or dt<=0.:
		return
	_age += dt
	_phase_time += dt
	_message_time = maxf(0.,_message_time-dt)
	_grace = maxf(0.,_grace-dt)
	_slow = maxf(0.,_slow-dt)
	_stun = maxf(0.,_stun-dt)
	_vip = maxf(0.,_vip-dt)
	_vulnerable = maxf(0.,_vulnerable-dt)
	_player = player.pos
	_circuit = player.circuits
	var direction: Vector3 = player.forward
	if _sticker:
		var delta := _forward.signed_angle_to(direction,Vector3.UP)
		if _turn*delta<0.:
			_turn = 0.
		_turn += delta
		if absf(_turn)>.31:
			_turns += 1
			_turn = .0
			if _turns>=2:
				_sticker = false
	_forward = direction
	for i in 3:
		_ally_times[i] = maxf(0.,_ally_times[i]-dt)
	_light_switch(dt,player.speed>2.5 or _fire_pressed or player.firing)
	_fire_pressed = false
	_move(dt)
	_neighbors()
	_hall.update(_age,_lamp_times,phase,_ally_times,_boss.root.position)
	if not _active:
		return
	if phase==3:
		_finale(dt,player)
	else:
		_patterns(dt)
		_chase(dt)
	if _active:
		_update_targets()


func _light_switch(dt: float, noise: bool) -> void:
	_quiet = 0. if noise else _quiet+dt
	_light = _inside() and _circuit.light
	for i in 3:
		var old := _lamp_times[i]>0.
		var near := _distance(_player,Hall.LAMPS[i])<=6.
		if noise and near:
			_lamp_times[i] = 5.
		elif _quiet>=2. and near:
			_lamp_times[i] = 0.
		else:
			_lamp_times[i] = maxf(0.,_lamp_times[i]-dt)
		if old!=(_lamp_times[i]>0.):
			_audible_at("hall_light" if _lamp_times[i]>0. else "hall_dark",Hall.LAMPS[i])
		if near and _lamp_times[i]>0.:
			_light = true


func _inside() -> bool:
	return absf(_player.x)<4.15 and absf(_player.z)<4.15


func _exposed() -> bool:
	return _stun>0. or _vulnerable>0. or (not _light and _quiet>=2.)


func _move(dt: float) -> void:
	var root := _boss.root
	var body := _flat(root.position)
	var destination := _flat(_player)
	var running := false
	var offset := destination-body
	var angle := atan2(offset.x,offset.y)
	if _smashing>0.:
		_smashing = maxf(.0,_smashing-dt)
		root.position.x = lerpf(-3.72,-6.45,smoothstep(0.,1.22,_smashing))
	elif _stun>0.:
		# Turn the stunned collector into the stair rail, leaving both
		# lower seals legible along the central line of the east landing.
		var turn := -1.31 if phase==3 else angle+(PI if phase==1 else .0)
		root.rotation.y = lerp_angle(root.rotation.y,turn,minf(1.,dt*8.))
	elif phase==3 and (_shadow>0 or _mirror>0):
		# Guard the east railing until the first two seals break. Standing on
		# the player's sightline here would make the correctly ordered seal shots impossible.
		var station:=Vector3(6.48,.0,-.162)
		running=root.position.distance_to(station)>.08
		root.position=root.position.move_toward(station,dt*4.6)
		root.rotation.y=lerp_angle(root.rotation.y,angle,minf(1.,dt*7.))
	elif phase==1 and not _light and _quiet>=2.:
		pass
	else:
		_path_time -= dt
		if _path_time<=0. or body.distance_squared_to(_next)<.006:
			_next = _graph.next_step(body,destination)
			_path_time = .118
		var direct := _next.distance_to(destination)<.06
		var stop := 1.16 if direct else 0.
		if body.distance_to(_next)>stop and _age>1.63:
			var velocity := 1.7 if _slow>0. else 3.4
			var goal := body.move_toward(_next,minf(body.distance_to(_next)-stop,dt*velocity))
			root.position = Vector3(goal.x,0.,goal.y)
			running = true
			angle = atan2(_next.x-body.x,_next.y-body.y)
		root.rotation.y = lerp_angle(root.rotation.y,angle,minf(1.,dt*9.))
		if offset.length()<1.28 and _graph.clear(body,destination) and (_light or phase==2):
			damage()
	_boss.animate(dt,_age,phase,running,_exposed(),_stun,_vip)


func _neighbors() -> void:
	var at := _boss.root.position
	if "wang" in _team and _hall.bowl.visible and _distance(_player,Hall.NEIGHBORS[1])<1.48 and deposit<300 and _active:
		_hall.bowl.hide()
		deposit += 100
		_audible_at("bowl_drop",_hall.bowl.position+Vector3.UP*.58)
		event.emit("sfx","sfx_cash_ding")
		_say("王姨：再来几个饺子？押金 +100")
	if phase==1:
		if "liu" in _team and _distance(at,Hall.NEIGHBORS[0])<2.8 and _ally_times[0]<=0.:
			_stun = maxf(_stun,3.5)
			_ally_times[0] = 12.
			_audible_at("rgb_flashbang",Hall.NEIGHBORS[0]+Vector3.UP*1.38)
			_say("小刘：阿姨！先帮我看看这段报错！")
		elif "tv" in _team and _age>=1.64 and _distance(at,Vector3(0,0,4.38))<1.8 and _circuit.tv and _ally_times[1]<=0.:
			_vip = 5.
			_stun = 5.
			_ally_times[1] = 15.
			_audible_at("vip_popup",Vector3(0.,1.31,4.38))
			_say("卡顿姐：老太太，看广告吧你！")
	elif "guard" in _team and phase==2 and _distance(at,Hall.NEIGHBORS[2])<1.55 and _ally_times[2]<=0.:
		_slow = 5.
		_ally_times[2] = 10.
		_audible_at("guard_board",Hall.NEIGHBORS[2]+Vector3.UP*1.24)
		_say("红袖章：夜间请勿喧哗！房东减速 5 秒。")


func _patterns(dt: float) -> void:
	if _phase_time>=_wave_at:
		_wave_at += 6. if phase==1 else 10.
		if phase==1:
			_pending = 3
			_shot_at = _phase_time
		else:
			_spawn(false,Vector3(-4.66,0,5.17))
			_spawn(false,Vector3(4.38,0,5.64))
	if _pending>0 and _phase_time>=_shot_at and _stun<=0. and _quiet<2.:
		_shot_at = _phase_time+.39
		_pending -= 1
		_spawn(true,_boss.root.position+Vector3.UP*1.26)
	if _phase_time>=_special_at:
		_special_at += 16. if phase==1 else 12.
		if phase==1:
			event.emit("overload",true)
		else:
			_blue = not _blue
			_decree_left = 5.
			_decree = _fx.notice(self,_blue)
	if _decree_left>0.:
		_decree_left -= dt
		if _decree_left<=0.:
			_remove_notice()
		else:
			var distance := 2.
			var facing := Vector3(_forward.x,0,_forward.z).normalized()
			while distance>.86 and not _graph.clear(_flat(_player),_flat(_player+facing*distance)):
				distance -= .2
			_decree.position = _player+facing*distance+Vector3.UP*1.98
			_decree.rotation.y = atan2(-facing.x,-facing.z)
	if phase==1:
		var sight := _boss.root.position+Vector3.UP*1.72-_player-Vector3.UP*1.6
		if _light and _stun<=0. and _forward.dot(sight.normalized())>.908 and _graph.clear(_flat(_player),_flat(_boss.root.position)):
			_gaze += dt
			if _gaze>=1.5:
				damage()
				_gaze = 0.
		else:
			_gaze = .0


func _remove_notice() -> void:
	if is_instance_valid(_decree):
		_decree.queue_free()
	_decree = null
	_decree_left = .0
	targets.erase("boss_clause")


func _spawn(qr: bool, origin: Vector3) -> void:
	_serial += 1
	var key := ("boss_qr_" if qr else "boss_stool_")+str(_serial)
	var node := _fx.code(self,key,origin) if qr else _fx.stool(self,key,origin)
	var direction := (_flat(_player)-_flat(origin)).normalized()
	_hazards[key] = {"node":node,"qr":qr,"age":0.,"direction":direction,"point":_flat(origin),"think":0.}


func _chase(dt: float) -> void:
	for key: String in _hazards.keys():
		if not _active:
			break
		var h: Dictionary = _hazards[key]
		var node: Node3D = h.node
		var start := _flat(node.position)
		var goal := _flat(_player)
		h.age += dt
		var next := start
		if h.qr:
			var initial: Vector2 = h.direction
			var turn := clampf(initial.angle_to(goal-start),-dt*1.64,dt*1.64)
			var direction := initial.rotated(turn)
			h.direction = direction
			next = start+direction*dt*7.5
			node.rotation.y = atan2(direction.x,direction.y)
			node.rotation.z = h.age*4.6
		else:
			h.think -= dt
			if h.think<=0. or start.distance_to(h.point)<.068:
				h.point = _graph.next_step(start,goal)
				h.think = .19
			next = start.move_toward(h.point,3.1*dt)
			node.rotation.y = atan2(next.x-start.x,next.y-start.y)
			for i in 5:
				node.get_child(i).rotation.x = .242*sin(float(h.age)*16.+i*1.51)
		if h.age>(2.25 if h.qr else 15.) or (h.qr and not _graph.clear(start,next)):
			_remove_hazard(key,false)
			continue
		node.position = Vector3(next.x,node.position.y,next.y)
		if goal.distance_to(next)<(.57 if h.qr else .76) and _player.y<(.99 if h.qr else .43):
			_remove_hazard(key,false)
			damage()


func _remove_hazard(key: String, burst: bool) -> void:
	var obj: Node3D = _hazards[key].node
	if burst:
		event.emit("burst",obj.position)
	obj.queue_free()
	_hazards.erase(key)
	targets.erase(key)


func _clear_hazards() -> void:
	for key: String in _hazards.keys():
		_remove_hazard(key,false)


func _near_cross() -> bool:
	return _distance(_boss.root.position,Hall.RED_CROSS)<1.75


func _drop_walnut() -> void:
	if not _walnut and _dropping<=0.:
		_dropping = .36
		_stun = .38
		_say("吃我一记盘了三十年的老核桃！" if "elder" in _team else "那只旧铁铃快掉了！")


func _dark_seal() -> bool:
	return _seal_silence>0. or (_lamp_times[2]<=0. and _quiet>=2.)


func _check_seals() -> void:
	if _power or not _walnut or _mirror+_shadow>0:
		return
	_power = true
	event.emit("gold",true)
	_say("合同的三道印都开了！")
	if "elder" in _team:event.emit("voice","now")


func _finale(dt: float, player: Dictionary) -> void:
	timer = maxf(0.,timer-dt)
	_seal_silence=maxf(0.,_seal_silence-dt)
	_relay=maxf(0.,_relay-dt)
	_fx.reflect_light(_reflect,_relay,_mirror)
	if timer<=0.:
		_finish("lose","timeout")
		return
	if _phase_time>=_wave_at:
		_wave_at += 4.5
		_stamp = 1.4
		_fx.warning.position = Vector3(_player.x,0,_player.z)
		_fx.warning.show()
	if _stamp>0.:
		_stamp = maxf(0.,_stamp-dt)
		if _stamp<=0.:
			_impact = .33
			event.emit("shake",.38)
			_audible_at("stamp_slam",_fx.warning.position+Vector3.UP*.16)
			if player.grounded and _distance(_player,_fx.warning.position)<1.49:
				damage()
	elif _impact>0.:
		_impact -= dt
		if _impact<=0.:
			_fx.warning.hide()
	if _phase_time>=_special_at:
		_special_at += 10.
		_sticker = true
		_turns = 0
		_turn = .0
	if not _shadow and not _mirror and _near_cross():
		_drop_walnut()
	if _dropping>0.:
		_dropping = maxf(0.,_dropping-dt)
		if _dropping<=0.:
			_walnut = true
			_stun = 8.
			_boss.root.position = Vector3(6.48,0,.46)
			_path_time = .0
			_audible_at("walnut_bonk",Hall.RED_CROSS+Vector3.UP*.44)
			_audible_at("seal_release",Hall.LEASE)
			_check_seals()
	if _power and not _solo:
		_fx.gather(dt,_player+Vector3.UP*1.6,_forward)
	if _power and player.firing and player.focus=="boss_contract":
		_charging += dt
		_salvo -= dt
		if _salvo<=0.:
			_salvo = .21
			event.emit("sfx","sfx_voxel_shatter")
		if _charging>=2.5:
			_fx.contract.hide()
			event.emit("burst",Hall.LEASE)
			event.emit("shake",.8)
			event.emit("sfx","sfx_cash_ding")
			_finish("win")
			return
	elif _charging>0.:
		_charging=0.
	_fx.update(_stamp,_dropping,_shadow,_mirror,_walnut,_dark_seal(),_power,_charging)


func retreat(dt: float, elapsed: float) -> void:
	if _active or not is_instance_valid(_boss.root): return
	var route := Vector3(8.98,0.,-4.33)
	var actor: Node3D = _boss.root
	if actor.position.distance_to(route)>.22:
		actor.look_at(route,Vector3.UP,true)
		actor.position = actor.position.move_toward(route,dt*5.5)
	_boss.animate(dt,_age+elapsed,3,true,false,0.,0.)
	actor.scale *= 1.0 - clampf(dt*4.*smoothstep(1.25,2.3,elapsed),0.,.5)


func _update_targets() -> void:
	targets.clear()
	targets["boss_body"] = _boss.root.position+Vector3.UP*1.41
	if phase==1 and is_instance_valid(_boss.box):
		targets["boss_meter"] = _boss.box.global_position
	if phase==2 and is_instance_valid(_boss.ledger):
		targets["boss_abacus"] = _boss.ledger.global_position
	if _decree_left>0.:
		targets["boss_clause"] = _decree.position
	for key: String in _hall.props:
		targets[key] = _hall.props[key].position+Vector3.UP*.43
	for key: String in _hazards:
		var h: Dictionary = _hazards[key]
		targets[key] = h.node.position+Vector3.UP*(0. if h.qr else .37)
	if phase==3:
		targets["boss_contract"] = Hall.LEASE
		if _shadow:
			targets["boss_shadow"] = Hall.LEASE+Vector3(-.978,0,.215)
		if _mirror:
			targets["boss_mirror"] = Hall.LEASE+Vector3(.978,0,.215)
		if not _walnut:
			targets["boss_bell"] = Hall.RED_CROSS+Vector3.UP*2.98


func _objective() -> String:
	if phase==1:
		if _stun>0.:
			return "硬直 %.1f 秒！打背后电表箱"%_stun
		return ("借四〇三闪光，绕到背后" if "liu" in _team else "停步两秒，趁暗拆背后电表箱") if not _exposed() else "绕到背后，拆电表箱"
	if phase==2:
		if _stun>0.:
			return "硬直 %.1f 秒！瞄准左手算盘"%_stun
		return "瞄准左手算盘，留意盖章告示" if _solo else "击碎算盘   ·   香炉 %d / 3"%_ritual
	if _power:
		return "按住清障粉碎合同　%d%%"%roundi(_charging*40.)
	if _shadow: return "东楼梯间  ·  灯灭后打左印"
	if _mirror: return "待镜光照向右印，再击碎它"
	return "东楼梯间  ·  把房东引到红叉"


func _clause() -> String:
	if phase==1:
		return "亮灯时直视手电满 1.5 秒扣款" if _gaze<.61 else "快转头！　%.1f 秒后扣款"%(1.5-_gaze)
	if phase==2:
		if _decree_left>0.:
			if _blue:
				return "蓝章 · 停火 %.1f 秒"%maxf(0.,_decree_left-1.)
			return "歪章 · 击碎假通告"
		return "西墙已开  ·  王姨门前有饺子" if "wang" in _team else "西墙已开  ·  警惕五腿凳"
	if _stamp>0.:
		return "天降萝卜章！起跳或离开红框　%.1f"%_stamp
	return "三印已破   ·   合同松动" if _power else "暗影    /    镜面    /    天降"


func snapshot() -> Dictionary:
	var at := _boss.root.position if is_instance_valid(_boss.root) else Vector3.ZERO
	return {"phase":phase, "deposit":deposit, "shield":shield, "objective":_objective(),
		"clause":_clause(), "timer":timer, "seals":int(_shadow==0)+int(_mirror==0)+int(_walnut),
		"gold":_power,"clearing":_charging>0.,"pos":at,"stickers":_sticker,"guard":_guard,"ritual":_ritual,
		"damage":_damage_count,"solo":_solo,"stun":_stun,"hint":_party_message if _message_time>0. else ""}


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x,point.z)


static func _distance(a: Vector3,b: Vector3) -> float:
	return _flat(a).distance_to(_flat(b))
