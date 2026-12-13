extends RefCounted
## 一手只记录通向一个结果的原件。位置和姿态不是事实，不把路过的人写成帮手。
const REQUIRED:=["uid","prev","day","before","after","actor","id"]

static func start(chain_id: String,uid: String,origin: String,day: int) -> Dictionary:
	return {"chain_id":chain_id,"uid":uid,"origin":origin,"day":day,"steps":[],"closed":false}

static func link(trail: Dictionary,after: String,actor: String,day: int,why: Dictionary={}) -> bool:
	if trail.is_empty() or trail.closed or actor.is_empty() or after.is_empty(): return false
	var list: Array=trail.steps
	var prev: int=list.size()
	var before: String=trail.origin if prev==0 else list.back().after
	if before==after or day<trail.day or (prev!=0 and day<list.back().day): return false
	var more: Dictionary={"id":prev+1,"uid":trail.uid,"prev":prev,"before":before,"after":after,"actor":actor,"day":day}
	for key in ["act","own","reaction","partner","saved"]:
		if why.has(key): more[key]=why[key]
	list.append(more)
	return true

static func seal(trail: Dictionary,uid: String,dest: String,day: int) -> bool:
	if uid=="" or uid!=trail.get("uid") or trail.steps.is_empty(): return false
	if not link(trail,dest,"送达",day): return false
	trail.closed=true
	return true

static func valid(trail: Dictionary) -> bool:
	if not trail.get("closed",false) or trail.get("chain_id","")=="" or trail.get("uid","")=="": return false
	var before: String=trail.get("origin","")
	var day: int=trail.get("day",0)
	if before=="" or day<1 or trail.get("steps",[]).size()<2: return false
	var prev:=0
	for step in trail.steps:
		if not step is Dictionary or not step.has_all(REQUIRED): return false
		if step.prev!=prev or step.id!=prev+1 or step.uid!=trail.uid or step.day<day: return false
		if step.before!=before or before==step.after or step.after=="" or step.actor=="": return false
		day=step.day
		before=step.after
		prev+=1
	return trail.steps.back().actor=="送达"

static func stamps(proof: Array) -> Array:
	var actions: Dictionary={}
	var used: Dictionary={}
	var changed_mind:=false
	var transformed:=false
	var planned:=false
	var helped:=false
	for trail in proof:
		if not valid(trail) or used.has(trail.uid): continue
		used[trail.uid]=true
		var partners: Dictionary={}
		var reactions: Dictionary={}
		for step in trail.steps:
			if step.get("act","")!="": actions[step.act]=true
			if step.get("partner","")!="": partners[step.partner]=true
			if step.get("reaction","")!="": reactions[step.reaction]=true
			if step.get("saved",false): changed_mind=true
			if step.get("own",false): planned=true
		if partners.size()>1: helped=true
		if reactions.size()>1: transformed=true
	var result: Array=[]
	if actions.size()>=2: result.append("花样翻新")
	if changed_mind: result.append("反悔大师")
	if transformed: result.append("土法炼金")
	if planned: result.append("心里有数")
	if helped: result.append("牵线搭桥")
	return result

static func priority(fresh: bool,saved: bool,change: bool,witness: bool) -> int:
	return int(fresh)*4+int(saved)*3+int(change)*2+int(witness)

static func describe(trail: Dictionary) -> String:
	if not valid(trail): return ""
	var parts:=PackedStringArray()
	for step in trail.steps:
		parts.append(step.after)
	return "  →  ".join(parts)
