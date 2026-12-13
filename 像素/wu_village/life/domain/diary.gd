extends RefCounted
## 账本只接收现场已确认的结果。保存失败时不发布回执。
const Storage = preload("storage.gd")
const Trail=preload("trail.gd")
const Catalog = preload("catalog.gd")
const SEGMENT := 720.0
const DAY := 3.0*SEGMENT
const START := Vector3(5.22,0,6.07)
var state: Dictionary
var from_backup := false
var last_error := OK
var slot := 0
var _directory: String
var _writable := false
var _base: Dictionary
var _rng := RandomNumberGenerator.new()

func _init(directory: String = "user://wu_village_v7") -> void:
	_directory = directory
	_rng.randomize()
	_base = {
		"day":1,"elapsed":0.0,"position":START,"yaw":0.0,"pitch":-0.19,
		"seed":_rng.state,"signs":[1,2],"active":0,"people":{},"world":{},"visits":{},
		"bag":{},"owned":{},"balance":0,"total":0,"receipts":{},
		"news":[],"yesterday":[],"history":[],"prefs":{},"serial":0
	}
	_fresh()
	_writable = directory.is_empty()

func _fresh() -> void:
	state = _base.duplicate(true)
	var first := draw(3)+1
	var second := draw(2)+1
	state.signs = [first,second if second<first else second+1]

func draw(modulus: int) -> int:
	if modulus<1: return 0
	_rng.state = state.seed
	var pick := _rng.randi_range(0,modulus-1)
	state.seed = _rng.state
	return pick

func identity(key: String) -> String:
	state.serial += 1
	return key+":"+str(state.serial)

func _file() -> String:
	return _directory.path_join("day%d.sav"%slot)

func load_slot(index: int) -> Error:
	if index<0 or index>=3: return ERR_INVALID_PARAMETER
	slot = index
	from_backup = false
	_writable = false
	var result := Storage.load_file(_file(),_base) if not _directory.is_empty() else {"error":ERR_FILE_NOT_FOUND}
	last_error = result.error
	if last_error==OK:
		state = result.state
		_writable = true
		from_backup = result.get("backup",false)
	elif last_error==ERR_FILE_NOT_FOUND:
		_fresh()
		_writable = true
		return save()
	return last_error

func save() -> Error:
	if not _writable: return ERR_UNAUTHORIZED
	last_error = Storage.commit(_file(),state,_base) if not _directory.is_empty() else OK
	return last_error

func phase() -> int:
	return int(state.elapsed/SEGMENT)

func time_text() -> String:
	var p := phase()
	var mins := (6+p*6)*60 + floori(fmod(state.elapsed,SEGMENT)*(0.25 if p==2 else 0.5))
	return "%02d:%02d" % [floori(mins/60.0),mins%60]

func advance(seconds: float) -> bool:
	if not is_finite(seconds) or seconds<=0 or seconds>DAY*30: return false
	var crossed: bool = state.elapsed+seconds>=(phase()+1)*SEGMENT
	var before := state.duplicate(true) if crossed else {}
	state.elapsed += seconds
	while state.elapsed>=DAY:
		state.elapsed -= DAY
		state.yesterday = state.news
		state.history.push_front({"day":state.day,"news":state.news,"total":state.total})
		if state.history.size()>7: state.history.pop_back()
		state.news = []
		state.day += 1
	if crossed:
		# 已提交时钟、未完成场景换班。中途断开时入口会重做幂等的切段工作。
		state.world.pending_shift = before.day
	if crossed and save()!=OK:
		_restore(state,before)
		return false
	return crossed

func jump() -> bool:
	return advance((phase()+1)*SEGMENT-state.elapsed)

func level() -> int:
	var result := 0
	for n in range(1,Catalog.LEVELS.size()):
		if state.total>=Catalog.LEVELS[n]: result = n
	return result

func count_today(kind: String) -> int:
	return count_on(kind,state.day)

func count_on(kind: String,day: int) -> int:
	var n := 0
	for r in state.receipts.values():
		if r.day==day and r.kind==kind: n += 1
	return n

# 保持模块握着的字典引用有效。仅在磁盘失败时走此路径。
func _restore(live: Dictionary,before: Dictionary) -> void:
	for k in live.keys():
		if not before.has(k): live.erase(k)
	for k in before:
		if live.get(k) is Dictionary and before[k] is Dictionary:
			_restore(live[k],before[k])
		elif live.get(k) is Array and before[k] is Array:
			live[k].assign(before[k])
		else: live[k] = before[k]

## 返回 -1 时本次变化与收据均未提交，0 为重演或已到上限。
func confirm(kind: String,key: String,stamps: Array,change: Callable) -> int:
	var before := state.duplicate(true)
	change.call()
	var gain := _record(kind,key,stamps)
	if save()==OK: return gain
	_restore(state,before)
	return -1

func settle(kind: String,key: String,stamps: Array=[],contributed:=true) -> int:
	if not contributed: return 0
	return maxi(0,confirm(kind,key,stamps,func(): pass))

## 补记只从前夜已完成且未登记的记录读取凭据，不让昨日占用今天的席位。
func file_dinner(day: int,key: String,change: Callable) -> int:
	var pending: Dictionary=state.world.get("visits",{}).get("deferred",{})
	if day<1 or day>=state.day or not pending.get(day,{}).has(key): return 0
	var before:=state.duplicate(true)
	var gain:=_record("party",key,pending[day][key],day)
	if gain<=0: return 0
	pending.erase(day)
	change.call()
	if save()==OK: return gain
	_restore(state,before)
	return -1

func _record(kind: String,key: String,stamps: Array,day:=0) -> int:
	if day==0: day=state.day
	if key.is_empty(): return 0
	var ref := kind+"/"+key
	var gain := 0
	var extra := 0
	var unique := []
	for stamp in stamps:
		if Catalog.STAMPS.has(stamp) and stamp not in unique:
			unique.append(stamp)
			extra += Catalog.STAMPS[stamp]
	match kind:
		"tea":
			if key=="welcome": gain = 1
		"event":
			if Catalog.EVENTS.has(key): gain = 6+mini(4,extra)
		"party":
			if Catalog.PARTIES.has(key) and count_on(kind,day)==0: gain = 5+mini(3,extra)
		"fish":
			if Catalog.FISH.has(key): gain = 2
		"favor":
			ref += "/"+str(state.day)
			if count_today(kind)<3: gain = 3
	if not gain or state.receipts.has(ref): return 0
	state.receipts[ref] = {"day":day,"kind":kind,"key":key,"gain":gain,"stamps":unique}
	if kind=="event":
		var item: Dictionary=state.world.get("stories",{}).get(key,{})
		if item.has("proof"):
			state.receipts[ref].proof=item.proof.duplicate(true)
			state.receipts[ref].method=item.method
			state.receipts[ref].story=item.title
	state.balance += gain
	state.total += gain
	return gain

func buy(code: String) -> bool:
	if not Catalog.GOODS.has(code) or state.owned.has(code): return false
	var item: Array = Catalog.GOODS[code]
	if state.total<item[2] or state.balance<item[1]: return false
	var where: Dictionary = state.bag if code.begins_with("C") else state.owned
	var before: int = where.get(code,0)
	state.balance -= item[1]
	where[code] = before+1
	if save()==OK: return true
	state.balance += item[1]
	if before>0: where[code] = before
	else: where.erase(code)
	return false

func meet(id: String,story: String,adjust:=1) -> void:
	var visit: Dictionary = state.people.get(id,{"bond":30,"count":0,"day":0,"last":""})
	if id.begins_with("r") and not visit.has("first_day") and visit.day>0:
		visit.first_day=visit.day
	if adjust>=0 and visit.get("first_day",0)==0: visit.first_day=state.day
	elif adjust<0 and not visit.has("first_day"): visit.first_day=0
	visit.bond = clampi(visit.bond+adjust,0,100)
	visit.day = state.day
	visit.count += 1
	visit.last = story
	state.people[id] = visit

func news(id: String,title: String,line: String,priority: int) -> void:
	var items: Array = state.news
	for old in items:
		if old.id==id:
			if old.priority>=priority: return
			items.erase(old)
			break
	var index := 0
	while index<items.size() and items[index].priority>=priority: index += 1
	items.insert(index,{"id":id,"title":title,"line":line,"priority":priority,"time":time_text()})
	if items.size()>3: items.pop_back()
