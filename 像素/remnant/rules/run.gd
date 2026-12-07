extends RefCounted

signal save_failed(message: String)
const Store = preload("res://remnant/rules/profile_store.gd")
const Items = preload("res://remnant/rules/field_items.gd")
const Campaign = preload("res://remnant/rules/campaign.gd")
const Visits = preload("res://remnant/rules/station_visits.gd")
const Shop = preload("res://remnant/rules/shop_counter.gd")

const RUN_SECONDS := 1500.0
const COLLAPSE_SECONDS := 45.0
const BAG_SLOTS := 30
const PROFILE_PATH := "user://civilization_pawnshop_v11.json"
const SAVED := ["visit","elapsed","time_left","outside_time","shaft_state","shaft_left","away_time",
	"token","blast_open","boss_dead","boss_dark","sealed","lock_open","relic_charges","bandages","incense",
	"used","bag","traits","stats","bonus_kit","field_snapshot","cooldowns","field_artifacts","zone","monitor_left",
	"starting_ammo","starting_reserve","scout_left"]

var profile: Dictionary=Campaign.fresh()
var last_result: Dictionary={}
var active:=false
var replay:=false
var visit:=1
var elapsed:=0.0
var time_left:=RUN_SECONDS
var outside_time:=0.0
var shaft_state:="idle"
var shaft_left:=0.0
var away_time:=0.0
var monitor_left:=0.0
var scout_left:=0.0
var token:=false
var blast_open:=false
var boss_dead:=false
var boss_dark:=false
var sealed:=false
var lock_open:=false
var pulse_dark:=false
var relic_charges:=3
var bandages:=2
var incense:=1
var bonus_kit:=false
var starting_ammo:=6
var starting_reserve:=24
var used:Dictionary={}
var bag:Array=[]
var traits:Array=[]
var stats:Dictionary={}
var cooldowns:Dictionary={}
var field_artifacts:Array=[]
var field_snapshot:Dictionary={}
var zone:="A"
var save_warning:=""
var _store:=Store.new()
var _official:Dictionary={}
var _run_id:=0
var _checkpoint_age:=0.0

func load_profile(path: String=PROFILE_PATH) -> void:
	active=false
	replay=false
	_official={}
	profile=Campaign.fresh()
	profile.merge(_store.read(path),true)
	last_result=profile.last_result.duplicate(true)
	if profile.pending.is_empty():return
	var pending:Dictionary=profile.pending
	_run_id=int(pending.run_id)
	if profile.settled_run_ids.has(str(_run_id)):return
	for id in SAVED:
		if pending.has(id):set(id,pending[id])
	active=true
	_update_pulse()

func can_enter() -> bool:
	return not active and Campaign.open_rift(profile)

func start_run(as_replay:=false, practice_visit:=1) -> bool:
	if active or (not as_replay and not can_enter()):return false
	var before:=profile.duplicate(true)
	replay=as_replay
	if replay:
		_official=profile
		profile=profile.duplicate(true)
		profile.merge({"closed":false,"breached":false,"entry_locked":false,"terminal":false,"claimed":[],"corpse":{},
				"equipped":["fire",""],"broken_artifacts":[],"entries_used":clampi(practice_visit,1,3)-1,"days_remaining":7},true)
	visit=int(profile.entries_used)+1
	profile.entries_used=visit
	_run_id=int(profile.serial)+1
	profile.serial=_run_id
	if int(profile.seed)==0:profile.seed=randi_range(1,2147483646)
	traits=profile.next_traits.duplicate() if visit>1 else []
	if replay:traits=["patrol","gate"].slice(0,visit-1)
	active=true
	elapsed=0
	time_left=RUN_SECONDS
	outside_time=0
	_checkpoint_age=0
	away_time=0
	monitor_left=0
	scout_left=0
	shaft_state="idle"
	shaft_left=0
	token=false
	blast_open=false
	boss_dead=false
	sealed=false
	lock_open=false
	pulse_dark=false
	boss_dark=false
	relic_charges=3
	bandages=2
	incense=1
	bonus_kit=int(profile.kit)>0 or bool(profile.relief_kit)
	starting_ammo=6 if replay else int(profile.loaded_rounds)
	starting_reserve=24 if replay else mini(180,int(profile.reserve_rounds)+(12 if bonus_kit else 0))
	if profile.relief_kit:bandages+=1
	profile.relief_kit=false
	if bonus_kit:profile.kit=int(profile.kit)-1
	bag=[]
	used={}
	stats={}
	cooldowns={}
	field_artifacts=[]
	field_snapshot={}
	zone="A"
	last_result={}
	Campaign.note(profile,"J_BR_001")
	if visit>1:Campaign.note(profile,"J_BR_009" if visit==2 else "J_BR_010")
	if not _checkpoint():
		profile=before
		active=false
		return false
	return true

func _persist() -> bool:
	if replay:return true
	var success:=_store.write(profile)
	save_warning="" if success else "暂时无法写入本机存档"
	if not success:save_failed.emit(save_warning)
	return success

func _checkpoint() -> bool:
	if replay:return true
	var pending:Dictionary={"run_id":_run_id}
	for id in SAVED:
		var value:Variant=get(id)
		pending[id]=value.duplicate(true) if value is Dictionary or value is Array else value
	profile.pending=pending
	_checkpoint_age=0
	return _persist()

func save_field(data: Dictionary) -> void:
	if not active:return
	field_snapshot=data.duplicate(true)
	if data.has("zone"):zone=str(data.zone)
	_checkpoint()

func record_event(id: String, amount:=1.0) -> void:
	if not active or amount<=0:return
	if id in ["shot","light_seconds","fire_damage","damage","crouch_seconds","move_seconds","combat_seconds","shortcut","outer_loot","melee_kill"]:
		stats[id]=float(stats.get(id,0.0))+amount

func note(id: String) -> bool:
	var fresh:=Campaign.note(profile,id)
	if fresh:
		if active:_checkpoint()
		else:_persist()
	return fresh

func battery_count() -> int:
	if shaft_state!="idle":return 0
	return int(used.has("battery1"))+int(used.has("battery2"))

func _satisfied_roots() -> bool:
	return used.has("root1") and used.has("root2")

func exit_id() -> String:
	return "shaft2" if visit==3 else "shaft"

func interaction_seconds(id: String) -> float:
	match Items.canonical(id):
		"lift","pillar","backup","monitor":return 3.0
		"root1","root2":return 2.0
	return 0.0

func interact(marker: String) -> String:
	if not active:return "行动已结束"
	var id:=Items.canonical(marker)
	if sealed and id not in ["lift","BR07"]:return "镇魂柱已毁，立即前往 X3"
	if used.has(id) and id not in ["shaft","shaft2","corpse"]:return "此处已处理"
	if Items.FINDS.has(id) and id.begins_with("BR"):
		return _loot(id)
	var message: String
	match id:
		"battery1","battery2":
			used[id]=true
			Campaign.note(profile,"J_BR_007")
			message="取得稳定锚电池 %d/2（任务专用槽）" % battery_count()
		"station_key":
			token=true
			message="从黑鸦二号车厢取得青铜站长令"
		"key":message="取得失物金库钥匙"
		"lock":
			if not used.has("key"):return "需要商业街柜台的钥匙，或使用合适的奇物"
			lock_open=true
			message="金库内闩已打开"
		"monitor":
			monitor_left=60.0
			message="监控接入 60 秒 · 仅覆盖站台设备区"
		"gate":message="检票闸机发出警报"
		"root1","root2":
			if visit!=2:return "当前设备未被根须缠绕"
			message="已切断供能根须"
		"fuse":
			if visit!=3:return "备援线路无需切换"
			message="取得备援保险丝，返回 B2 控制台"
		"backup":
			if visit!=3 or not used.has("fuse"):return "需在第三次探索取得 C2 备援保险丝"
			message="备援供电恢复，前往 C4 员工坡道"
		"shaft","shaft2":return _operate_exit(id)
		"blast":
			if not token:return "需到 C2 黑鸦二号车厢取得站长令"
			blast_open=true
			message="站长令门已开启"
		"pillar":
			if not boss_dead:return "祭司仍守护镇魂柱"
			sealed=true
			profile.closed=true
			profile.corpse={}
			boss_dark=false
			pulse_dark=false
			time_left=COLLAPSE_SECONDS
			Campaign.note(profile,"J_BR_013")
			message="裂隙已永久封印 · 45 秒内撤往 X3"
		"lift":
			if not sealed:return "镇魂柱完整，X3 紧急电梯无法使用"
			_finish(true,"经 X3 紧急电梯逃生")
			return "紧急电梯抵达地面"
		"corpse":return _recover()
		"artifact_jade","artifact_compass":
			var art:=id.trim_prefix("artifact_")
			if profile.owned_artifacts.has(art) or profile.claimed.has(art):return "该件奇物已经取走"
			if not Items.insert(bag, Items.find_item(art,_run_id)):return "行囊空间不足"
			field_artifacts.append(art)
			profile.claimed.append(art)
			message="取得%s，可在奇物槽装配" % Shop.ARTIFACT_NAMES[art]
		"shrine":
			relic_charges=3
			message="祭坛使灵韵回满三珠，神树听见了动静"
		"boss_supply":
			bandages+=1
			incense+=1
			message="补给柜 · 左轮弹 %d 发、绷带与线香各一" % (30+6*(visit-1))
		"supply":message="先遣箱 · 左轮弹六发，旧便签已归档"
		"ammo_b2","ammo_c1":message="站务补给 · 左轮弹十二发"
		"smg":message="取得黑鸦小队改装冲锋枪"
		_:return "没有可操作的目标"
	used[id]=true
	_checkpoint()
	return message

func _loot(id: String) -> String:
	if id=="BR07" and (not sealed or time_left>35.0):return "核心摧毁十秒后，神树残枝才会显现"
	if id=="BR05" and not lock_open:return "失物金库仍然锁着"
	if id=="BR08" and not blast_open:return "站长令门后的铭片尚不可及"
	var kind:=id
	if id=="BR06" and visit==1:
		kind="BR05" if not profile.claimed.has("BR05") else "BR02"
	if profile.claimed.has(kind):return "这里的旧物已经取走"
	var item:=Items.find_item(kind,_run_id)
	if not Items.insert(bag,item):return "普通行囊空间不足，任务专用槽仍可使用"
	used[id]=true
	profile.claimed.append(kind)
	if id in ["BR01","BR02","BR03"]:record_event("outer_loot")
	profile.journal["seen_"+kind]="见闻 · %s（尚待带回登记）" % item.label
	_checkpoint()
	return "已收起%s · %d 格" % [item.label,item.slots]

func _operate_exit(id: String) -> String:
	if id!=exit_id():return "东维修竖井已毁，改用 C4 员工坡道 X2" if visit==3 else "员工坡道未启用，请去 X1 东维修竖井"
	if shaft_state=="open":
		_finish(true,"经 %s 带回行囊" % ("X2 员工坡道" if visit==3 else "X1 东维修竖井"))
		return "行动结算"
	if shaft_state=="running":return "设备已运转，剩余 %d 秒" % ceili(shaft_left)
	if battery_count()!=2:return "需要 B2 和 C1 的两块稳定锚电池"
	if visit==2 and not _satisfied_roots():return "切断附近两处供能根须后启动竖井"
	if visit==3 and not used.has("backup"):return "请带 C2 保险丝返回 B2 恢复备援供电"
	shaft_state="running"
	shaft_left=Visits.HOLD[visit-1]
	_checkpoint()
	return "两块电池就位 · 留在装置四米内坚守 %d 秒" % ceili(shaft_left)

func defeat(kind: String) -> String:
	if not active or sealed:return ""
	if kind=="boss" and blast_open and not boss_dead:
		boss_dead=true
		boss_dark=false
		_checkpoint()
		return "祭司已倒下，须亲手摧毁镇魂柱"
	return "重甲卫倒下，站长令在 C2 黑鸦车厢内" if kind=="guard" else ""

func set_boss_rage() -> void:
	if active and blast_open and not boss_dead and not sealed:
		boss_dark=true
		pulse_dark=false
		_checkpoint()

func pulse_period() -> float:
	return maxf(70.0,float(Visits.PERIOD[visit-1])*(0.9 if int(profile.days_remaining)<=2 else 1.0))

func _update_pulse() -> void:
	var period:=pulse_period()
	var first:=maxf(90.0,period)
	pulse_dark=not sealed and not boss_dark and outside_time>=first and fmod(outside_time-first,period)<float(Visits.DARK[visit-1])

func tick(delta: float,in_exit_radius:=true,outside_entry:=true) -> void:
	if not active or delta<=0:return
	var dt:=minf(delta,time_left)
	elapsed+=dt
	time_left=maxf(0.0,time_left-dt)
	if time_left<=0.0:
		_finish(false,"坍塌逃生超时" if sealed else "二十五分钟行动时限已到")
		return
	if outside_entry or outside_time>0.0:outside_time+=dt
	_update_pulse()
	monitor_left=maxf(0.0,monitor_left-dt)
	scout_left=maxf(0.0,scout_left-dt)
	for key in cooldowns:cooldowns[key]=maxf(0.0,float(cooldowns[key])-dt)
	if not sealed and shaft_state=="running":
		var valid:=dt if in_exit_radius else minf(dt,maxf(0.0,2.0-away_time))
		away_time=0.0 if in_exit_radius else away_time+dt
		shaft_left=maxf(0.0,shaft_left-valid)
		if shaft_left<=0:shaft_state="open"
	_checkpoint_age+=dt
	if _checkpoint_age>=8.0:_checkpoint()

func fail(reason: String="行动失败") -> String:
	if not active:return "本次行动已结算"
	_finish(false,reason)
	return reason

func _finish(survived: bool,reason: String) -> void:
	if not active:return
	active=false
	var gear:Dictionary=field_snapshot.get("walker",{})
	var sidearm_equipped:=int(gear.get("weapon",1))==1
	profile.loaded_rounds=int(gear.get("ammo" if sidearm_equipped else "other_ammo",starting_ammo)) if survived else 0
	profile.reserve_rounds=int(gear.get("reserve" if sidearm_equipped else "other_reserve",starting_reserve)) if survived else 0
	last_result=Campaign.settle(profile,_run_id,survived,sealed,visit,bag,traits,stats,zone,reason)
	if replay:
		last_result=last_result.duplicate(true)
		last_result.replay=true
		last_result.reward=0
		profile=_official
		_official={}
	else:_persist()
	bag=[]

func corpse_zone() -> String:
	if profile.corpse.is_empty() or profile.closed or profile.terminal or profile.entry_locked or int(profile.day)>int(profile.corpse.expires_day):return ""
	return str(profile.corpse.zone)

func _recover() -> String:
	if corpse_zone().is_empty():return "这里没有可回收的遗物包"
	var left:Array=[]
	var recovered:=0
	for item: Dictionary in profile.corpse.items:
		if Items.insert(bag,item):recovered+=1
		else:left.append(item)
	if left.is_empty():
		profile.corpse={}
		used.corpse=true
	else:profile.corpse["items"]=left
	_checkpoint()
	return "回收遗物 %d 件 · 包中余 %d 件" % [recovered,left.size()]

func weight() -> float:
	var total:=0.0
	for item:Dictionary in bag:total+=float(item.weight)
	return total

func grid_used() -> int:
	var count:=0
	for item:Dictionary in bag:count+=int(item.slots)
	return count

func rotate_item(id: String) -> String:
	if not active or not Items.rotate(bag,id):return "当前位置无法旋转"
	_checkpoint()
	return "已旋转物品"

func discard(id: String) -> String:
	if not active:return "仅在行动时整理背包"
	for i in bag.size():
		if bag[i].id!=id:continue
		var item:Dictionary=bag.pop_at(i)
		if field_artifacts.has(item.kind):
			field_artifacts.erase(item.kind)
			for slot in range(profile.equipped.size()):
				if profile.equipped[slot]==item.kind:profile.equipped[slot]=""
		_checkpoint()
		return "已丢弃%s" % item.label
	return "未找到物品"

func use_bandage() -> String:
	if not active or bandages<=0:return "没有可用绷带"
	bandages-=1
	_checkpoint()
	return "已使用绷带，恢复二十生命并止血"

func use_incense() -> String:
	if not active or incense<=0 or relic_charges>=3:return "灵韵已满或线香不足"
	incense-=1
	relic_charges+=1
	_checkpoint()
	return "线香恢复一珠灵韵"


func use_artifact(slot: int, context: String="combat", confirm_overdraft:=false) -> Dictionary:
	var result:Dictionary={"ok":false,"needs_confirmation":false,"message":"","effect":""}
	if not active or slot<0 or slot>=profile.equipped.size():
		result.message="无法使用奇物"
		return result
	var id:=str(profile.equipped[slot])
	if id=="" or profile.broken_artifacts.has(id) or (not profile.owned_artifacts.has(id) and not field_artifacts.has(id)):
		result.message="该槽没有完好的奇物"
		return result
	if float(cooldowns.get(id,0))>0:
		result.message="奇物冷却还需 %d 秒" % ceili(cooldowns[id])
		return result
	if context=="lock" and lock_open:
		result.message="金库已经开启"
		return result
	if context in ["root1","root2"] and (visit!=2 or used.has(context)):
		result.message="该节点无需熔断"
		return result
	var effect: String
	match id:
		"fire":
			effect={"combat":"fire_attack","escape":"fire_wall","search":"fire_light","lock":"melt","root1":"melt","root2":"melt"}.get(context,"")
		"jade":
			effect={"combat":"jade_stun","escape":"jade_decoy","search":"jade_scout","lock":"jade_scout"}.get(context,"")
		"compass":
			effect={"combat":"compass_disrupt","escape":"compass_exit","search":"compass_search","cache":"compass_pull"}.get(context,"")
	if effect=="":
		result.message="这件奇物不适用于此处"
		return result
	if effect=="compass_pull" and used.has("BR06"):
		result.message="悬箱已经收取"
		return result
	var cost:=2 if effect=="jade_decoy" else 1
	if cost>relic_charges and not confirm_overdraft:
		result.needs_confirmation=true
		result.message="灵韵不足，确认透支？累计三次将使归器 +2。"
		if int(profile.overdraft)==2 and int(profile.curse_units)>=98*Campaign.UNIT:result.message="本次透支将导致岁除，确定继续？"
		return result
	if cost>relic_charges:
		profile.overdraft=int(profile.overdraft)+1
		if int(profile.overdraft)>=3:
			profile.overdraft=0
			Campaign.modify_curse(profile,2*Campaign.UNIT)
			stats.overdraft_gain=float(stats.get("overdraft_gain",0))+2.0
	relic_charges=maxi(0,relic_charges-cost)
	if profile.terminal:
		_finish(false,"奇物反噬触发岁除")
		result.message="归器已达极限，程潜化为青铜像"
		return result
	cooldowns[id]=16.0 if id=="jade" else 12.0
	result.ok=true
	result.effect=effect
	result.message="%s · 余灵 %d 珠" % [Shop.ARTIFACT_NAMES[id],relic_charges]
	if effect=="jade_scout":
		scout_left=6.0
		result.message="离魂六秒 · 到金库内侧拨闩"
	elif context=="lock" and effect=="melt":
		lock_open=true
		used.lock=true
		result.message="失物金库的内闩已打开"
	elif context in ["root1","root2"] and effect=="melt":
		used[context]=true
		result.message="铜根被熔断"
	elif effect=="compass_pull":
		result.message=_loot("BR06")
	_checkpoint()
	return result

func scout_latch() -> String:
	if not active or sealed or scout_left<=0:return "需在离魂窗口内拨动内闩"
	if lock_open:return "金库已经开启"
	lock_open=true
	used.lock=true
	_checkpoint()
	return "从内侧拨开了金库插销"

func equip_artifact(id: String,slot:=0) -> String:
	if slot<0 or slot>1:return "无效的奇物槽"
	if slot==1 and profile.owned_artifacts.size()+field_artifacts.size()<2:return "带回或取得第二件奇物后开放"
	if id!="" and not profile.owned_artifacts.has(id) and not (active and field_artifacts.has(id)):return "尚未取得此奇物"
	if id!="" and profile.broken_artifacts.has(id):return "奇物已经碎裂，请先修复"
	for i in range(profile.equipped.size()):
		if i!=slot and profile.equipped[i]==id:profile.equipped[i]=""
	profile.equipped[slot]=id
	if active:_checkpoint()
	else:_persist()
	return "奇物槽 %d · %s" % [slot+1,Shop.ARTIFACT_NAMES.get(id,"空")]

func repair_artifact(id: String="") -> String:
	if active:return "仅可在工作台修复"
	var msg:=Shop.repair(profile,id)
	_persist()
	return msg

func natural_phase() -> String:
	if profile.closed:return "已封印"
	var days:=int(profile.days_remaining)
	if days>=6:return "成"
	if days>=3:return "住"
	if days>=1:return "坏"
	return "空"

func expected_bounty(tier: int) -> int:
	return roundi(Visits.BOUNTY[clampi(tier,1,3)-1]*(1.5 if int(profile.days_remaining) in [1,2] else 1.0))

func trait_label(id: String) -> String:
	return Visits.DESCRIPTIONS.get(id,id)

func event_label(id: String) -> String:
	return {"death":"留形失岁","seal":"封印缓解","collection":"首次收录","day":"自然推进与日限","overdraft":"透支反噬"}.get(id,id)

func rest() -> String:
	if active or profile.terminal:return "当前无法休息"
	Campaign.advance_day(profile,false)
	_persist()
	return "休整一天 · 裂隙与生日期限同步推进"

func trade(action: String,id: String="") -> String:
	if active:return "请先回到岁余旧物铺"
	var msg:=Shop.trade(profile,action,id)
	_persist()
	return msg

func appraise(id: String="") -> String:return trade("appraise",id)
func sell(id: String="") -> String:return trade("sell",id)
func exhibit(id: String="") -> String:return trade("exhibit",id)

func buy_kit() -> String:
	if active:return "请在出发前整备"
	var msg:=Shop.buy_kit(profile)
	_persist()
	return msg

func claim_aid() -> String:
	if active or profile.terminal:return "当前无法承接委托"
	var msg:=Shop.aid(profile)
	_persist()
	return msg


func available_artifacts() -> Array:
	var ids:Array=profile.owned_artifacts.duplicate()
	if active:
		for id in field_artifacts:
			if not ids.has(id):ids.append(id)
	return ids

func second_slot_open() -> bool:
	return available_artifacts().size()>=2

func move_item(id: String,x: int,y: int) -> String:
	if not active:return "只能在行动中整理行囊"
	for item:Dictionary in bag:
		if item.id==id:
			if not Items.can_fit(bag,x,y,item.width,item.height,id):return "目标格已有占用或越界"
			item.x=x
			item.y=y
			_checkpoint()
			return "已移动旧物"
	return "未找到物品"

func object_exhausted(marker: String) -> bool:
	var id:=Items.canonical(marker)
	if id=="BR06" and visit==1:
		return profile.claimed.has("BR05") and profile.claimed.has("BR02")
	if id.begins_with("artifact_"):return profile.claimed.has(id.trim_prefix("artifact_"))
	return id.begins_with("BR") and profile.claimed.has(id)
