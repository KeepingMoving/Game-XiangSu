extends Node3D

signal ended
signal notice(message: String, seconds: float)
signal overdraft_requested(slot: int, context: String)

const Station = preload("res://remnant/world/station.gd")
const Walker = preload("res://remnant/actors/walker.gd")
const Sentinel = preload("res://remnant/actors/sentinel.gd")
const Sound = preload("res://remnant/actors/sound.gd")
const Objects = preload("res://remnant/world_interaction.gd")

var rules
var controls
var station
var walker
var enemies: Dictionary = {}
var landmarks: Dictionary = {}
var explored: Dictionary = {}
var hold_id := ""
var held := 0.0
var dark := false
var boss_engaged := false
var reinforcements_sent := false
var beacon_id := ""
var beacon_left := 0.0
var hit_time := 0.0
var local_time := 0.0
var _shortcut_end := 0
var _last_save := 0.0
var _checkpoint_time := 0.0
var _last_shaft := "idle"
var _sun_visible := false
var _warn_cycle := -1
var _overgrowth := false
var _last_minute := 0
var _last_z := 0.0

func setup(game) -> void:
	rules=game
	var state: Dictionary=rules.field_snapshot
	station=Station.new()
	station.configure(rules.visit,rules.traits)
	add_child(station)
	station.set_recovery(rules.corpse_zone())
	landmarks=station.markers()
	walker=Walker.new()
	walker.controls=controls
	walker.position=station.spawn_point()
	add_child(walker)
	station.bind_focus(walker)
	walker.ammo=rules.starting_ammo
	walker.reserve=rules.starting_reserve
	walker.died.connect(_death)
	walker.noise_emitted.connect(_noise)
	walker.feedback.connect(_say)
	walker.behavior.connect(_behavior)
	walker.hit_confirmed.connect(func():hit_time=0.22)
	if state.has("walker"): walker.restore_snapshot(state.walker)
	boss_engaged=state.get("engaged",false)
	reinforcements_sent=state.get("reinforcements",false)
	_shortcut_end=int(state.get("shortcut_end",0))
	for str_cell in state.get("explored",[]):
		var c:=str(str_cell).split(",")
		if c.size()==2: explored[Vector2i(int(c[0]),int(c[1]))]=true
	for id: String in landmarks:
		if rules.used.has(Objects.rule_id(id)) or _is_exhausted(id):
			station.set_used(id)
	var saved_mobs: Dictionary=state.get("mobs",{})
	var spawns: Dictionary=station.enemy_spawns()
	for kind: String in spawns:
		for n in range(spawns[kind].size()):
			var id: String=kind+str(n)
			if saved_mobs.get(id,{}).get("dead",false) or (kind=="boss" and rules.boss_dead):
				enemies[id]=null
				continue
			var mob=_spawn(id,kind,spawns[kind][n])
			if saved_mobs.has(id): mob.restore_snapshot(saved_mobs[id])
	if reinforcements_sent:
		for id: String in saved_mobs:
			if id.begins_with("wave") and not saved_mobs[id].get("dead",false):
				var mob=_spawn(id,"dog",station.spawn_point())
				mob.restore_snapshot(saved_mobs[id])
	if rules.blast_open: station.open_gate("blast")
	if (boss_engaged and not rules.boss_dead) or rules.sealed: station.close_gate("blast")
	if rules.sealed: station.open_gate("lift")
	if rules.shaft_state=="open": station.open_gate(exit_id())
	_last_shaft=rules.shaft_state
	_last_z=walker.position.z
	set_process(true)
	_say("阿璃：试着用手电扫过维修箱。铜纹会反光。",5.5)
	checkpoint()

func _spawn(id: String, kind: String, at: Vector3):
	var actor=Sentinel.new()
	actor.kind=kind
	actor.target=walker
	actor.position=at
	actor.configure_visit(rules.visit,rules.traits)
	add_child(actor)
	actor.set_awake(kind!="boss" or boss_engaged)
	actor.feedback.connect(_say)
	actor.behavior.connect(_behavior)
	actor.rage_started.connect(_rage)
	actor.defeated.connect(_defeated.bind(id))
	enemies[id]=actor
	return actor

func _behavior(event: String, amount: float) -> void:
	if event.begins_with("note:"):
		if rules.note(event.trim_prefix("note:")): _say("无字账册浮出新的批注   [ J ]")
	else:
		rules.record_event(event,amount)

func _rage() -> void:
	rules.set_boss_rage()
	_say("祭司 · 神树狂怒。看地面铜纹，绕到承重柱后。")

func _defeated(kind: String, id: String) -> void:
	var msg: String=rules.defeat(kind)
	enemies[id]=null
	if kind=="boss":
		station.open_gate("blast")
		_say("三面碎尽。长按 F 解除镇魂柱，提交封印。")
	elif msg: _say(msg)
	_checkpoint_time=0.1

func _noise(pos: Vector3, strength: float) -> void:
	for mob in enemies.values():
		if is_instance_valid(mob): mob.hear_noise(pos,strength)

func _death() -> void:
	if not rules.active: return
	walker.flush_behavior()
	rules.zone=station.area_at(walker.position)
	rules.fail("程潜在%s失联" % area_name())
	ended.emit()

func checkpoint() -> void:
	if not rules.active or not is_instance_valid(walker): return
	var mobs := {}
	for key: String in enemies:
		var actor=enemies[key]
		mobs[key]=actor.snapshot() if is_instance_valid(actor) and actor.hp>0 else {"dead":true}
	var cells:=PackedStringArray()
	for c: Vector2i in explored: cells.append("%d,%d" % [c.x,c.y])
	rules.save_field({"zone":station.area_at(walker.position),"walker":walker.snapshot(),"mobs":mobs,"engaged":boss_engaged,
		"reinforcements":reinforcements_sent,"explored":Array(cells),"shortcut_end":_shortcut_end})

func _is_exhausted(id: String) -> bool:
	return rules.object_exhausted(Objects.rule_id(id))

func available(id: String) -> bool:
	if not landmarks.has(id): return false
	if rules.sealed and id not in ["lift","sun"]: return false
	if id=="sun": return rules.sealed and rules.time_left<=35.0 and not rules.used.has("BR07") and not _is_exhausted(id)
	if rules.used.has(Objects.rule_id(id)) and id not in ["shaft","shaft2"]: return false
	if _is_exhausted(id): return false
	if id=="corpse" and rules.corpse_zone().is_empty(): return false
	if id=="chest" and not rules.lock_open: return false
	return true

func area_name() -> String:
	var id: String=station.area_at(walker.position)
	return id+" · "+str(Objects.ZONES.get(id,id))

func exit_id() -> String:
	return rules.exit_id()

func closest() -> String:
	return Objects.target(self)

func light_contact() -> String:
	if not walker.lamp_on: return ""
	var best := ""
	var best_alignment := -1.0
	var origin: Vector3 = walker.global_position + Vector3.UP
	var facing: Vector3 = walker.aim_direction()
	for id: String in Objects.REFLECTORS:
		if not available(id): continue
		var point: Vector3 = landmarks[id]
		var offset := point-origin
		if offset.length_squared()>196.0: continue
		var alignment := facing.dot(offset.normalized())
		if alignment>best_alignment and walker.torch_reaches(point):
			best=id
			best_alignment=alignment
	return best

func begin_interaction() -> void:
	if walker.scout_left>0:
		var latch: Vector3=station.marker("lock")+Vector3(0,-0.02,-0.71)
		var wisp: Vector3=walker.scout_position()
		if wisp.distance_to(latch)<=1.1 and wisp.z<=latch.z+0.4 and not rules.lock_open:
			_say(rules.scout_latch())
			if rules.lock_open: station.set_used("lock")
		else: _say("离魂时可到金库内闩旁拨锁，身体仍留在原地。")
		return
	var id:=closest()
	if not id:
		_say("靠近可操作的物件，将鼠标指向它后按 F。")
		return
	if walker.soul_left>0 and not (id=="lift" and rules.sealed or id==exit_id() and rules.shaft_state=="open"):
		_say("离魂倒计时中，只能使用已开放的出口。")
		return
	if id=="pillar" and not rules.boss_dead or id=="lift" and not rules.sealed or id=="backup" and not rules.used.has("fuse"):
		_say(rules.interact(Objects.rule_id(id)))
		return
	if rules.interaction_seconds(id)>0.0:
		hold_id=id
		held=0.0
	else: interact(id)

func cancel_hold() -> void:
	hold_id=""
	held=0.0

func interact(id: String) -> void:
	if not rules.active: return
	var code:=Objects.rule_id(id)
	var prev: String=rules.shaft_state
	var used_before: bool=rules.used.has(code)
	if id=="shaft" or id=="shaft2" or id=="lift":
		walker.flush_behavior()
		checkpoint()
	var msg: String=rules.interact(code)
	var accepted: bool=rules.used.has(code) and not used_before
	if accepted:
		station.set_used(id)
		match id:
			"supply": walker.add_ammo(6)
			"ammo_b2","ammo_c1": walker.add_ammo(12)
			"boss_supply": walker.add_ammo(24+6*rules.visit)
			"smg": walker.grant_smg()
			"gate","shrine": _noise(walker.position,32)
			"pillar":
				station.close_gate("blast")
				station.open_gate("lift")
				station.set_dark(false)
			"blast": _say("门已开启。进入祭坛内圈后，祭司会封闭入口。")
	if prev=="idle" and rules.shaft_state=="running":
		_noise(walker.position,38)
		reinforce()
	if not rules.active:
		ended.emit()
		return
	_say(msg)
	checkpoint()

func reinforce() -> void:
	if reinforcements_sent: return
	reinforcements_sent=true
	var index:=0
	for pos: Vector3 in station.reinforcement_spawns():
		if index>=rules.visit+2: break
		var onscreen: bool=walker.camera.is_position_in_frustum(pos)
		if walker.position.distance_to(pos)<4.0 or onscreen: continue
		var mob=_spawn("wave"+str(index),"dog",pos)
		mob.hear_noise(walker.position,42.0)
		index+=1

func artifact(slot: int, confirmed := false, forced_context := "") -> void:
	var nearby:=closest()
	var context:=forced_context
	if context.is_empty():
		if rules.profile.equipped[slot]=="compass" and available("cache") and _points_at("cache",12):
			nearby="cache"
		if nearby in ["lock","root1","root2","cache"]: context=nearby
		elif rules.sealed or rules.shaft_state=="running" or nearby in ["shaft","shaft2","lift"]: context="escape"
		elif _aims_at_enemy(): context="combat"
		else: context="search"
	var reply: Dictionary=rules.use_artifact(slot,context,confirmed)
	if reply.get("needs_confirmation",false):
		overdraft_requested.emit(slot,context)
		return
	if not rules.active:
		ended.emit()
		return
	if reply.get("ok",false):
		match str(reply.effect):
			"fire_attack": walker.fire_relic()
			"fire_wall": walker.fire_wall()
			"fire_light": walker.search_light()
			"melt":
				if nearby: station.set_used(nearby)
			"jade_stun": walker.spirit_step()
			"jade_scout": walker.begin_scout()
			"jade_decoy": walker.prime_substitute()
			"compass_disrupt": walker.gravity_pull()
			"compass_pull":
				if rules.used.has("BR06"): station.set_used("cache")
			"compass_exit": beacon_id="lift" if rules.sealed else exit_id()
			"compass_search":
				beacon_id=""
				var best:=INF
				for id in ["evidence","chest","pack","sun","curio","bell","toy"]:
					if available(id):
						var dist: float=walker.position.distance_to(landmarks[id])
						if dist<best:
							best=dist
							beacon_id=id
		beacon_left=8.0
		checkpoint()
	_say(reply.get("message",""))

func _aims_at_enemy() -> bool:
	var dir: Vector3=walker.aim_direction()
	for mob in enemies.values():
		if not is_instance_valid(mob) or mob.hp<=0: continue
		var d: Vector3=mob.position-walker.position
		if d.length()<12.0 and dir.dot(d.normalized())>0.73:
			var eye: Vector3=walker.global_position+Vector3.UP
			var query:=PhysicsRayQueryParameters3D.create(eye,mob.aim_point(),1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return true
	return false

func _points_at(id: String, reach: float) -> bool:
	if not landmarks.has(id): return false
	var point: Vector3=landmarks[id]
	var from: Vector3=walker.position+Vector3.UP
	if from.distance_to(point)>reach: return false
	var screen: Vector2=walker.camera.unproject_position(point)
	if screen.distance_to(get_viewport().get_mouse_position())>62: return false
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,point,1))
	return hit.is_empty() or point.distance_to(hit.position)<0.88

func _process(dt: float) -> void:
	if not rules.active or not is_instance_valid(walker): return
	local_time+=dt
	var zone: String=station.area_at(walker.position)
	rules.zone=zone
	var nearby_exit: Vector3=station.marker(exit_id())
	var in_range: bool=walker.position.distance_to(nearby_exit)<4.0
	rules.tick(dt,in_range,zone!="A")
	if not rules.active:
		ended.emit()
		return
	if not rules.sealed and rules.elapsed>=720.0 and not _overgrowth:
		_overgrowth=true
		station.set_overgrowth(true)
		_say("铜根已蔓延到站台。留意地面先亮起的铜纹。")
	var period: float=rules.pulse_period()
	var first: float=maxf(90.0,period)
	var cycle: int=floori((rules.outside_time-first+5.0)/period)
	if cycle>=0 and cycle!=_warn_cycle and not rules.boss_dark and not rules.sealed and rules.outside_time<first+period*cycle:
		_warn_cycle=cycle
		Sound.play(self,"warning",-14)
		_say("广播失真 · 五秒内将出现青铜脉动。")
	_last_save+=dt
	if _last_save>=4.0 or _checkpoint_time>0 and _last_save>=_checkpoint_time:
		_last_save=0.0
		_checkpoint_time=0.0
		checkpoint()
	_record_shortcut(walker.position)
	var cell:=Vector2i(floori(walker.position.x/5),floori(walker.position.z/5))
	for x in range(-1,2):
		for y in range(-1,2): explored[cell+Vector2i(x,y)]=true
	if not boss_engaged and rules.blast_open and not rules.boss_dead and zone=="D1" and walker.position.distance_to(station.marker("pillar"))<11.5:
		boss_engaged=true
		station.close_gate("blast")
		for mob in enemies.values():
			if is_instance_valid(mob) and mob.kind=="boss": mob.set_awake(true)
		_say("祭司现身 · 三面护盾升起，入口封闭。")
	if hold_id:
		if not available(hold_id) or walker.position.distance_to(station.marker(hold_id))>3.65:
			cancel_hold()
		else:
			held+=dt
			if held>=rules.interaction_seconds(hold_id):
				var complete:=hold_id
				cancel_hold()
				interact(complete)
				if not rules.active: return
	var desired_dark: bool=rules.boss_dark or rules.pulse_dark
	if dark!=desired_dark:
		dark=desired_dark
		station.set_dark(dark)
		for mob in enemies.values():
			if is_instance_valid(mob): mob.set_dark(dark)
		_say("站台熄灯 · 注意面具和根须" if dark else "应急照明恢复")
	if rules.sealed and rules.time_left<=35 and not _sun_visible:
		_sun_visible=true
		if available("sun"):
			station.show_sun()
			_say("侧廊有神树残枝的光，电梯仍在倒数。")
	if rules.shaft_state!=_last_shaft:
		_last_shaft=rules.shaft_state
		if _last_shaft=="open":
			station.open_gate(exit_id())
			_say("出口开放 · 走到标记处撤离，也可靠近后按交互键。")
	if rules.shaft_state=="open" and not rules.sealed and absf(walker.position.y-nearby_exit.y)<1.8:
		var offset: Vector3=walker.position-nearby_exit
		if Vector2(offset.x,offset.z).length()<=1.15:
			interact(exit_id())
			return
	if not rules.sealed and (rules.time_left<180 and _last_minute==0 or rules.time_left<60 and _last_minute==1):
		_last_minute+=1
		_say("行动窗口将尽，注意撤离。")
	var gate: Vector3=station.marker("gate")
	if _last_z>=gate.z and walker.position.z<gate.z and absf(walker.position.x-gate.x)<1.1 and not rules.used.has("gate"):
		interact("gate")
	_last_z=walker.position.z
	walker.load_factor=clampf((rules.weight()-16.0)/9.0,0,1)
	hit_time=maxf(0,hit_time-dt)
	beacon_left=maxf(0,beacon_left-dt)

func _record_shortcut(at: Vector3) -> void:
	# Both landings of the western B1–C1 bypass must be crossed in one traversal.
	if absf(at.x+12.6)>3.0 or at.z < -12.5 or at.z>5.0:
		_shortcut_end=0
		return
	var landing := 1 if at.z>=1.8 else (-1 if at.z<=-8.9 else 0)
	if landing==0: return
	if _shortcut_end == -landing: rules.record_event("shortcut")
	_shortcut_end=landing

func _say(message: String, seconds := 4.0) -> void:
	if message: notice.emit(message,seconds)
