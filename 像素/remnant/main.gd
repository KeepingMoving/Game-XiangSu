extends Node3D

const Rules = preload("res://remnant/rules/run.gd")
const Shop = preload("res://remnant/world/shop.gd")
const Session = preload("res://remnant/station_session.gd")
const Desk = preload("res://remnant/ui/desk_view.gd")
const FieldUI = preload("res://remnant/ui/field_ui.gd")
const Objects = preload("res://remnant/world_interaction.gd")
const Controls = preload("res://remnant/actors/controls.gd")

@export_file("*.json") var profile_path := "user://civilization_pawnshop_v11.json"
@export_file("*.cfg") var controls_path := "user://civilization_controls_v11.cfg"
var rules := Rules.new()
var controls := Controls.new()
var desk := Desk.new()
var ui := FieldUI.new()
var field
var shop_world
var panel := "home"
var _note := ""
var _note_left := 0.0
var _refresh := 0.0
var _overdraft_slot := 0
var _overdraft_context := ""
var _moving_item := ""
var _rebind := ""

func _ready() -> void:
	rules.load_profile(profile_path)
	controls.load_settings(controls_path)
	rules.save_failed.connect(_say)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(desk)
	layer.add_child(ui)
	desk.action.connect(_action)
	ui.action.connect(_action)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var saved_actor: Dictionary=rules.field_snapshot.get("walker",{})
	if rules.active and float(saved_actor.get("hp",1))<=0:
		rules.fail("上次在%s失联" % rules.zone)
		_result()
	else:
		_home()
	var sdk := get_node_or_null("/root/Zaohua")
	if sdk: sdk.call_deferred("game_loaded")

func _notification(event: int) -> void:
	if event==NOTIFICATION_APPLICATION_FOCUS_OUT and panel=="field" and is_instance_valid(field):
		_page("pause")

func _home(text := "") -> void:
	if is_instance_valid(field):
		remove_child(field)
		field.queue_free()
		field=null
	if not is_instance_valid(shop_world):
		shop_world=Shop.new()
		add_child(shop_world)
	panel="home"
	ui.hide()
	desk.show()
	desk.home(rules,text if text else rules.save_warning)

func _action(id: String) -> void:
	match id:
		"home": _home()
		"board":
			panel="board"
			desk.board(rules)
		"start": _enter(false)
		"resume_run": _enter(true)
		"shop":
			panel="shop"
			desk.shop(rules,"")
		"guide":
			panel="guide"
			desk.guide()
		"settings":
			if is_instance_valid(field): _page("confirm")
			panel="settings"
			_rebind=""
			desk.show()
			desk.settings(controls,"")
		"settings_back":
			if is_instance_valid(field): _page("pause")
			else: _home()
		"settings_reset":
			desk.settings(controls,controls.reset_defaults())
		"cat","father","ticket","display":
			_home(Desk.SHOP_STORIES[id])
		"bag","map","pause","journal": _page(id)
		"resume": _resume()
		"rest_prompt":
			panel="confirm"
			desk.confirm_page("歇业一天","生日与裂隙期限都将推进一天，已经用去的进入资格不会恢复。","rest","board")
		"confirm/rest":
			var msg: String=rules.rest()
			panel="board"
			desk.board(rules,msg)
		"abandon_prompt":
			_page("confirm")
			desk.confirm_page("放弃下潜","本次按失联结算：携带物掉落，留形增加失岁，已用的进入资格仍然消耗。","abandon","resume")
		"confirm/abandon":
			field.checkpoint()
			rules.fail("主动放弃本次下潜")
			_result()
		"confirm/overdraft":
			_resume()
			field.artifact(_overdraft_slot,true,_overdraft_context)
		"buy","aid":
			var msg: String=rules.buy_kit() if id=="buy" else rules.claim_aid()
			desk.shop(rules,msg)
		_: _item_action(id)

func _item_action(id: String) -> void:
	var parts:=id.split("/",true,1)
	if parts.size()!=2: return
	var verb: String=parts[0]
	var arg: String=parts[1]
	var msg := ""
	match verb:
		"bind":
			_rebind=arg
			desk.settings(controls,"为「%s」按一个键，Esc 取消。" % Controls.LABELS[arg])
			return
		"angle","look":
			var angle: float=float(arg) if verb=="angle" else controls.angle
			var ahead: float=float(arg) if verb=="look" else controls.lookahead
			desk.settings(controls,controls.set_camera(angle,ahead))
			return
		"practice":
			if not rules.active: _enter(false,int(arg))
			return
		"sell","exhibit","appraise","market","donate": msg=rules.trade(verb,arg)
		"repair": msg=rules.repair_artifact(arg)
		"equip0","equip1": msg=rules.equip_artifact(arg,0 if verb=="equip0" else 1)
		"discard": msg=rules.discard(arg)
		"turn": msg=rules.rotate_item(arg)
		"select":
			_moving_item=arg
			msg="点一个空格作左上角，将物品移到那里。"
		"place":
			var xy:=arg.split(",")
			if _moving_item and xy.size()==2: msg=rules.move_item(_moving_item,int(xy[0]),int(xy[1]))
			_moving_item=""
		_: return
	if is_instance_valid(field):
		ui.bag(rules,msg,_moving_item)
	else:
		desk.shop(rules,msg)

func _enter(resume_saved: bool, practice := 0) -> void:
	if is_instance_valid(field): return
	if not resume_saved and not rules.start_run(practice>0,practice):
		desk.board(rules,"入口当前不可用")
		return
	if not rules.active: return
	if is_instance_valid(shop_world):
		remove_child(shop_world)
		shop_world.queue_free()
		shop_world=null
	field=Session.new()
	field.controls=controls
	add_child(field)
	field.notice.connect(_say)
	field.ended.connect(_result,CONNECT_DEFERRED)
	field.overdraft_requested.connect(_overdraft)
	field.setup(rules)
	_resume()

func _resume() -> void:
	if not is_instance_valid(field) or not rules.active: return
	panel="field"
	_moving_item=""
	desk.hide()
	ui.show()
	ui.field()
	field.process_mode=Node.PROCESS_MODE_INHERIT
	field.walker.set_control(true)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	_refresh=0

func _page(id: String) -> void:
	var in_field:=is_instance_valid(field)
	if not in_field and id!="journal": return
	if in_field:
		field.cancel_hold()
		field.walker.set_control(false)
		field.checkpoint()
		field.process_mode=Node.PROCESS_MODE_DISABLED
	panel=id
	var book := id in ["journal","confirm"]
	desk.visible=book
	ui.visible=not book
	match id:
		"journal": desk.journal(rules,"resume" if in_field else "home")
		"bag": ui.bag(rules)
		"map": ui.map_page(field.area_name(),rules,"监控接入中，仅显示站台设备覆盖的区域。" if rules.monitor_left>0 else "")
		"pause": ui.pause_page()

func _overdraft(slot: int, context: String) -> void:
	_overdraft_slot=slot
	_overdraft_context=context
	_page("confirm")
	var lethal: bool=int(rules.profile.overdraft)==2 and int(rules.profile.curse_units)>=29400
	desk.confirm_page("透支灵韵","本次将导致归器达到 100%，触发岁除。" if lethal else "灵韵已不足。每累计三次透支，归器增加两个百分点。","overdraft","resume")

func _result() -> void:
	if panel=="result" or rules.active: return
	_home()
	panel="result"
	desk.results(rules)

func _input(event: InputEvent) -> void:
	if panel=="settings" and event is InputEventKey and event.pressed and not event.echo and not _rebind.is_empty():
		var msg: String="已取消"
		if event.physical_keycode!=KEY_ESCAPE: msg=controls.bind(_rebind,event.physical_keycode)
		_rebind=""
		desk.settings(controls,msg)
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(field) or not rules.active: return
	if not event is InputEventKey or event.echo: return
	var key:=event as InputEventKey
	var intent: String=controls.resolve(key)
	if intent=="interact" and not key.pressed:
		field.cancel_hold()
		return
	if not key.pressed: return
	if panel=="settings":
		if intent=="pause": _action("settings_back")
		return
	match intent:
		"pause":
			if panel=="field": _page("pause")
			else: _resume()
		"journal","map","bag":
			if panel=="confirm": return
			var next: String=intent
			if panel==next: _resume()
			else: _page(next)
		"interact","relic1","relic2","bandage","incense":
			if panel!="field": return
			match intent:
				"interact": field.begin_interaction()
				"relic1","relic2": field.artifact(0 if intent=="relic1" else 1)
				"bandage":
					if rules.bandages>0 and field.walker.use_bandage():
						_say(rules.use_bandage())
						field.checkpoint()
					else: _say("当前无需绷带，或绷带已经用完。")
				"incense": _say(rules.use_incense())
		_: return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if panel!="home" or not is_instance_valid(shop_world): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var id: String=shop_world.inspect_at(event.position)
		if id: _action(id)

func _say(message: String, seconds := 4.0) -> void:
	_note=message
	_note_left=seconds

func _process(dt: float) -> void:
	if panel!="field" or not is_instance_valid(field) or not rules.active: return
	_note_left=maxf(0,_note_left-dt)
	_refresh-=dt
	if _refresh>0: return
	_refresh=0.10
	var player=field.walker
	var seconds:=ceili(rules.time_left)
	ui.status_line.text="%s    ·    %s    ·    %02d:%02d" % [field.area_name(),Desk.visit_name(rules.visit),seconds/60,seconds%60]
	ui.objective.text=_objective()
	ui.compass.text="%s 线路   ·   %s 账册   ·   %s 行囊     " % [controls.key_name("map"),controls.key_name("journal"),controls.key_name("bag")]+("持续熄灯" if rules.boss_dark else ("脉动停电" if rules.pulse_dark else "灯网在线"))
	ui.vitality.text="程潜    HP %d    体力 %d    灵韵 %d / 3" % [player.hp,roundi(player.stamina),rules.relic_charges]
	var bindings:=PackedStringArray()
	for i in 2:
		var id: String=rules.profile.equipped[i]
		var wait_time:=ceili(float(rules.cooldowns.get(id,0)))
		bindings.append("%s %s%s" % [["Q","E"][i],Desk.ART_NAMES.get(id,"空")," %ds"%wait_time if wait_time else ""])
	ui.mode_label.text="  ·  ".join(bindings)+("   流血" if player.bleeding else "")
	ui.ammo_label.text="%s   %02d / %02d" % [player.weapon_name,player.ammo,player.reserve]
	ui.action_text.text="4 绷带 %d    5 线香 %d    %.1f kg" % [rules.bandages,rules.incense,rules.weight()]
	var selected: String=field.closest()
	ui.interaction.text=("[ %s ]   " % controls.key_name("interact")+str(Objects.LABELS.get(selected,selected))) if selected else ""
	var fraction := 0.0
	if field.hold_id:
		var duration: float=rules.interaction_seconds(field.hold_id)
		fraction=field.held/duration
		ui.interaction.text="长按 %s   %s   %.1f s" % [controls.key_name("interact"),Objects.LABELS.get(field.hold_id,"操作"),maxf(0,duration-field.held)]
	elif rules.shaft_state=="running" and not rules.sealed:
		fraction=1.0-rules.shaft_left/float([25,30,40][rules.visit-1])
		ui.interaction.text="设备坚守   %d s    %s" % [ceili(rules.shaft_left),"超出范围，已暂停" if rules.away_time>=2 else "留在装置旁"]
	ui.progress.visible=fraction>0
	ui.progress.value=fraction*100
	ui.toast.text=_note if _note_left>0 else ""
	ui.sight.position=ui.get_local_mouse_position()+Vector2(9,3)
	ui.sight.text="×" if field.hit_time>0 else ""
	var tracks: Array=[]
	if rules.monitor_left>0:
		for actor in field.enemies.values():
			if is_instance_valid(actor) and field.station.area_at(actor.position) in ["C1","C2"]: tracks.append(actor.position)
	var marks: Array=[]
	for key in Objects.MINIMAP_IDS:
		if not field.available(key): continue
		var point: Vector3=field.landmarks[key]
		if field.explored.has(Vector2i(floori(point.x/5),floori(point.z/5))): marks.append({"position":point})
	if field.beacon_left>0 and field.landmarks.has(field.beacon_id):
		var pos: Vector3=field.landmarks[field.beacon_id]
		marks.append({"position":pos})
		ui.toast.text="罗盘指向 %s   ·   %d m" % [Objects.LABELS[field.beacon_id],roundi(player.position.distance_to(pos))]
	ui.map_view.refresh(player.position,player.aim_direction(),marks,tracks,field.explored)

func _objective() -> String:
	if rules.sealed: return "坍塌逃生 · X3 紧急电梯，长按 F 进梯"
	if rules.boss_dead: return "祭司已倒下 · 长按 F 三秒解除镇魂柱"
	if field.boss_engaged:
		for mob in field.enemies.values():
			if is_instance_valid(mob) and mob.kind=="boss":
				return "百面青铜偶    %d / %d    ·    护面 %d" % [mob.hp,mob.max_hp,mob.weak_mask_count()]
	if rules.shaft_state=="open": return "出口就绪 · 进入撤离标记"
	if rules.shaft_state=="running": return "撤离装置启动 · 范围内坚守"
	if rules.battery_count()<2: return "电池 %d / 2    ·    B2 控制室与 C1 站台" % rules.battery_count()
	if rules.visit==2 and not (rules.used.has("root1") and rules.used.has("root2")):
		return "X1 门前 · 切断两处供能根须"
	if rules.visit==3 and not rules.used.has("backup"):
		return "回 B2 恢复备援供电" if rules.used.has("fuse") else "到 C2 黑鸦车厢取备援保险丝"
	return "启用 X2 员工坡道" if rules.visit==3 else "前往东维修竖井 X1 安装电池"
