extends RefCounted
const CLAIM := {"leaf":"cloud","comb":"feather"}
const FIELDS := {"leaf":"left","comb":"right"}
var data: Dictionary

func _init(page: Dictionary) -> void:
	data = page
	data.merge({"left":"door","right":"door","soup":false,"wait":0.0,"sent":false,"narrowest":0})

func hand(id: String,who: String) -> bool:
	if not CLAIM.has(id) or CLAIM[id]!=who: return false
	var field: String = FIELDS[id]
	if data[field]==who: return false
	data[field] = who
	return true

func step(width: int,delivered: bool) -> bool:
	if not delivered or width<1200: return false
	data.narrowest = width
	data.soup = true
	return true

func clock(seconds: float) -> void:
	if data.sent or done(): return
	data.wait += seconds
	if data.wait>=180:
		data.sent = true
		for key in ["left","right"]:
			if data[key]=="door": data[key] = "shop"

func done() -> bool:
	return data.left=="cloud" and data.right=="feather" and data.soup
