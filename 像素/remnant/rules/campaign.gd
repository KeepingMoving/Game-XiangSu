extends RefCounted

const Items = preload("res://remnant/rules/field_items.gd")
const Visits = preload("res://remnant/rules/station_visits.gd")
const UNIT := 300
const MAX_G := 30000
const DAY_GAIN := 800

static func fresh() -> Dictionary:
	return {"version": 11, "serial": 0, "instance_id":"RIFT_BRONZE_001","seed":0,"day":0,
		"entries_used":0,"days_remaining":7,"closed":false,"entry_locked":false,"breached":false,
		"terminal":false,"lifted":false,"curse_units":6000,"overdraft":0,"money":300,"merit":0,
		"corpse":{},"collected_ids":[],"claimed":[],"journal":{},"next_traits":[],"stock":[Items.find_item("training",0)],
		"display":[],"owned_artifacts":["fire"],"broken_artifacts":[],"equipped":["fire",""],"kit":0,
		"last_result":{},"pending":{},"settled_run_ids":[],"reputation":0,"arrears":0,"relief_claim_day":-1,
		"loaded_rounds":6,"reserve_rounds":24,"relief_kit":false}

static func note(profile: Dictionary, id: String) -> bool:
	if profile.journal.has(id) or not Visits.JOURNAL.has(id): return false
	profile.journal[id]=Visits.JOURNAL[id]
	return true

static func open_rift(p: Dictionary) -> bool:
	return not (p.closed or p.entry_locked or p.breached or p.terminal) and int(p.entries_used)<3 and int(p.days_remaining)>0

static func modify_curse(p: Dictionary, units: int) -> void:
	if p.lifted: return
	var floor_units := maxi(0,100-10*(30-int(p.day)))*UNIT
	p.curse_units=clampi(int(p.curse_units)+units,floor_units,MAX_G)
	if int(p.curse_units)>=80*UNIT: note(p,"J_BR_014")
	if int(p.curse_units)>=MAX_G: p.terminal=true

static func advance_day(p: Dictionary, extracted: bool) -> void:
	p.day = mini(30,int(p.day)+1)
	if not p.closed:
		p.days_remaining=maxi(0,int(p.days_remaining)-(2 if extracted else 1))
		p.breached=int(p.days_remaining)==0
	if not p.terminal and not p.lifted: modify_curse(p,DAY_GAIN)
	if int(p.day)%7==0 and not p.terminal:
		var paid := mini(300,int(p.money))
		p.money=int(p.money)-paid
		p.arrears=int(p.arrears)+300-paid
	if not open_rift(p) or (not p.corpse.is_empty() and int(p.day)>int(p.corpse.expires_day)):
		p.corpse={}

static func register_item(p: Dictionary, item: Dictionary) -> int:
	Items.appraise(item)
	var kind: String = item.kind
	if kind in ["jade","compass"] and not p.owned_artifacts.has(kind):
		p.owned_artifacts.append(kind)
	if int(item.relief)<=0 or p.collected_ids.has(kind): return 0
	p.collected_ids.append(kind)
	if kind=="BR04" or kind=="BR02": note(p,"J_BR_011")
	if kind=="BR08": note(p,"J_BR_012")
	modify_curse(p,-int(item.relief)*UNIT)
	return int(item.relief)

static func settle(p: Dictionary, run_id: int, survived: bool, sealed: bool, visit: int, bag: Array,
		traits: Array, stats: Dictionary, death_zone: String, reason: String, evidence_complete:=false) -> Dictionary:
	var key:=str(run_id)
	if p.settled_run_ids.has(key): return p.last_result
	var before:=int(p.curse_units)
	var outcome: String
	if sealed: outcome="SEALED_ESCAPED" if survived else "SEALED_LOST"
	else: outcome="EXTRACTED" if survived else "FAILED"
	var events := {"overdraft":float(stats.get("overdraft_gain",0)), "death":0.0, "seal":0.0, "collection":0.0, "day":0.0}
	var kept: Array=[]
	var lost: Array=[]
	var payout:=0
	var was_bad:=int(p.days_remaining)<=2
	if not survived:
		note(p,"J_BR_008")
		if not p.terminal:
			events.death=8.0
			modify_curse(p,8*UNIT)
		lost=bag.duplicate(true)
		for id in p.equipped:
			if id=="":continue
			# A newly bound piece stays with the owner in fragments, without collection credit.
			if not p.owned_artifacts.has(id):
				for i in range(lost.size()-1,-1,-1):
					if lost[i].kind==id:
						lost.remove_at(i)
						p.owned_artifacts.append(id)
			if p.owned_artifacts.has(id) and not p.broken_artifacts.has(id):p.broken_artifacts.append(id)
		if not sealed and visit<3 and not p.terminal and not lost.is_empty():
			p.corpse={"zone":death_zone,"items":lost.duplicate(true),"expires_day":int(p.day)+3}
	if not p.terminal:
		if sealed:
			payout=roundi(Visits.BOUNTY[visit-1]*(1.5 if was_bad else 1.0)*(1.0 if survived else 0.3))
			p.money=int(p.money)+payout
			p.merit=int(p.merit)+1
			if survived: p.reputation=int(p.reputation)+20
			modify_curse(p,-8*UNIT)
			events.seal=-8.0
		if survived:
			kept=bag.duplicate(true)
			for item: Dictionary in kept:
				events.collection-=register_item(p,item)
				p.stock.append(item.duplicate(true))
			if evidence_complete:p.lifted=true
	if visit>=3 and not sealed: p.entry_locked=true
	if not sealed and visit<3:
		p.next_traits=Visits.choose(stats,survived,int(p.seed),traits,mini(2,visit))
	var pre_day := int(p.curse_units)
	advance_day(p,outcome=="EXTRACTED")
	events.day=float(int(p.curse_units)-pre_day)/UNIT
	p.pending={}
	p.settled_run_ids.append(key)
	p.last_result={"outcome":outcome,"run_id":run_id,"survived":survived,"sealed":sealed,"replay":false,
		"kept":kept,"lost":lost,"reward":payout,"reason":reason,"day":p.day,
		"curse_before":float(before)/UNIT-float(events.overdraft),"curse_after":float(p.curse_units)/UNIT,
		"curse_events":events,"terminal":p.terminal}
	return p.last_result
