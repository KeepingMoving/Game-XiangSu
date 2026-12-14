extends RefCounted
## Shared by the notebook and the lobby. The save owner is RuleNotebook.
signal earned(record:Dictionary)
signal finished(id:String)
var awards:Array
var finales:Array
var ids:Array=[]
var ending_ids:Array=[]
var counters:Dictionary={"bait_success_total":0,"perfect_chore_streak":0}

func _init(achievements:Array,endings:Array)->void:
	awards=achievements
	finales=endings
	assert(awards.size()==20 and finales.size()==6)
	for i:int in awards.size(): assert(awards[i].id=="ACH_%02d"%(i+1))
	for i:int in finales.size(): assert(finales[i].id=="END_%02d"%(i+1))

func reset(data:Dictionary)->void:
	ids.clear()
	ending_ids.clear()
	for v:Dictionary in awards:
		if v.id in data.get("unlocked_achievements",[]): ids.append(v.id)
	for e:Dictionary in finales:
		if e.id in data.get("unlocked_endings",[]): ending_ids.append(e.id)
	for k:String in counters:
		var value:Variant=data.get("counters",{}).get(k)
		counters[k]=clampi(int(value),0,999999) if value is float or value is int else 0

func unlock(number:int)->bool:
	if number<1 or number>awards.size(): return false
	var record:Dictionary=awards[number-1]
	if record.id in ids: return false
	ids.append(record.id)
	earned.emit(record)
	return true

func count(key:String,reset_streak:bool=false)->void:
	assert(counters.has(key))
	counters[key]=0 if reset_streak else mini(999999,counters[key]+1)
	if counters[key]>=3: unlock(6 if key=="bait_success_total" else 4)

func record_ending(number:int)->void:
	assert(number>=1 and number<=6)
	var code:String=finales[number-1].id
	if code not in ending_ids:
		ending_ids.append(code)
		finished.emit(code)
	if number==3: unlock(17)
	if number==4: unlock(18)
	if ending_ids.size()==6: unlock(20)

func check_collection(truths:int,receipts:int)->void:
	if truths==10 and receipts==18: unlock(19)
