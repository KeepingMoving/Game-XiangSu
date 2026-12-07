extends Node3D

const Rules = preload("res://remnant/rules/run.gd")
const Shop = preload("res://remnant/world/shop.gd")
const Station = preload("res://remnant/world/station.gd")
const Walker = preload("res://remnant/actors/walker.gd")
const Sentinel = preload("res://remnant/actors/sentinel.gd")
const FieldUI = preload("res://remnant/ui/field_ui.gd")
const Sound = preload("res://remnant/actors/sound.gd")

const NAMES := {"supply":"界安局补给箱","curio":"蒙尘古董","battery1":"稳定电池 Ⅰ","battery2":"稳定电池 Ⅱ",
	"monitor":"站务监控","key":"站务钥匙","lock":"失物金库门锁","chest":"金库藏品","gate":"检票闸机",
	"pack":"黑鸦先遣包","cache":"悬空货箱","shaft":"维修竖井","blast":"青铜防爆门","pillar":"摧毁镇魂柱",
	"sun":"青铜太阳轮","lift":"紧急电梯"}
const ZONES := {"A":"A · 安检大厅","B1":"B1 · 地下商业街","B2":"B2 · 站务控制室","C":"C · 双轨站台","D":"D · 神树祭坛"}

var rules := Rules.new()
@export var profile_path := "user://remnant_profile_v1.json"
var ui := FieldUI.new()
var shop_world: Node3D
var field_world: Node3D
var station
var walker
var enemies: Array = []
var panel := "home"
var target_id := ""
var dark := false
var recon := ""
var scanning := 0.0
var notice_text := ""
var notice_time := 0.0
var hit_time := 0.0
var ui_timer := 0.0
var last_z := 0.0
var pulse_warning := -1
var shaft_before := "idle"
var relic_delay := 0.0

func _notification(event: int) -> void:
	if event==NOTIFICATION_APPLICATION_FOCUS_OUT and panel=="field" and is_instance_valid(walker):
		_overlay("pause")

func _ready() -> void:
	rules.load_profile(profile_path)
	rules.save_failed.connect(_say)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.action.connect(_action)
	_show_home()
	var platform := get_node_or_null("/root/Zaohua")
	if platform:
		platform.call_deferred("game_loaded")

func _show_home() -> void:
	_clear_field()
	if not is_instance_valid(shop_world):
		shop_world=Shop.new()
		add_child(shop_world)
	panel="home"
	ui.home(rules.profile,rules.save_warning)

func _clear_field() -> void:
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(field_world):
		remove_child(field_world)
		field_world.queue_free()
	field_world=null
	station=null
	walker=null
	enemies.clear()

func _action(id: String) -> void:
	match id:
		"home": _show_home()
		"guide":
			panel="guide"
			ui.guide()
		"shop":
			panel="shop"
			ui.shop(rules.profile,"")
		"appraise","sell","exhibit":
			ui.shop(rules.profile,rules.call(id))
		"brooch":
			ui.shop(rules.profile,rules.toggle_brooch())
		"kit":
			ui.shop(rules.profile,rules.buy_kit())
		"start": _start()
		"map","bag","pause": _overlay(id)
		"resume": _resume()
		"abandon":
			rules.fail("主动放弃行动")
			_result()
		_:
			if id.begins_with("safe/"):
				ui.bag(rules,rules.toggle_safe(id.trim_prefix("safe/")))
			elif id.begins_with("discard/"):
				ui.bag(rules,rules.discard(id.trim_prefix("discard/")))

func _start() -> void:
	if not rules.start_run(bool(rules.profile.closed)):
		return
	if is_instance_valid(shop_world):
		remove_child(shop_world)
		shop_world.queue_free()
		shop_world=null
	field_world=Node3D.new()
	add_child(field_world)
	station=Station.new()
	field_world.add_child(station)
	walker=Walker.new()
	walker.position=station.spawn_point()
	field_world.add_child(walker)
	walker.died.connect(_on_death)
	walker.noise_emitted.connect(_noise)
	walker.feedback.connect(_say)
	walker.hit_confirmed.connect(func(): hit_time=0.2)
	if rules.bonus_kit: walker.add_ammo(24)
	var spawns: Dictionary=station.enemy_spawns()
	for kind: String in spawns:
		for point: Vector3 in spawns[kind]:
			var mob=Sentinel.new()
			mob.kind=kind
			mob.position=point
			mob.target=walker
			field_world.add_child(mob)
			mob.set_awake(kind!="boss")
			mob.defeated.connect(_on_defeated)
			mob.rage_started.connect(_rage)
			mob.feedback.connect(_say)
			enemies.append(mob)
	dark=false
	recon=""
	scanning=0
	pulse_warning=-1
	shaft_before="idle"
	target_id=""
	last_z=walker.position.z
	relic_delay=0
	_resume()
	_say("右手边是站务控制室，那里有第一节电池。按 M 看线路。",7.0)

func _resume() -> void:
	if not rules.active: return
	panel="field"
	field_world.process_mode=Node.PROCESS_MODE_INHERIT
	walker.set_control(true)
	ui.field()
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	ui_timer=0

func _overlay(kind: String) -> void:
	if not rules.active: return
	panel=kind
	walker.set_control(false)
	field_world.process_mode=Node.PROCESS_MODE_DISABLED
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	match kind:
		"map": ui.map_page(_zone(),recon)
		"bag": ui.bag(rules,"")
		_: ui.pause_page()

func _input(event: InputEvent) -> void:
	if not rules.active or not is_instance_valid(walker): return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if panel=="field": _overlay("pause")
				else: _resume()
			KEY_M:
				if panel=="map": _resume()
				else: _overlay("map")
			KEY_TAB:
				if panel=="bag": _resume()
				else: _overlay("bag")
			KEY_E:
				if panel=="field": _attempt(_target())
			KEY_Q:
				if panel=="field": _use_relic()
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and panel=="field":
		if rules.boss_dead and not rules.sealed and _target()=="pillar":
			_attempt("pillar")
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if panel!="field" or not rules.active: return
	rules.tick(delta)
	if not rules.active:
		_result()
		return
	notice_time=maxf(0,notice_time-delta)
	hit_time=maxf(0,hit_time-delta)
	relic_delay=maxf(0,relic_delay-delta)
	if last_z>=-4.7 and walker.position.z < -4.7 and absf(walker.position.x)<1.6 and not rules.used.has("gate"):
		_attempt("gate")
	last_z=walker.position.z
	if scanning>0:
		if walker.position.distance_to(station.marker("monitor"))>3.6:
			scanning=0
			_say("离开了监控台，侦察中断")
		else:
			scanning=maxf(0,scanning-delta)
			if scanning<=0: _interact("monitor")
	var dims: bool=rules.pulse_dark or rules.boss_dark
	if dims!=dark:
		dark=dims
		station.set_dark(dark)
		for mob in enemies:
			if is_instance_valid(mob): mob.set_dark(dark)
		_say("青铜脉动 · 应急照明中断，F 可开手电" if dark else "站台照明恢复")
	var cyc:=floori(rules.elapsed/120.0)
	if not rules.sealed and not rules.boss_dark and fmod(rules.elapsed,120.0)>=112.0 and pulse_warning!=cyc:
		pulse_warning=cyc
		_say("灯管正在闪烁，青铜脉动即将到来",6)
		Sound.play(self,"warning",-15)
	if shaft_before!=rules.shaft_state:
		shaft_before=rules.shaft_state
		if shaft_before=="open":
			station.open_gate("shaft")
			_say("竖井已开启。返回东端，按 E 撤离。",7)
	walker.load_factor=clampf((rules.weight()-3.0)/7.0,0,1)
	ui_timer-=delta
	if ui_timer<=0:
		ui_timer=0.08
		_update_hud()

func _zone() -> String:
	return ZONES.get(station.zone_at(walker.position),"三号线")

func _target() -> String:
	var eye: Vector3=walker.global_position+Vector3.UP*1.42
	var forward: Vector3=-walker.camera.global_basis.z
	var best: String=""
	var best_score: float=-10.0
	for id: String in NAMES:
		if rules.sealed and id!="lift": continue
		if rules.used.has(id) and id!="shaft": continue
		if id=="sun" and not rules.boss_dead: continue
		if id=="chest" and not rules.lock_open: continue
		var pos: Vector3=station.marker(id)
		var diff:=pos-eye
		var dist:=diff.length()
		if dist>3.35: continue
		var aim:=forward.dot(diff.normalized())
		if aim < (0.06 if dist<1.6 else 0.36): continue
		var query:=PhysicsRayQueryParameters3D.create(eye,pos,1)
		var obstruction:=get_world_3d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty() and pos.distance_to(obstruction.position)>0.88: continue
		var score:=aim-dist*0.085
		if score>best_score:
			best_score=score
			best=id
	return best

func _attempt(id: String) -> void:
	if id.is_empty():
		_say("靠近物件并看向它，出现交互提示时按 E",2)
		return
	if id=="monitor" and not rules.used.has(id):
		scanning=3.0
		_say("正在调取监控，在控制台旁停留三秒。",3)
		return
	_interact(id)

func _interact(id: String) -> void:
	var was_used: bool=rules.used.has(id)
	var previous: String=rules.shaft_state
	var message: String=rules.interact(id)
	if rules.used.has(id) and not was_used:
		station.set_used(id)
		match id:
			"supply": walker.supply()
			"gate":
				_noise(walker.global_position,23)
				Sound.play(self,"warning")
			"monitor":
				var tracks: Array=[]
				for mob in enemies:
					if is_instance_valid(mob) and not mob.is_queued_for_deletion() and mob.hp>0 and station.zone_at(mob.position)=="C":
						tracks.append("%s %s" % ["重甲卫" if mob.kind=="guard" else "傩面犬","东" if mob.position.x>0 else "西"])
				recon="侦察快照（%02d:%02d）  %s；一号车厢有电池。" % [int(rules.elapsed)/60,int(rules.elapsed)%60,"、".join(tracks) if not tracks.is_empty() else "站台未见活动目标"]
				message=recon
			"blast":
				for mob in enemies:
					if is_instance_valid(mob) and mob.kind=="boss": mob.set_awake(true)
			"pillar":
				station.close_gate("blast")
				station.open_gate("lift")
				station.set_dark(false)
			_: pass
	if id=="shaft" and previous=="idle" and rules.shaft_state=="running":
		_noise(station.marker("shaft"),38)
		Sound.play(self,"warning",-12)
	if not rules.active: _result()
	else: _say(message)

func _use_relic() -> void:
	if relic_delay>0: return
	var lock_target: String="lock" if _target()=="lock" else ""
	var was: int=rules.relic_charges
	var message: String=rules.burn(lock_target)
	if rules.relic_charges<was:
		relic_delay=0.6
		walker.fire_relic()
		if not lock_target.is_empty(): station.set_used("lock")
	_say(message)

func _on_death() -> void:
	if not rules.active: return
	rules.fail("行者失联，乾坤匣由搭档回收")
	_result.call_deferred()

func _on_defeated(kind: String) -> void:
	var msg: String=rules.defeat(kind)
	if kind=="boss" and rules.boss_dead: station.show_sun()
	if not msg.is_empty(): _say(msg,7)

func _rage() -> void:
	rules.set_boss_rage()
	_say("祭司祭出神树根脉 · 持续停电",5)

func _noise(pos: Vector3, strength: float) -> void:
	for mob in enemies:
		if is_instance_valid(mob) and not mob.is_queued_for_deletion(): mob.hear_noise(pos,strength)

func _say(message: String, duration := 4.0) -> void:
	notice_text=message
	notice_time=duration

func _result() -> void:
	if panel=="result": return
	_show_home()
	panel="result"
	ui.results(rules.last_result)

func _update_hud() -> void:
	var secs:=ceili(rules.time_left)
	ui.status_line.text="%s     /     %02d:%02d     %s" % [_zone(),secs/60,secs%60,"持续熄灯" if rules.boss_dark else ("青铜脉动" if dark else "灯网在线")]
	var guidance: String
	if rules.sealed: guidance="立即撤离 · 祭坛后侧紧急电梯"
	elif rules.boss_dead: guidance="祭司已倒下 · 摧毁镇魂柱，或先取战利品"
	elif rules.blast_open:
		guidance="祭坛已开 · 击败祭司，亲手封印镇魂柱"
		if station.zone_at(walker.position)=="D":
			for mob in enemies:
				if is_instance_valid(mob) and mob.kind=="boss" and mob.hp>0:
					guidance="祭司 · 百面青铜偶     %d / %d    %s" % [mob.hp,mob.max_hp,"神树狂怒" if rules.boss_dark else "面具轮转"]
					break
	elif rules.shaft_state=="running": guidance="机器正在运行 · 再守 %d 秒" % ceili(rules.shaft_left)
	elif rules.shaft_state=="open": guidance="竖井已就绪 · 东端按 E 撤离"
	elif rules.token: guidance="持有站长令 · 西侧可封印，东侧可撤离"
	else: guidance="稳定电池 %d / 2    ·    %s" % [rules.battery_count(),"前往东端维修井" if rules.battery_count()==2 else ("寻找 B2 站务电池" if not rules.used.has("battery1") else "寻找 C 区一号车厢")]
	ui.objective.text=guidance
	ui.compass.text="M 线路    Tab 背包    F 灯%s    V %s" % ["开" if walker.lamp_on else "关","越肩" if walker.third_person else "第一人称"]
	ui.vitality.text="HP %d     STA %d     Q ×%d" % [walker.hp,roundi(walker.stamina),rules.relic_charges]
	ui.ammo_label.text="弹药    %02d   /   %02d" % [walker.ammo,walker.reserve]
	target_id=_target()
	ui.interaction.text=("[ E ]   "+str(NAMES[target_id])) if not target_id.is_empty() else ""
	if scanning>0: ui.interaction.text="读取监控    %.1f 秒" % scanning
	ui.toast.text=notice_text if notice_time>0 else ""
	ui.sight.text="×" if hit_time>0 else "+"
	ui.sight.modulate=Color("#ffb885") if hit_time>0 else Color.WHITE
