extends Node
signal discovered(id: String)
signal recorded(index: int)
const Belt := preload("res://scripts/lease/inventory.gd")
const Roll := preload("res://scripts/lease/honor_roll.gd")
const FILE := "user://room404_meta.json"
const LEGACY := "user://save.json"
const EMPTY := Belt.EMPTY
var roll:Roll
var rules: Dictionary
var calendar: Array
var visitors: Array
var ghosts: Dictionary
var endings: Array
var truth_ids: Array = []
var unlocked: Array = []
var case_ids:Array=[]
var case_achievements:Array=[]
var corrupted: bool = false
var unread: bool = false
var betrayed: bool = false
var watched: bool = false
var options: Dictionary = {"mobile":false,"low":false,"quick":false,"music":0.60,"sound":0.82,"voice":0.92,"sensitivity":0.5}
var save_path: String = FILE
var checkpoint: Dictionary = {}

func _ready() -> void:
	roll=Roll.new(_data("achievements"),_data("finales"))
	rules = _data("rules_system")
	visitors = _data("visitors")
	ghosts = _data("ghosts")
	endings = _data("endings")
	calendar = _data("calendar")
	options.mobile = DeviceAdapter.is_mobile
	options.low = options.mobile
	read_profile()
	DeviceAdapter.select(options.mobile)
	PowerGridManager.corruption_changed.connect(set_cognitive_corruption)

func _data(key: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+key+".json"))

func set_cognitive_corruption(value: bool) -> void:
	corrupted = value

func learn(id: String) -> void:
	if id == "" or id in truth_ids or not rules.truths.any(func(r: Dictionary) -> bool: return r.id == id):
		return
	truth_ids.append(id)
	unread = true
	discovered.emit(id)
	roll.check_collection(truth_ids.size(),unlocked.size())
	save()

func record(code: String, gold: bool=false) -> int:
	for i: int in endings.size():
		if String(endings[i].id).get_slice("~",0).get_slice("/",0) == code:
			if i not in unlocked:
				unlocked.append(i)
			betrayed = betrayed or gold
			recorded.emit(i)
			roll.check_collection(truth_ids.size(),unlocked.size())
			save()
			return i
	push_error("Unknown receipt "+code)
	return 0

func award(number:int)->void:
	if roll.unlock(number): save()

## Keep new evidence separate. Older readers reject unknown IDs in the film ledger.
func file_case(id:String)->bool:
	if not EndingDatabase.ENDINGS.has(id):return false
	var first:=id not in case_ids
	if first:
		case_ids.append(id)
		case_achievements=EndingDatabase.achievement_ids(case_ids)
	checkpoint={}
	save()
	return first

func finish(number:int)->void:
	roll.record_ending(number)
	save()

func count(key:String,reset_streak:bool=false)->void:
	roll.count(key,reset_streak)
	save()

func save() -> void:
	if save_path.is_empty():
		return
	var temp: String = save_path+".new"
	var file: FileAccess = FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		push_warning("手账暂时无法写入")
		return
	var payload:Dictionary={"version":5,"case_ids":case_ids,"truths":truth_ids,"unlocked":unlocked,"betrayed":betrayed,"watched":watched,"options":options,"checkpoint":checkpoint,
			"unlocked_achievements":roll.ids,"unlocked_endings":roll.ending_ids,"counters":roll.counters}
	var ok:bool=file.store_string(JSON.stringify(payload))
	file.flush()
	ok = ok and file.get_error()==OK
	file.close()
	if not ok or _read(temp).is_empty():
		push_warning("手账写入未通过校验")
		return
	if not _read(save_path).is_empty():
		if DirAccess.rename_absolute(save_path,save_path+".bak") != OK:
			push_warning("手账备份未成功")
			return
	if DirAccess.rename_absolute(temp,save_path) != OK:
		push_warning("手账替换未成功")

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK: return {}
	var data: Variant = parser.data
	if not data is Dictionary or data.get("version") not in [4.0,5.0]:
		return {}
	if not data.get("truths") is Array or not data.get("unlocked") is Array or not data.get("options") is Dictionary:
		return {}
	for id: Variant in data.truths:
		if not id is String or not rules.truths.any(func(r: Dictionary) -> bool: return r.id == id):
			return {}
	for i: Variant in data.unlocked:
		if not i is float or i < 0 or i >= endings.size() or int(i)!=i:
			return {}
	if not data.get("case_ids",[]) is Array:return {}
	for id:Variant in data.get("case_ids",[]):
		if not id is String or not EndingDatabase.ENDINGS.has(id) or data.case_ids.count(id)!=1:return {}
	if data.version==5:
		if not data.get("counters") is Dictionary: return {}
		for k:String in ["unlocked_achievements","unlocked_endings"]:
			if not data.get(k) is Array: return {}
			for value:Variant in data[k]:
				if not value is String or data[k].count(value)!=1: return {}
				var rows:Array=roll.awards if k=="unlocked_achievements" else roll.finales
				if not rows.any(func(row:Dictionary)->bool:return value==row.id): return {}
		if not data.get("checkpoint") is Dictionary: return {}
		if not data.checkpoint.is_empty() and Belt.migrate(data.checkpoint).is_empty(): return {}
	for k:String in ["truths","unlocked"]:
		for value:Variant in data[k]:
			if data[k].count(value)!=1: return {}
	return data

func read_profile() -> void:
	if save_path.is_empty(): return
	var data: Dictionary = _read(save_path)
	if data.is_empty(): data=_read(save_path+".bak")
	if data.is_empty(): data=_read(save_path+".new")
	if data.is_empty() and save_path==FILE:
		data=_read(LEGACY)
		if data.is_empty(): data=_read(LEGACY+".bak")
	if data.is_empty(): return
	roll.reset(data)
	case_ids=data.get("case_ids",[])
	case_achievements=EndingDatabase.achievement_ids(case_ids)
	truth_ids = data.truths
	unlocked.clear()
	for i: float in data.unlocked:
		unlocked.append(int(i))
	betrayed = data.get("betrayed")==true
	watched = data.get("watched")==true
	for key: String in options:
		var value: Variant = data.options.get(key)
		if typeof(value)==typeof(options[key]):
			options[key] = clampf(value,0.0,1.0) if value is float else value
	checkpoint=Belt.migrate(data.get("checkpoint"),data.version==4)
	roll.check_collection(truth_ids.size(),unlocked.size())
	if data.version==4: save()
