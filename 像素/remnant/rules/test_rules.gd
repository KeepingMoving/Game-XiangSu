extends SceneTree

const Run = preload("res://remnant/rules/run.gd")
const Items = preload("res://remnant/rules/field_items.gd")
const Campaign = preload("res://remnant/rules/campaign.gd")
const Visits = preload("res://remnant/rules/station_visits.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
	_appendix_examples()
	_routes()
	_inventory_and_loot()
	_artifacts()
	_timelines()
	_save_recovery()
	_learning()
	print("REMNANT_RULES checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)

func expect(value: bool, test: String) -> void:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ", test)

func fresh():
	var r=Run.new()
	r.load_profile("")
	expect(r.start_run(),"formal first entry")
	return r

func core(r) -> void:
	r.interact("station_key")
	r.interact("blast")
	r.defeat("boss")
	r.interact("pillar")

func power(r) -> void:
	r.interact("battery1")
	r.interact("battery2")
	if r.visit==2:
		r.interact("root1")
		r.interact("root2")
	if r.visit==3:
		r.interact("fuse")
		r.interact("backup")
	r.interact(r.exit_id())

func exit_normally(r) -> void:
	power(r)
	r.tick(Visits.HOLD[r.visit-1])
	r.interact(r.exit_id())

func _appendix_examples() -> void:
	var r=fresh()
	r.interact("curio")
	r.interact("pack")
	exit_normally(r)
	expect(r.last_result.outcome=="EXTRACTED" and r.profile.entries_used==1 and r.profile.days_remaining==5,"ordinary extraction costs two world days")
	expect(r.profile.curse_units==5600 and r.profile.collected_ids.size()==2,"appendix A: copper pin + letter -> 18.7")
	expect(r.profile.money==300 and r.profile.stock.size()==3,"cargo, no flat extraction bounty")
	var cash:int=r.profile.money
	r.sell("BR01:1")
	r.sell("BR01:1")
	expect(r.profile.money==cash+120 and r.profile.curse_units==5600,"no repeat sale or curse relief")
	r.start_run()
	r.interact("BR02")
	r.zone="B1"
	r.fail()
	expect(r.profile.curse_units==8800 and r.profile.days_remaining==4 and r.corpse_zone()=="B1","appendix A: second day death -> 29.3, corpse available")
	expect(r.profile.broken_artifacts.has("fire") and not r.profile.collected_ids.has("BR02"),"death breaks trinket, seen relic does not grant relief")
	r.start_run()
	expect(r.visit==3 and r.profile.journal.has("J_BR_010"),"last entry identified")
	core(r)
	expect(r.sealed and r.profile.closed and int(r.profile.merit)==0,"core is durable before reward settlement")
	r.interact("sun")
	expect(r.bag.is_empty(),"core drop not ready at zero seconds")
	r.tick(10)
	r.interact("sun")
	r.interact("lift")
	expect(r.profile.curse_units==5700 and r.last_result.reward==1680,"appendix A: last escape -> 19.0, third bounty")
	expect(r.last_result.outcome=="SEALED_ESCAPED" and r.profile.collected_ids.has("BR07") and r.corpse_zone()=="","sealed escape keeps relic and closes corpse recovery")
	expect(not r.start_run(),"sealed instance cannot be re-entered")
	var prior:Dictionary=r.profile.duplicate(true)
	for n in range(1,4):
		expect(r.start_run(true,n) and r.visit==n,"isolated practice tier %d" % n)
		core(r)
		r.interact("lift")
		expect(r.last_result.replay and r.last_result.reward==0 and r.profile==prior,"practice leaves formal data unchanged")

func _routes() -> void:
	var r=fresh()
	for n in range(1,4):
		expect(r.visit==n,"active visit index")
		r.interact("shaft2" if n<3 else "shaft")
		expect(r.shaft_state=="idle","old/future exit blocked")
		r.interact("battery1")
		r.interact("battery1")
		r.interact("battery2")
		if n>1:
			r.interact(r.exit_id())
			expect(r.shaft_state=="idle","extra prerequisite required")
		power(r)
		expect(r.shaft_left==Visits.HOLD[n-1] and r.battery_count()==0,"correct hold duration and atomic component consumption")
		r.tick(4.0,false)
		var remaining:float=r.shaft_left
		r.tick(2.0,false)
		expect(r.shaft_left==remaining,"hold pauses when player leaves")
		r.tick(remaining,true)
		expect(r.shaft_state=="open" and r.active,"ready exit still requires entry")
		r.interact(r.exit_id())
		if n<3:r.start_run()
	expect(r.profile.curse_units==8400 and r.profile.days_remaining==1 and r.profile.entry_locked and not r.can_enter(),"three extractions lock instance; no extra death penalty")
	expect(r.corpse_zone()=="" and not r.profile.breached,"third exploration distinct from breach")
	r.rest()
	expect(r.profile.breached and r.profile.entries_used==3 and r.profile.day==4,"rest can trigger breach but does not restore entry")
	var d=fresh()
	d.interact("blast")
	d.defeat("guard")
	expect(not d.token and not d.blast_open,"guard kill never stands in for station key")
	d.interact("station_key")
	d.interact("blast")
	d.defeat("boss")
	expect(not d.sealed,"boss death alone never seals")
	d.fail()
	expect(d.last_result.outcome=="FAILED" and not d.profile.closed,"unsealed boss loss")
	d.start_run()
	d.profile.curse_units=60*300
	core(d)
	d.tick(45)
	expect(d.last_result.outcome=="SEALED_LOST" and d.last_result.reward==432 and d.profile.curse_units==18800,"sealed loss: death, partial bounty, relief, then world day")
	for high in [92,94]:
		var dead=fresh()
		dead.profile.curse_units=high*300
		core(dead)
		dead.fail()
		expect(dead.profile.closed and dead.profile.terminal and dead.profile.day==1 and dead.last_result.reward==0 and dead.profile.curse_units==30000,"lethal loss cannot be reversed by seal")
		expect(not dead.can_enter(),"terminal protagonist cannot deploy")

func _inventory_and_loot() -> void:
	var r=fresh()
	for i in range(30):
		var unit:=Items.find_item("BR04",i)
		expect(Items.insert(r.bag,unit),"fill 6x5 grid cell %d" % i)
	expect(r.grid_used()==30 and not Items.insert(r.bag,Items.find_item("BR04",99)),"full physical bag")
	power(r)
	expect(r.shaft_state=="running" and r.grid_used()==30,"task gear ignores bag space")
	var a=fresh()
	a.interact("BR05")
	expect(a.bag.is_empty(),"vault closed")
	a.interact("key")
	a.interact("lock")
	a.interact("BR05")
	expect(a.bag.size()==1 and a.weight()>0 and a.grid_used()==6,"large physical item, ordinary vault route")
	a.move_item(a.bag[0].id,5,4)
	expect(a.bag[0].x==0,"bounds validation")
	a.rotate_item(a.bag[0].id)
	expect(a.bag[0].width==3 and a.bag[0].height==2,"rotate with overlap checks")
	a.zone="B1"
	a.fail()
	a.start_run()
	expect(a.corpse_zone()=="B1","recoverable zone")
	a.interact("corpse")
	a.interact("corpse")
	expect(a.bag.size()==1 and a.corpse_zone()=="","recovered once")
	exit_normally(a)
	expect(a.profile.collected_ids.has("BR05"),"recovery needs return before identification")

func _artifacts() -> void:
	var spirit=fresh()
	spirit.interact("artifact_jade")
	spirit.equip_artifact("jade",0)
	spirit.use_artifact(0,"lock")
	expect(not spirit.lock_open and spirit.scout_left==6,"jade activation starts scouting without opening latch")
	spirit.tick(6.1)
	spirit.scout_latch()
	expect(not spirit.lock_open,"expired scout cannot open the physical latch")
	spirit.tick(16)
	spirit.use_artifact(0,"search")
	spirit.scout_latch()
	expect(spirit.lock_open,"scout can operate a reached latch while active")
	var r=fresh()
	var flame:Dictionary=r.use_artifact(0,"lock")
	expect(flame.ok and flame.effect=="melt" and r.lock_open and r.relic_charges==2,"brooch lock shares spirit pool")
	expect(not r.use_artifact(0,"combat").ok,"cooldown blocks duplicate use")
	r.interact("artifact_jade")
	r.equip_artifact("jade",1)
	expect(r.second_slot_open() and r.use_artifact(1,"escape").effect=="jade_decoy" and r.relic_charges==0,"jade decoy costs two beads")
	r.tick(16)
	var denied:Dictionary=r.use_artifact(0,"combat")
	expect(denied.needs_confirmation and not denied.ok and int(r.profile.overdraft)==0,"overdraft requires an explicit confirmation")
	r.use_artifact(0,"combat",true)
	r.tick(16)
	r.use_artifact(0,"escape",true)
	expect(r.profile.overdraft==2,"overdraft remainder")
	exit_normally(r)
	r.start_run()
	r.relic_charges=0
	var before:int=r.profile.curse_units
	r.use_artifact(0,"combat",true)
	expect(r.profile.overdraft==0 and r.profile.curse_units==before+600,"third overdraft across visits applies two points")
	r.interact("artifact_compass")
	r.equip_artifact("compass",1)
	r.use_incense()
	expect(r.use_artifact(1,"escape").effect=="compass_exit" and r.shaft_state=="idle","compass assists without bypassing exit requirements")
	r.tick(16)
	r.interact("shrine")
	expect(r.relic_charges==3 and r.use_artifact(1,"cache").effect=="compass_pull" and r.used.has("BR06"),"compass pulls optional cargo")
	r.tick(16)
	r.profile.overdraft=2
	r.profile.curse_units=98*300
	r.relic_charges=0
	r.use_artifact(0,"combat",true)
	expect(not r.active and r.profile.terminal and r.profile.day==2 and r.last_result.reward==0,"lethal overdraft is irreversible; one world day")

func _timelines() -> void:
	var r=fresh()
	r.tick(200,true,false)
	expect(not r.pulse_dark,"entry buffer")
	r.tick(120)
	expect(r.pulse_dark,"first pulse")
	r.tick(20)
	expect(not r.pulse_dark,"pulse ends")
	r.interact("station_key")
	r.interact("blast")
	r.set_boss_rage()
	r.tick(120)
	expect(r.boss_dark and not r.pulse_dark,"boss blackout suppresses pulses")
	var birthday=fresh()
	birthday.profile.day=29
	birthday.profile.curse_units=90*300
	birthday.interact("BR04")
	exit_normally(birthday)
	expect(birthday.profile.day==30 and birthday.profile.terminal and birthday.profile.curse_units==30000,"birthday floor")
	var released:=Campaign.fresh()
	released.day=29
	released.curse_units=90*300
	Campaign.settle(released,77,true,false,1,[],[],{},"A","最终证据已核验",true)
	expect(released.lifted and not released.terminal and released.day==30,"T21 verified future campaign evidence precedes birthday; first level alone never supplies it")
	var currency:=Campaign.fresh()
	currency.day=24
	currency.curse_units=40*300
	Campaign.advance_day(currency,false)
	expect(currency.curse_units==50*300,"day 25 lower bound applies after natural progression")
	var idol=Items.find_item("BR04",1)
	var p:=Campaign.fresh()
	expect(Campaign.register_item(p,idol)==3 and Campaign.register_item(p,Items.find_item("BR04",2))==0,"unique collection ID regardless of instance")
	expect(p.curse_units==5100,"one lifetime reward per collection entry")
	var poor=fresh()
	poor.profile.money=0
	poor.fail()
	poor.claim_aid()
	poor.claim_aid()
	expect(poor.profile.money==0 and poor.profile.relief_kit,"subsistence aid cannot be sold or drawn twice")
	poor.repair_artifact("fire")
	expect(poor.start_run() and poor.starting_reserve==12 and poor.bandages==3 and not poor.use_artifact(0,"combat").ok,"zero funds do not block basic legal deployment")

func _learning() -> void:
	var r=fresh()
	r.note("J_BR_002")
	expect(not r.profile.journal.has("J_BR_004") and not r.note("J_BR_002"),"observing never reveals unverified weakness; notes idempotent")
	r.record_event("shot",24)
	r.record_event("combat_seconds",8)
	r.fail()
	expect(r.profile.next_traits.has("armored"),"action statistics determine next visit")
	var candidates:Dictionary={"armored":{"shot":15,"combat_seconds":1},"anti_light":{"light_seconds":45},
		"fire_resist":{"fire_damage":30,"damage":40,"combat_seconds":10},"sound":{"crouch_seconds":70,"move_seconds":100},
		"route":{"shortcut":4},"hoard":{"outer_loot":4},"gate":{},"patrol":{}}
	for key in candidates:
		var a:=Visits.choose(candidates[key],key=="gate",41,[],1)
		expect(a==[key] and a==Visits.choose(candidates[key],key=="gate",41,[],1),"deterministic trait "+str(key))

func _save_recovery() -> void:
	var folder:=OS.get_environment("REMNANT_TEST_TEMP")
	if folder.is_empty():folder="user://"
	var path:=folder.path_join("civilization-test-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()])
	var r=Run.new()
	r.load_profile(path)
	r.start_run()
	r.interact("battery1")
	r.interact("curio")
	r.save_field({"zone":"B1","hp":42,"position":[1,1,2]})
	var restored=Run.new()
	restored.load_profile(path)
	expect(restored.active and restored.visit==1 and restored.battery_count()==1 and restored.field_snapshot.hp==42,"restore same deducted entry and scene snapshot")
	restored.interact("battery1")
	expect(restored.battery_count()==1 and not restored.start_run(),"no free second pickup or reroll on load")
	core(restored)
	var mid=Run.new()
	mid.load_profile(path)
	expect(mid.active and mid.sealed and mid.profile.closed and mid.time_left==45.0 and not mid.profile.merit,"seal checkpoint before payout")
	mid.fail()
	mid.fail()
	var final_state:Dictionary=JSON.parse_string(JSON.stringify(mid.profile, "", true, true))
	var end=Run.new()
	end.load_profile(path)
	expect(not end.active and end.profile==final_state and end.profile.day==1 and end.profile.merit==1,"finished run never pays or advances day twice")
	for name in [path,path+".prev"]:
		if FileAccess.file_exists(name):DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
