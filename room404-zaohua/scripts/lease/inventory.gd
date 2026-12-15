extends RefCounted
## Ownership includes the desk. Actions may only spend a physical item in one of the three free slots.
const NAMES := {"tool":"清障枪","thermos":"暖水瓶","noodles":"干泡面","hot":"热泡面","mop":"拖把","incense":"红线香","white":"白香","smoke":"华子","tape":"黑胶带","money":"冥币","driver":"螺丝刀","dumpling":"热饺子"}
const EMPTY := {"thermos":0,"noodles":0,"hot":0,"mop":0,"incense":0,"white":0,"smoke":0,"tape":0,"money":0,"driver":0,"dumpling":0}
const START := ["tool","","",""]
const SUPPLY := {"thermos":"thermos","packet":"noodles","mop":"mop","altar_drawer":"incense","cabinet":"driver","coat":"tape","bin":"money","offering":"dumpling"}
const ROOM_ONLY := ["thermos","mop","hot","white","incense","driver"]
const CREW := ["tv","mirror","bed","altar","elder"]
const NEIGHBOURS := ["liu","wang","guard"]
const ALLOWED := ["tv","mirror","bed","altar","elder","liu","wang","guard"]

static func hand(s:Dictionary)->String:
	return s.slots[s.selected]

static func select(s:Dictionary,index:int)->bool:
	if index<0 or index>=s.slots.size(): return false
	s.selected=index
	return true

static func index_of(s:Dictionary,item:String)->int:
	return s.slots.find(item)

static func has(s:Dictionary,item:String)->bool:
	return index_of(s,item)>0 and s.items.get(item,0)>0

static func stowed(s:Dictionary)->Array:
	var stored:Array=[]
	for key:String in s.items:
		if s.items[key]>0 and not has(s,key):
			stored.append(key)
	return stored

static func take(s:Dictionary,item:String,amount:int=1,prefer_slot:int=-1)->String:
	if not EMPTY.has(item) or (amount<1 and s.items[item]<1): return ""
	s.items[item]=mini(99,s.items[item]+maxi(0,amount))
	if has(s,item):
		s.selected=index_of(s,item)
		return ""
	var idx:int=prefer_slot
	if idx<1 or idx>3:
		# The story reserves slot zero even while it is visibly empty.
		idx=s.selected if s.selected>0 and hand(s).is_empty() else s.slots.find("",1)
	if idx<1:
		idx=s.selected if s.selected>0 else 3
	var replaced:String=s.slots[idx]
	s.slots[idx]=item
	s.selected=idx
	return replaced

static func put_away(s:Dictionary,idx:int)->bool:
	if idx<1 or idx>3 or not s.slots[idx]: return false
	s.slots[idx]=""
	s.selected=idx
	return true

static func spend(s:Dictionary,item:String,amount:int=1)->bool:
	if not has(s,item) or s.items[item]<amount or amount<=0: return false
	s.items[item]-=amount
	if item=="smoke":s.bed_gift=false
	if s.items[item]==0:
		s.slots[index_of(s,item)]=""
		if hand(s)=="": s.selected=0
	return true

static func pack(s:Dictionary)->Dictionary:
	var payload:Dictionary={}
	for k:String in ["friends","items","slots","selected","run_truths","opened","report","hostile","bed_gift","tv_peace","tv_shot"]:
		if not s.has(k): continue
		payload[k]=s[k].duplicate() if s[k] is Array or s[k] is Dictionary else s[k]
	return payload

static func next_night(payload:Dictionary,day:int)->void:
	if day==7: return
	# Return borrowed furnishings each morning. Stored consumables stay on the same table.
	for item:String in ROOM_ONLY:
		payload.items[item]=0
		var j:int=payload.slots.find(item)
		if j>0: payload.slots[j]=""
	payload.selected=0

static func migrate(cp:Variant,legacy:bool=false)->Dictionary:
	if not cp is Dictionary or not cp.get("friends") is Array or not cp.get("items") is Dictionary: return {}
	var result:Dictionary={"friends":[],"items":EMPTY.duplicate(),"slots":START.duplicate(),"selected":0,"run_truths":[],"opened":[]}
	for contact:Variant in cp.friends:
		if not contact is String or not contact in ALLOWED or contact in result.friends: return {}
		result.friends.append(contact)
	for name:String in EMPTY:
		var qty:Variant=cp.items.get(name,0)
		if not (qty is float or qty is int) or qty!=int(qty) or qty<0 or qty>99: return {}
		result.items[name]=int(qty)
	if legacy:
		if result.friends.size()<3: return {}
		var idx:=1
		for name:String in ["smoke","money","dumpling","tape","noodles"]:
			if result.items[name]>0 and idx<4:
				result.slots[idx]=name
				idx+=1
		return result
	if not cp.get("slots") is Array or cp.slots.size()!=4 or cp.slots[0]!="tool": return {}
	for i:int in range(1,4):
		var item:Variant=cp.slots[i]
		if not item is String: return {}
		if item and (result.items.get(item,0)<=0 or item in result.slots): return {}
		result.slots[i]=item
	if cp.get("selected") is float or cp.get("selected") is int: result.selected=clampi(int(cp.selected),0,3)
	for k:String in ["run_truths","opened"]:
		if not cp.get(k) is Array: return {}
		for value:Variant in cp[k]:
			if not value is String or value in result[k]: return {}
			if k=="opened" and value not in ["brick1","brick2","brick3"]: return {}
			if k=="run_truths" and value not in ["T01","T02","T03","T04","T05","T06","T07","T08","T09","T10"]: return {}
			result[k].append(value)
	for k:String in ["report","hostile","bed_gift","tv_peace","tv_shot"]:
		result[k]=cp.get(k)==true
	# Optional pre-inspection ledger. Old 0.4/0.5 saves resume the corridor.
	if cp.has("verified_calls"):
		if not cp.verified_calls is Array or cp.verified_calls.size()>=8:return {}
		var numbers:Array[int]=[]
		for digit:Variant in cp.verified_calls:
			if typeof(digit) not in [TYPE_INT,TYPE_FLOAT] or digit!=int(digit):return {}
			var index:=int(digit)
			if index<1 or index>8 or index in numbers:return {}
			numbers.append(index)
		result.verified_calls=numbers
	return result

static func contents(state:Dictionary)->Array:
	var list:Array=[]
	match state.drawer:
		"desk": return stowed(state)
		"altar_drawer": list=["incense","white"]
		"cabinet": list=["driver","noodles"]
		"coat": list=["tape","money"] if state.night>=3 else []
		"bin": list=["money"] if state.bagged or "bin" not in state.jobs else []
	for name:String in list.duplicate():
		if state.drawer+"_"+name in state.purchased: list.erase(name)
	return list
