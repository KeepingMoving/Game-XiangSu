extends RefCounted
## The blue notice, even while covered, is authoritative. Bad tips never change the answer.
const ONLY_ALTAR := "LIGHT_OFF_TV_OFF_ALTAR_ON"
const NONE := "ALL_OFF"

static func requirement(s:Dictionary)->String:
	if s.override_rule: return s.override_rule
	if s.spoken_rule: return s.spoken_rule
	return s.get("proposed_rule","")

static func opposite(rule:String)->String:
	return NONE if rule==ONLY_ALTAR else ONLY_ALTAR

static func label(rule:String)->String:
	match rule:
		ONLY_ALTAR: return "只留香炉通电"
		NONE: return "三路电闸全关"
	return "别让电表过载"

static func matches(rule:String,p:Dictionary)->bool:
	match rule:
		ONLY_ALTAR: return p.altar and not p.light and not p.tv
		NONE: return not true in p.values()
	return true

static func check(s:Dictionary,grid:Node)->String:
	if not s.locked or s.trash in ["ads","pink"] or not s.get("visitor",{}).is_empty(): return "09"
	if grid.level==2 or grid.incense!=0: return "G04"
	if s.ghosts.get("mirror")=="fake": return "08"
	if s.ghosts.get("bed")=="fake" or s.trash=="qr": return "07"
	if s.ghosts.has("bed"): return "G03"
	if s.ghosts.has("tv"): return "G01"
	if not s.get("builds",{}).is_empty(): return "10"
	if s.anomaly!="": return "10"
	if grid.overload>0: return "12"
	if matches(requirement(s),grid.circuits): return ""
	if s.ate:
		s.forgiven=true
		s.ate=false
		return ""
	return "12"
