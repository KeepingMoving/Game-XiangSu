extends Node
## Black-box playthrough. Move/aim are tested separately against the actual apartment.
var errors:=0
var count:=0
var state
var campaign:Script

func check(value:bool,context:String)->void:
	count+=1
	if not value:
		errors+=1
		if errors<=24:push_error(context)

func _ready()->void:
	GlobalState.initialize()
	if not ResourceLoader.exists("res://scripts/story/session.gd"):
		push_error("Missing story campaign for the new tenant")
		get_tree().quit(1)
		return
	campaign=load("res://scripts/story/session.gd")
	if not campaign or not campaign.can_instantiate():
		get_tree().quit(1)
		return
	state=campaign.new(GlobalState.s)
	state.start(false)
	check(state.s.balance==240 and state.s.deposit==90000,"signed balance in cents")
	check(state.s.cover and not state.s.circuits.altar,"no early altar light")
	var n:=0
	for visit in state.dialogs.values():n+=visit.rounds.size()
	check(n==24,"seven interviews with 24 rounds")
	check(state.medals.size()==20,"twenty achievements")
	check(state.s.page=="" and state.s.mode=="room","room ready")
	intro()
	for final:int in [3,1,2,4,5,6]:journey(final)
	negative()
	projection()
	storage()
	print("STORY CHECKS ",count," ERRORS ",errors)
	get_tree().quit(1 if errors else 0)

func intro()->void:
	state.start()
	check(state.s.cover and state.s.balance==90240,"bank before transfer")
	state.advance(16.2)
	check(state.s.intro_shot=="sign","sign")
	state.pause()
	state.advance(15.)
	check(state.s.balance==90240,"pause before transfer")
	state.pause()
	state.advance(14.)
	check(state.s.balance==240 and state.s.deposit==90000,"bank after transfer")
	state.advance(34.78)
	check(state.s.mode=="intro","still in introduction")
	state.advance(.03)
	check(state.s.mode=="room" and state.s.cover and state.s.night==1,"65s introduction")

func choose(id:String)->void:
	check(state.option(id)>=0,"missing %s in %d/%s/%s/%s %s"%[id,state.s.night,state.s.mode,state.s.event,state.s.page,str(state.s.list).left(150)])
	state.choose(id)

func click(tag:String,id:String="")->void:
	check(not state.Room.prompt(state.s,tag).is_empty(),"no focus %s in %d"%[tag,state.s.night])
	check(state.exploring(),"not exploring %s/%s for %s"%[state.s.mode,state.s.page,tag])
	state.interact(tag)
	if id:choose(id)

func control(keys:String)->void:
	click("breaker")
	for k:String in keys.split(" ",false):choose("power_"+k)
	choose("close")

func use(tag:String)->void:
	state.use(tag,1.6)

func clean()->void:
	click("mop")
	state.use("stain",.54)
	state.cancel_hold()
	check(state.s.dirt==0,"cancel mop")
	for j:int in 3:use("stain")
	check(state.s.dirt==3 and not state.s.wet,"all three stains")

func noodles()->void:
	click("packet")
	click("thermos")
	use("table")
	check(state.s.hand=="hot","hot bowl")
	use("mirror")
	check("supper" in state.s.done,"steam")

func incense()->void:
	click("altar_drawer","take_incense")
	for i:int in 3:use("altar")
	check(state.s.incense==3 and not state.s.veil,"altar restored")

func next(which:String)->void:
	if state.s.voice_left>2.75:
		state.advance(state.s.voice_left-.08)
		check(state.s.event=="","wait for the last spoken word before "+which)
		state.advance(.33)
	else:state.advance(2.75)
	if not state.s.event and state.s.voice_left<=0.:state.advance(21.)
	check(state.s.event==which,"expected "+which+" instead of "+state.s.event)
	var ledger=preload("res://scripts/story/lease_file.gd").new()
	ledger.snapshot(state)
	var reopened=campaign.new(GlobalState.s)
	reopened.checkpoint=state.checkpoint.duplicate(true)
	ledger.resume(reopened)
	for field:String in ["night","event","event_index","visitor","clock","done","jobs","proof","circuits","ghosts","stock","items","friends","ad_left","tape_heard","seal","opened","slots","ringing"]:
		check(reopened.s[field]==state.s[field],"resume before "+which+" · "+field)

func visitor(which:String,ids:String)->void:
	next(which)
	click("door")
	for act:String in ids.split(" "):
		choose("pick"+act if act.is_valid_int() else act)
		if state.s.delay>0.:
			state.advance(state.s.delay-.05)
			check(state.s.delay>0. and state.option("next")==-1,"hold remains")
			state.advance(.06)
		if state.s.radio_left>0.:state.advance(state.s.radio_left+.01)
		choose("next")
	check(state.s.event=="" and state.exploring(),"visitor resolved "+which)

func rest()->void:
	state.advance(.1)
	check(state.s.ready,"ready on %d"%state.s.night)
	var n:int=state.s.night
	click("bed","sleep")
	state.advance(2.3)
	check(state.s.night==n+1,"morning %d: %s"%[n,str(state.receipt)])

func call_number(num:String,finish:bool=true)->void:
	click("phone","dial")
	for digit:String in num:choose("key"+digit)
	choose("call")
	if finish:state.advance(state.s.busy+.01)
	choose("close")

func unlocks()->void:
	click("radio","fm988")
	check(state.s.radio_left>0. and not state.has("fm"+str(state.s.night)),"tuning alone is not a completed notice")
	state.advance(state.s.radio_left+.01)
	check(state.has("fm"+str(state.s.night)),"heard the entire local broadcast")
	choose("close")

func journey(final:int)->void:
	var full:=final in [1,3,4,6]
	state.start(false)
	click("table","handover")
	choose("table");choose("diary");choose("table");choose("close")
	clean()
	visitor("liu","2 1 0" if full else "1 0 1")
	if full:
		click("trash","keep_ticket")
		choose("close")
		noodles()
	else:check(not state.s.stock.packet and "liu" not in state.s.friends,"refusal earns no meal")
	click("cabinet","take_tool")
	control("tv")
	rest()
	click("table","diary");choose("close")
	click("shoes","right");choose("close")
	click("cabinet","take_driver")
	click("bin","bag")
	visitor("chen","0 1 0" if full else "0 1 2")
	if not full:
		click("cup","pair")
		choose("close")
	click("radio","fm875")
	check("遇难" in state.s.body,"early bulletin")
	choose("close")
	unlocks()
	next("drama")
	check(state.s.page=="tv" and state.option("skip_ad")>=0,"the ad interrupts the show")
	if state.s.page=="tv":choose("turn")
	check(state.Room.prompt(state.s,"tv").is_empty(),"no empty-handed TV prompt")
	click("packet")
	click("thermos")
	use("table")
	check(state.s.event=="drama" and state.s.hand=="hot" and not state.has("fed_tv"),"brewing is not feeding")
	state.advance(29.97,"bed")
	check(state.s.event=="drama" and is_equal_approx(state.s.ad_left,.03) and not state.s.ready and state.s.items.hot==1,"still holding the bowl just before the deadline")
	click("tv")
	check(state.s.event=="" and state.has("fringe") and state.has("fed_tv") and state.s.items.hot==0,"handed over the bowl")
	if state.s.event:return
	state.advance(2.5)
	control("light tv")
	rest()
	click("table","diary");choose("close")
	check(state.s.cover,"cover before first mop")
	clean()
	check(not state.s.cover,"uncovered by chores")
	visitor("meter","numbers")
	click("trash","res_bill");choose("close")
	control("altar")
	incense()
	click("coat","take_money")
	noodles()
	if full:click("mirror","rehearse");choose("close")
	click("radio","fm875");state.advance(state.s.radio_left+.15);choose("close")
	visitor("nurse","0 1 1")
	control("light")
	rest()
	click("table","diary");choose("close")
	click("notice","peel");choose("close")
	click("cabinet","take_driver")
	use("vent")
	choose("close")
	visitor("wang","food" if full else "decline")
	if full:click("offering");choose("close")
	control("light")
	state.select(0)
	click("brick1");choose("close")
	click("bin","bag")
	next("sun")
	click("bed","accept" if full else "decline")
	unlocks()
	visitor("copy","0 1 1 1")
	check(state.has("cup4") and state.has("answered_copy"),"correction")
	rest()
	check(state.s.seal==2,"return seals carried across nights")
	clean()
	if final==2:
		click("window","cloth")
		visitor("zhang","1 0 0 0")
	else:visitor("zhang","1 0 0 0" if full else "0 1 1 1")
	click("table","diary");choose("table");choose("close")
	visitor("double","0 1" if full else "1 1")
	if full or final==2:
		noodles()
		click("mirror","clear_mirror")
	else:check(not state.s.stock.packet,"no towel means no parcel")
	visitor("guard","cigs" if full else "decline")
	visitor("repair","repair")
	click("stool","peel_leg");choose("close")
	state.select(0)
	click("brick2");choose("close")
	click("brick3");choose("close")
	click("pillow");choose("close")
	control("altar")
	rest()
	click("table","diary");choose("close")
	unlocks()
	visitor("qing","match")
	control("light")
	click("radio","fm404")
	state.advance(13.9)
	check(not state.has("tape"),"incomplete tape")
	choose("close")
	check(not state.has("tape"),"stopped tape")
	click("radio","fm404")
	state.advance(14.)
	check(state.has("tape"),"complete tape")
	choose("close")
	if final==3:
		call_number("12345")
		check(not state.has("report"),"no alignment")
	click("table","align");choose("table");choose("close")
	click("desk","ledger");choose("close")
	if final==3:
		call_number("12345",false)
		check(not state.has("report"),"call interrupted")
		call_number("12345")
		click("phone","send");state.advance(10.);choose("close")
		check(state.has("report") and state.has("sent"),"accepted report")
	click("bin","bag")
	incense()
	visitor("lu","0 1 0 0 0" if full else "1 0 1 1 2")
	if state.s.circuits.tv:control("tv")
	rest()
	click("table","letter");choose("table");choose("close")
	click("desk","supplement");choose("close")
	if final==4 and not state.Belt.has(state.s,"money"):click("desk","take_money")
	for n:int in range(401,409):call_number(str(n))
	check(state.s.confirmed.size()==8 and state.exploring(),"extensions never auto-checkout")
	click("door")
	state.advance(90.)
	check(state.s.trial==0,"table is untimed")
	for id:String in ["surname","first","fourteen","carbon"]:
		choose(id);choose("continue")
	if final==6:
		choose("sign");choose("cancel")
		check(state.s.mode=="table","can withdraw signature")
		choose("sign");choose("confirm")
		check(state.s.mode=="shoes" and state.s.list.size()==1,"only shoes")
		choose("turn_out")
	else:
		choose({1:"half",2:"seal",3:"hotline",4:"tear",5:"tear"}[final])
		choose("lights");choose("residential")
		check(16 in state.history.awards and state.s.ad_left>0. and "面" in state.s.body,"Xiaoxue remembers the meal")
		check(state.s.f.tool_uses==1,"three opened caches across two nights")
		choose("hand"+str((int(state.s.left_slot)+1)%3));choose("break")
		check(state.s.f.tool_uses==0,"last use on a diversion")
		choose("hand"+str(state.s.left_slot));choose("pull")
		for j:int in 7:
			choose("name"+str(j))
			if j==0:check("面钱" in state.s.body,"she answers for herself at roll call")
			choose("next_name")
		if final==4:choose("takeover")
		else:choose("agent");choose("last");choose("settle")
	check(state.s.mode=="film" and state.s.end_no==final,"actual end %d expected %d"%[state.s.end_no,final])
	if final==3:
		check(3 not in state.history.awards,"no medal before full epilogue")
		for j:int in 3:choose("forward")
		check(state.s.ep==3 and 3 in state.history.awards,"full epilogue")
	choose("forward")
	print("ROUTE ",final," AWARDS ",state.history.awards.size())

func negative()->void:
	state.start(false)
	click("strip","plug")
	check(state.s.mode=="breach" and state.s.vigilance==100,"electric short")
	state.advance(.61)
	state.retry()
	clean()
	next("liu")
	click("door");choose("pick0");choose("next");choose("pick0");choose("next")
	state.advance(1.)
	var before:float=state.s.visit_time
	state.close();click("door")
	check(state.s.visit_time==before,"cannot reset timer")
	choose("pick3")
	check(state.s.mode=="breach" and state.s.cut,"taboo hit")
	state.choose("pick1")
	state.advance(.58)
	check(state.s.mode=="breach" and state.s.visit_time==before,"frozen taboo")
	state.advance(.03)
	check(state.s.mode=="receipt" and state.receipt.title=="住户代签","freeze ends")
	check(state.history.awards.size()==20,"all 20 reachable "+str(state.history.awards))

func storage()->void:
	var path:="user://test-carbon-"+str(Time.get_ticks_usec())+".json"
	var ledger=preload("res://scripts/story/lease_file.gd").new(path)
	state.start(false)
	clean()
	ledger.snapshot(state)
	check(ledger.save(state),"first journal")
	state.advance(3.)
	ledger.snapshot(state)
	check(ledger.save(state),"second journal")
	var other=campaign.new(GlobalState.s)
	check(ledger.load_into(other),"restore")
	ledger.resume(other)
	check(other.s.event=="liu" and other.s.dirt==3 and other.s.hand=="mop","investigation retained")
	var primary:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	for field:String in ["id","name","fake","identity"]:
		var payload:Dictionary=bytes_to_var(Marshalls.base64_to_raw(primary.data))
		if field=="identity":payload.resume.visitor={"id":2,"name":"陈福来","fake":false}
		else:payload.resume.visitor[field]={"id":11,"name":"陈福来","fake":true}[field]
		var encoded:=Marshalls.raw_to_base64(var_to_bytes(payload))
		var forged:=FileAccess.open(path,FileAccess.WRITE)
		forged.store_string(JSON.stringify({"data":encoded,"sha":encoded.sha256_text()}))
		forged.close()
		check(ledger.load_into(other) and ledger.loaded_backup and ledger.pending.event=="","reject mismatched visitor with valid checksum "+field)
	var damaged:=FileAccess.open(path,FileAccess.WRITE)
	damaged.store_string("{}")
	damaged.close()
	check(ledger.load_into(other) and ledger.loaded_backup,"recover backup")
	ledger.resume(other)
	check(other.s.event=="" and other.s.dirt==3,"first journal restored")
	var valid:Dictionary=ledger.pending.duplicate(true)
	for k:String in ["jobs","done","event","event_index","confirmed","circuits","stock","friends","opened","echoes","ghosts","vigilance","visitor"]:
		var bad:Dictionary={"jobs":["supper","unknown"],"done":["impossible"],"event":"missing","event_index":-1,
			"confirmed":["409"],"circuits":{"light":9},"stock":{},"friends":[9],"opened":["floor"],"echoes":[false],
			"ghosts":{"bed":0},"vigilance":-3,"visitor":{"name":4}}
		ledger.pending=valid.duplicate(true)
		ledger.pending[k]=bad[k]
		check(not ledger.save(state),"invalid checkpoint not promoted "+k)
	ledger.pending={}
	state.night(7)
	for i:int in 7:state.s.confirmed.append(str(401+i))
	ledger.snapshot(state)
	check(ledger.save(state),"seventh night snapshot")
	check(ledger.load_into(other) and not ledger.loaded_backup,"seventh night primary")
	ledger.resume(other)
	check(other.s.night==7 and other.s.confirmed==state.s.confirmed,"seven extension calls preserved")
	state.history.awards.append(21)
	check(not ledger.save(state),"invalid achievement number")
	state.history.awards.pop_back()
	check(ledger.load_into(other) and other.history==state.history,"invalid history leaves last good save")
	for filename:String in [path,path+".bak",path+".next"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))

func projection()->void:
	state.night(5)
	state.home()
	var safe:Dictionary=state.checkpoint.duplicate(true)
	var before:Dictionary=state.history.duplicate(true)
	for n:int in 7:
		state.replay(n)
		check(state.s.replay,"replay entry "+str(n))
		if n==0:state.skip()
		else:
			if n==3:
				for i:int in 3:choose("forward")
			choose("forward")
		check(state.s.mode=="menu" and state.s.page=="dossier","archive return")
		check(state.checkpoint==safe and state.history==before,"replay is read-only")

	state.replay(3)
	check(state.s.full and state.s.mode=="film","full ending selected")
	state.advance(14.75)
	check(state.s.ep==0,"no early automatic replay cut")
	state.pause()
	state.advance(15.)
	check(state.s.ep==0,"pause freezes archival projection")
	state.pause()
	state.advance(.30)
	check(state.s.ep==1,"archive restores the first automatic epilogue cut")
	state.advance(10.02)
	check(state.s.ep==2,"broadcast follows the reunion")
	state.advance(10.02)
	check(state.s.ep==3,"last reel starts without a manual skip")
	state.close()
	check(state.s.page=="dossier" and state.history==before and state.checkpoint==safe,"no new awards or checkpoint changes")
	state.retry()
	check(state.s.night==5,"active lease unaffected")
