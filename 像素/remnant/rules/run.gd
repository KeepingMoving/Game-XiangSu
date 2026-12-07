extends RefCounted

signal save_failed(message: String)

const Store = preload("res://remnant/rules/profile_store.gd")
const Items = preload("res://remnant/rules/field_items.gd")
const RUN_SECONDS := 1080.0
const SHAFT_SECONDS := 25.0
const COLLAPSE_SECONDS := 45.0
const BAG_SLOTS := 8
const SAFE_SLOTS := 2
const SEAL_AWARD := 360
const EXTRACTION_AWARD := 45
const KIT_COST := 60

var profile: Dictionary = {}
var last_result: Dictionary = {}
var active := false
var replay := false
var elapsed := 0.0
var time_left := RUN_SECONDS
var pulse_dark := false
var boss_dark := false
var shaft_state := "idle"
var shaft_left := 0.0
var token := false
var blast_open := false
var boss_dead := false
var sealed := false
var lock_open := false
var relic_charges := 0
var bonus_kit := false
var used: Dictionary = {}
var bag: Array = []
var save_warning := ""

var _store := Store.new()
var _run_id := 0


func _init() -> void:
	profile = _fresh_profile()


func _fresh_profile() -> Dictionary:
	return {"version": 1, "money": 30, "crisis": 0, "closed": false, "merit": 0,
		"brooch": true, "stock": [], "display": [], "kit": 0, "serial": 0,
		"pending": {}, "last_result": {}}


func load_profile(path: String = "user://remnant_profile_v1.json") -> void:
	active = false
	profile = _fresh_profile()
	profile.merge(_store.read(path), true)
	last_result = profile.last_result.duplicate(true)
	var checkpoint: Dictionary = profile.pending
	if checkpoint.is_empty():
		return
	# Ordinary field actions do not resume after closing the game. Settle once from the last durable bag.
	replay = false
	active = true
	sealed = bool(checkpoint.get("sealed", false))
	bag = checkpoint.get("bag", []).duplicate(true)
	_finish(false, "上次行动中断，搭档已回收乾坤匣")


func start_run(as_replay: bool = false) -> bool:
	if active or (bool(profile.closed) and not as_replay):
		return false
	replay = as_replay
	active = true
	elapsed = 0.0
	time_left = RUN_SECONDS
	pulse_dark = false
	boss_dark = false
	shaft_state = "idle"
	shaft_left = 0.0
	token = false
	blast_open = false
	boss_dead = false
	sealed = false
	lock_open = false
	relic_charges = 4 if bool(profile.brooch) else 0
	used = {}
	bag = []
	last_result = {}
	bonus_kit = int(profile.kit) > 0
	_run_id = int(profile.serial) + 1
	if not replay:
		profile.serial = _run_id
		if bonus_kit:
			profile.kit = int(profile.kit) - 1
		_checkpoint()
	return true


func interact(id: String) -> String:
	if not active:
		return "行动已结束"
	if sealed and id != "lift":
		return "车站正在坍塌！只能前往祭坛后侧的应急电梯。"
	if used.has(id) and id not in ["shaft", "gate"]:
		return "此处已处理"
	match id:
		"battery1", "battery2":
			bag.append(Items.battery(id, _run_id))
			used[id] = true
			_checkpoint()
			return "已装入稳定电池（%d/2）。集齐后前往站台东侧维修竖井。" % battery_count()
		"curio", "pack", "chest", "sun":
			if id == "chest" and not lock_open:
				return "先开金库门：站务钥匙或火蜥蜴胸针都可开锁。"
			if id == "sun" and not boss_dead:
				return "祭司仍在守卫祭坛"
			var item := Items.find_item(id, _run_id)
			if _cargo_slots() + int(item.slots) > BAG_SLOTS - 2:
				return "主包放不下这件器物。可把小件转入乾坤匣，或丢弃普通器物。"
			bag.append(item)
			used[id] = true
			_checkpoint()
			return "取得%s · 占 %d 格" % [item.label, item.slots]
		"supply":
			used[id] = true
			return "已使用界安局急救与弹药补给"
		"key":
			used[id] = true
			return "取得站务钥匙，可打开商业街失物金库。"
		"lock":
			if not used.has("key"):
				return "缺少站务钥匙。装备火蜥蜴胸针时，也可瞄准锁使用奇物。"
			lock_open = true
			used[id] = true
			return "站务钥匙已打开失物金库"
		"monitor":
			used[id] = true
			return "侦察快照：稳定电池在一号车厢，重甲卫巡守二号车厢。"
		"gate":
			used[id] = true
			return "闸机警报！站台的傩面犬正在调查声源。"
		"shaft":
			return _use_shaft()
		"blast":
			if not token:
				return "防爆门需要站长令。站台上的青铜重甲卫持有它。"
			blast_open = true
			used[id] = true
			return "防爆门已解除。门后是百面青铜偶的祭坛。"
		"pillar":
			if not boss_dead:
				return "祭司仍在维系镇魂柱，先击败百面青铜偶。"
			return _seal()
		"lift":
			if not sealed:
				return "应急电梯锁定。摧毁镇魂柱后才会启用。"
			_finish(true, "经祭坛应急电梯生还")
			return "电梯抵达地面"
		"cache":
			return "残破悬箱需要引力工具，当前装备无法牵引。"
	return "没有可操作的目标"


func _use_shaft() -> String:
	match shaft_state:
		"open":
			_finish(true, "经站台维修竖井生还")
			return "已从维修竖井撤离"
		"running":
			return "维修电机运转中，剩余 %d 秒。" % ceili(shaft_left)
	if battery_count() < 2:
		return "尚缺 %d 块稳定电池：控制室和一号车厢各有一块。" % (2 - battery_count())
	for i: int in range(bag.size() - 1, -1, -1):
		if _is_battery(bag[i]):
			bag.remove_at(i)
	shaft_state = "running"
	shaft_left = SHAFT_SECONDS
	_checkpoint()
	return "电池已插入。维修电机启动，守住 25 秒后可撤离！"


func defeat(kind: String) -> String:
	if not active or sealed:
		return ""
	match kind:
		"guard":
			if token:
				return ""
			token = true
			return "获得青铜站长令 · 可开启站台西侧防爆门"
		"boss":
			if not blast_open or boss_dead:
				return ""
			boss_dead = true
			boss_dark = false
			return "祭司已倒下！可搜取太阳轮，再亲手摧毁镇魂柱。"
	return ""


func set_boss_rage() -> void:
	if active and blast_open and not boss_dead and not sealed:
		boss_dark = true


func burn(target_id: String = "") -> String:
	if not active or sealed:
		return "当前无法唤醒奇物"
	if not bool(profile.brooch):
		return "未装备火蜥蜴胸针"
	if relic_charges <= 0:
		return "胸针充能已耗尽"
	if target_id == "lock" and lock_open:
		return "金库已经开启"
	relic_charges -= 1
	if target_id == "lock":
		lock_open = true
		used["lock"] = true
		return "胸针熔断了门锁 · 余能 %d" % relic_charges
	return "火蜥蜴已唤醒 · 余能 %d" % relic_charges


func _seal() -> String:
	sealed = true
	boss_dark = false
	pulse_dark = false
	time_left = COLLAPSE_SECONDS
	used["pillar"] = true
	if not replay and not bool(profile.closed):
		profile.closed = true
		profile.merit = int(profile.merit) + 1
		profile.crisis = 0
		profile.money = int(profile.money) + SEAL_AWARD
		_checkpoint()
	return "封印成立！45 秒内抵达祭坛后侧电梯。"


func tick(delta: float) -> void:
	if not active or delta <= 0.0:
		return
	var dt := minf(time_left, delta)
	elapsed += dt
	time_left = maxf(0.0, time_left - dt)
	if time_left <= 0.0:
		_finish(false, "未能赶上坍塌电梯" if sealed else "行动时限已到")
		return
	if sealed:
		return
	pulse_dark = elapsed >= 120.0 and fmod(elapsed, 120.0) < 20.0
	if shaft_state == "running":
		shaft_left = maxf(0.0, shaft_left - dt)
		if shaft_left <= 0.0:
			shaft_state = "open"


func fail(reason: String = "行动失败") -> String:
	if not active:
		return "行动已结算"
	_finish(false, reason)
	return reason


func _finish(survived: bool, reason: String) -> void:
	var kept: Array = []
	var lost: Array = []
	for item: Dictionary in bag:
		if _is_battery(item):
			continue
		var returned: Dictionary = item.duplicate(true)
		returned.safe = false
		if survived or bool(item.safe):
			kept.append(returned)
		else:
			lost.append(returned)
	var payout := 0
	if not replay:
		if sealed:
			payout = SEAL_AWARD
		elif survived:
			payout = EXTRACTION_AWARD
			profile.money = int(profile.money) + payout
		if not sealed:
			profile.crisis = mini(3, int(profile.crisis) + 1)
		profile.stock.append_array(kept.duplicate(true))
	last_result = {"survived": survived, "sealed": sealed, "replay": replay,
		"kept": kept, "lost": lost, "reward": payout, "reason": reason}
	active = false
	bag = []
	if not replay:
		profile.pending = {}
		profile.last_result = last_result.duplicate(true)
		_persist()


func _checkpoint() -> void:
	if not replay:
		profile.pending = {"sealed": sealed, "bag": bag.duplicate(true)}
		_persist()


func _persist() -> void:
	if not _store.write(profile):
		save_warning = "本机存档暂时不可写，当前行动可继续"
		save_failed.emit(save_warning)
	else:
		save_warning = ""


func _is_battery(item: Dictionary) -> bool:
	return item.kind == "battery1" or item.kind == "battery2"


func battery_count() -> int:
	var count := 0
	for item: Dictionary in bag:
		if _is_battery(item):
			count += 1
	return count


func grid_used() -> int:
	var count := 0
	for item: Dictionary in bag:
		if not bool(item.safe):
			count += int(item.slots)
	return count


func _cargo_slots() -> int:
	return grid_used() - battery_count()


func safe_used() -> int:
	var count := 0
	for item: Dictionary in bag:
		if bool(item.safe):
			count += int(item.slots)
	return count


func weight() -> float:
	var total := 0.0
	for item: Dictionary in bag:
		total += float(item.weight)
	return total


func toggle_safe(id: String) -> String:
	if not active or sealed:
		return "当前无法整理背包"
	for item: Dictionary in bag:
		if item.id != id:
			continue
		if not bool(item.protectable):
			return "该物品不能放入乾坤匣"
		if bool(item.safe) and _cargo_slots() + int(item.slots) > BAG_SLOTS - 2:
			return "主包已满"
		if not bool(item.safe) and safe_used() + int(item.slots) > SAFE_SLOTS:
			return "乾坤匣只容纳两格小件"
		item.safe = not bool(item.safe)
		_checkpoint()
		return "已收入乾坤匣" if bool(item.safe) else "已移回主包"
	return "没有找到这件物品"


func discard(id: String) -> String:
	if not active or sealed:
		return "当前无法丢弃"
	for i: int in range(bag.size()):
		var item: Dictionary = bag[i]
		if item.id != id:
			continue
		if _is_battery(item):
			return "任务电池固定在电池托位"
		bag.remove_at(i)
		_checkpoint()
		return "已放弃%s" % item.label
	return "没有找到这件物品"


func _stock_index(id: String, known: bool) -> int:
	for i: int in range(profile.stock.size()):
		var item: Dictionary = profile.stock[i]
		if (id.is_empty() or str(item.id) == id) and bool(item.known) == known:
			return i
	return -1


func appraise(id: String = "") -> String:
	if active:
		return "鉴宝台仅在拾遗阁开放"
	var index := _stock_index(id, false)
	if index < 0:
		return "仓库里暂无待鉴物件"
	var item: Dictionary = profile.stock[index]
	Items.appraise(item)
	_persist()
	return "鉴定为%s，估值 ¥%d" % [item.label, int(item.value)]


func sell(id: String = "") -> String:
	if active:
		return "交易柜台仅在拾遗阁开放"
	var index := _stock_index(id, true)
	if index < 0:
		return "请先鉴定一件仓库古物"
	var item: Dictionary = profile.stock.pop_at(index)
	profile.money = int(profile.money) + int(item.value)
	_persist()
	return "售出%s · +¥%d" % [item.label, int(item.value)]


func exhibit(id: String = "") -> String:
	if active:
		return "展柜仅在拾遗阁开放"
	var displayed_kinds: Dictionary = {}
	for displayed: Dictionary in profile.display:
		displayed_kinds[displayed.kind] = true
	var duplicate_found := false
	for i: int in range(profile.stock.size()):
		var item: Dictionary = profile.stock[i]
		if not bool(item.known) or (not id.is_empty() and item.id != id):
			continue
		if displayed_kinds.has(item.kind):
			duplicate_found = true
			continue
		profile.stock.remove_at(i)
		profile.display.append(item)
		_persist()
		return "%s已收入镇店展柜" % item.label
	return "展柜已有同类器物，可将这一件出售" if duplicate_found else "请先鉴定一件仓库古物"


func buy_kit() -> String:
	if active:
		return "整备仅在拾遗阁开放"
	if int(profile.kit) > 0:
		return "下一次行动的补给已经备好"
	if int(profile.money) < KIT_COST:
		return "追加补给需要 ¥%d。基础整备可免费出发。" % KIT_COST
	profile.money = int(profile.money) - KIT_COST
	profile.kit = 1
	_persist()
	return "额外弹药已备好 · 下一次行动携带"


func toggle_brooch() -> String:
	if active:
		return "奇物配置仅在拾遗阁开放"
	profile.brooch = not bool(profile.brooch)
	_persist()
	return "已装备火蜥蜴胸针" if bool(profile.brooch) else "已将火蜥蜴胸针留在店内"
