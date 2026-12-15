extends Node
## Unscripted nights, favours, interference between conflicting documents.
## All actions go through the ordinary command surface, not injected rewards.
const Game:=preload("res://scripts/story/session.gd")
const Lease:=preload("res://scripts/story/lease_file.gd")
var g:Game
var errors:=0
var count:=0

func check(ok:bool,message:String)->void:
	count+=1
	if not ok:
		errors+=1
		if errors<=20:push_error(message)

func choose(id:String)->void:
	check(g.option(id)>=0,"absent "+id+" on "+g.s.page)
	g.choose(id)

func close()->void:
	if g.s.page:g.dismiss()

func act(id:String,verb:String="")->void:
	check(g.exploring(),"already occupied before "+id)
	g.interact(id)
	if verb:choose(verb)

func settle(possible:String)->void:
	g.advance(60.)
	check(g.s.event==possible,"absence of chores should not block "+possible)

func reply(word:String)->void:
	choose(word)
	if g.s.delay>0.:g.advance(g.s.delay+.04)
	choose("next")

var cues:Array[String]=[]

func intrude(label:String)->void:
	var here:int=g.s.night
	var progress:int=g.s.event_index
	var before:=g.pack()
	cues.clear()
	act("bed")
	check(g.option("jobs")==-1 and g.option("sleep")>=0,"bed still offers an unmarked choice: "+label)
	if g.option("sleep")<0:return
	choose("sleep")
	check(g.s.mode=="sleep","sleep opens without a tutorial: "+label)
	g.advance(.36)
	g.advance(.57)
	g.advance(.61)
	g.advance(.42)
	g.advance(.36)
	check(g.s.mode=="breach" and g.s.night==here and g.s.event_index==progress,"early sleep advanced or skipped the break-in: "+label)
	check("morning_alarm" not in cues and "door_handle" in cues and "door_chain" in cues and "furniture_split" in cues and "terrazzo_step" in cues,"missing intrusion or unwanted alarm: "+label)
	g.advance(.65)
	check(g.s.mode=="receipt" and g.s.night==here and g.receipt.get("title")=="门外还有人" and g.receipt.get("retry_text")=="重试本夜","wrong failure or retry target: "+label)
	check(g.checkpoint.night==here and before.f==g.s.f and before.proof==g.s.proof and g.history.cases.is_empty(),"the intruder cannot complete a favour or story ending: "+label)
	g.retry()
	cues.clear()
	g.advance(3.)
	check(g.s.night==here and g.s.mode=="room" and not g.s.event and g.s.event_index==0 and not g.receipt and "morning_alarm" not in cues and "furniture_split" not in cues,"retry lost the beginning of the same night: "+label)

func run()->void:
	g.start(false)
	g.sound.connect(func(id:String,_where:String)->void:cues.append(id))
	for night:int in range(1,7):
		g.night(night)
		check(g.s.night==night and g.s.done.is_empty(),"nothing has been done "+str(night))
		check(not g.s.hand and not g.s.stock.packet,"no free item before a favour")
		g.journal("jobs")
		check(not g.s.page,"no secret shortcut to the old checklist")
		close()
		intrude("before the first knock "+str(night))
	g.night(7)
	check(g.s.night==7 and not g.s.proof and not g.s.friends and g.Court.result(g)==5,"no evidence cannot win at the audit")
	check(not g.Media.ready(g) and not g.Court.can_take(g),"no imagined evidence")
	g.interact("table")
	check(g.option("letter")==-1,"unread sheets cannot assemble themselves")

func remaining_visits()->void:
	var reasons:Dictionary={}
	for night:int in range(1,7):
		var rows:Array=g.Book.EVENTS[night]
		for i:int in rows.size():
			var id:String=rows[i][0]
			g.night(night)
			g.s.event_index=i
			g.s.ready=true
			g.s.done=g.s.jobs.duplicate()
			g.s.clock="05:59"
			act("bed","sleep")
			g.advance(30.)
			check(g.s.night==night and g.s.mode=="breach" and g.s.event_index==i,"clock, chores, ready or a long frame bypassed "+id)
			if g.s.mode=="breach":
				check(g.s.clock==rows[i][1] and not g.receipt.epitaph.is_empty(),"no witness at "+id)
				check(g.receipt.record_label=="死因" and "破门入室" in g.receipt.achievement_name,"no indication of cause of death "+id)
				reasons[g.receipt.epitaph]=id
			g.night(night)
			g.s.event_index=i
			settle(id)
			if id in ["sun","drama"]:
				if g.s.page=="tv":choose("turn")
				act("bed")
				check(g.option("sleep")==-1,"resident already owns this encounter: "+id)
				continue
			intrude("knocking "+id)
		g.night(night)
		g.tomorrow()
		check(g.s.night==night,"calling tomorrow outside sleep bypassed night "+str(night))
	g.night(7)
	g.tomorrow()
	check(g.s.night==7,"the final inspection has no eighth night")
	check(reasons.size()==14,"every missed encounter has a different trace")

func abandoned_visit()->void:
	g.night(1)
	settle("liu")
	act("door")
	g.close()
	intrude("only looked through the peephole")
	g.night(2)
	settle("chen")
	act("door")
	reply("pick1")
	reply("pick1")
	choose("fetch")
	intrude("promised to look for the tool")
	g.night(3)
	settle("meter")
	act("door","decline")
	g.close()
	intrude("an unread answer")
	g.night(3)
	settle("meter")
	act("door")
	reply("decline")
	var save:=Lease.new()
	save.snapshot(g)
	g.night(3)
	save.resume(g)
	check(g.s.event_index==1 and not g.s.event,"real gap restored before nurse")
	intrude("saved after meter")
	g.night(4)
	settle("wang")
	act("door")
	reply("decline")
	settle("sun")
	act("bed","decline")
	close()
	check(g.s.event_index==2 and not g.s.event,"the bed conversation closed just one visit")
	intrude("between the bed and the last knock")

func first_knock()->void:
	var cases:=0
	for night:int in range(1,7):
		var rows:Array=g.Book.EVENTS[night]
		for i:int in rows.size():
			var id:String=rows[i][0]
			if id in ["sun","drama"]:continue
			g.night(night)
			g.s.event_index=i
			settle(id)
			check(is_equal_approx(g.s.visit_time,10.),"a full 10 seconds after arrival: "+id)
			g.advance(3.75)
			g.pause()
			g.advance(80.)
			check(is_equal_approx(g.s.visit_time,6.25),"time runs while paused: "+id)
			g.pause()
			g.interact("table")
			g.advance(.25)
			g.dismiss()
			check(is_equal_approx(g.s.visit_time,6.),"opening the diary bought a new window: "+id)
			var ledger:=Lease.new()
			ledger.snapshot(g)
			ledger.resume(g)
			check(g.s.event==id and is_equal_approx(g.s.visit_time,6.),"resume changed the knock deadline: "+id)
			g.advance(5.99)
			check(g.exploring() and g.s.visit_time>0.,"door closes too early: "+id)
			act("door")
			check(g.s.mode=="peek" and (g.s.visit_time>1. if id in g.dialogs else g.s.visit_time==0.),"arrival clock leaked into the conversation: "+id)
			g.advance(.02)
			check(g.s.mode=="peek","an answered caller still timed out: "+id)
			ledger.resume(g)
			g.advance(6.)
			check(g.s.mode=="breach" and g.s.night==night and g.receipt.get("title")=="无人应门","ignored visitor waited forever: "+id)
			cases+=1
	check(cases==12,"twelve callers, two residents")
	g.night(1)
	settle("liu")
	var legacy:=Lease.new()
	legacy.snapshot(g)
	legacy.pending.visit_time=0.
	legacy.resume(g)
	check(g.s.event=="liu" and g.s.visit_time==10.,"old saves have one fresh countdown")
	for invalid in [-1.,11.,NAN,INF]:
		legacy.pending.visit_time=invalid
		legacy.resume(g)
		check(not g.s.event and g.s.event_index==0,"invalid countdown falls back to checkpoint")

func favour(keep:bool)->void:
	g.start(false)
	settle("liu")
	if not g.s.visitor:return
	act("door")
	if keep:
		reply("pick2")
		reply("pick1")
		reply("pick0")
	else:
		reply("pick1")
		reply("pick0")
		reply("pick1")
	check(not g.s.stock.packet and not g.s.items.noodles,"talk is only the start of a favour")
	if not keep:
		check(not g.has("draft") and not g.has("proofread"),"a goodbye is not a delivery")
		check(g.s.done.is_empty() and g.s.event_index==1,"a complete refusal need not include chores")
		cues.clear()
		act("bed","sleep")
		g.advance(2.3)
		check(g.s.night==2 and "morning_alarm" in cues and "furniture_split" not in cues,"complete refusal should still allow a safe night")
		return
	act("trash")
	check(g.s.page=="draft" and "38" in g.s.body,"miscounted tickets under the door")
	if g.s.page!="draft":return
	choose("keep_ticket")
	check(g.has("proofread") and "stub" in g.s.proof and g.s.stock.packet and "liu" in g.s.friends,"one earned parcel")
	close()
	act("packet")
	g.interact("packet")
	check(g.s.items.noodles==1 and not g.s.stock.packet,"one parcel cannot be collected twice")
	act("thermos")
	g.use("table",1.04)
	check(g.s.hand=="hot","two ingredients")
	g.use("mirror",.9)
	check("steam" in g.s.proof and not g.s.items.hot,"heat records a private discovery and spends this supper")
	act("cabinet")
	check(g.option("take_noodles")==-1 and g.option("take_tool")>=0,"the drawer does not refill noodles")
	close()
	act("bed","sleep")
	g.advance(2.25)
	check("stub" in g.s.proof and g.has("proofread") and not g.s.stock.packet,"the favour crosses midnight, the bowl does not")

func visit_chen(answer:String)->void:
	settle("chen")
	act("door")
	reply("pick1")
	reply("pick1")
	reply(answer)

func exchange(smoke:bool)->void:
	g.night(2)
	act("cabinet","take_driver")
	act("cabinet","take_smoke")
	visit_chen("pick1" if smoke else "pick0")
	check(g.s.items.driver==int(smoke) and g.s.items.smoke==int(not smoke),"Chen takes only the offered item")
	check(g.s.stock.packet and "elder" in g.s.friends,"both exchanges earn the neighbour's favour")
	check(("loan" in g.s.proof)!=smoke and ("cigarette" in g.s.proof)==smoke,"a cigarette receipt cannot stand in for a loan")
	if smoke and "cigarette" in g.s.proof:
		check("烟" in g.s.proof.cigarette[0] and "归还" not in g.s.proof.cigarette[1],"no promise to return a borrowed tool")
	var receipt:String="cigarette" if smoke else "loan"
	check(receipt in g.s.proof and "一包" in g.s.proof[receipt][1],"a real delivery appears on the exchange receipt")
	act("shoes","right")
	close()
	act("cup")
	check(g.exploring() and g.s.stock.packet and "return_stub" not in g.s.proof,"an outstanding parcel cannot be redeemed again")
	act("packet")
	act("cup")
	check(g.exploring() and not g.s.stock.packet and g.s.items.noodles==1,"a collected parcel cannot be redeemed again")
	g.night(4,g.pack())
	act("notice","peel")
	close()
	g.night(5,g.pack())
	act("cabinet","take_tool")
	act("breaker","power_light")
	close()
	act("brick2")
	close()
	g.night(6,g.pack())
	act("table","align")
	close()
	act("coat","take_money")
	check(g.Media.ready(g)!=smoke,"only the actual loan completes the evidence for the hotline")
	check(g.Court.can_take(g)!=smoke,"friendship alone does not qualify the tenant for takeover")
	act("pillow")
	check(g.Media.ready(g) and g.Court.can_take(g),"an independently found floor plan still qualifies")

func saved_supper(stowed:bool)->void:
	g.start(false)
	settle("liu")
	act("door")
	reply("pick2")
	reply("pick1")
	reply("pick0")
	act("trash","keep_ticket")
	close()
	act("packet")
	if stowed:
		act("desk","stow")
		close()
	act("bed","sleep")
	g.advance(2.3)
	check(g.s.night==2 and g.s.items.noodles==1 and g.Belt.has(g.s,"noodles")!=stowed,"one uneaten supper crosses midnight")
	if stowed:
		visit_chen("pick2")
		act("shoes","right")
		close()
		act("cup","pair")
		check("return_stub" in g.s.proof and "一包" not in g.s.body and "包角" not in g.s.body,"a stowed supper rules out a second package on the bottle receipt")
		close()
	else:
		act("cabinet","take_driver")
		visit_chen("pick0")
		check("loan" in g.s.proof and "一包" not in g.s.proof.loan[1],"the tool can be lent without a second supper on the loan")
	check(not g.s.stock.packet and g.s.items.noodles==1,"no duplicate on the second night")
	var carried:=g.pack()
	intrude("Chen has left but the TV has not yet come on")
	# Isolated inventory fixture: keep a dry packet for the later gift tests.
	g.Belt.next_night(carried,3)
	g.night(3,carried)
	settle("meter")
	act("door")
	reply("numbers")
	act("trash","res_bill")
	check("meter" in g.s.proof and "面饼" not in g.s.body and not g.s.stock.packet,"the meter slip does not promise nonexistent food")
	close()
	g.night(5,g.pack())
	if not stowed:
		act("thermos")
		g.use("table",1.04)
		check(g.s.hand=="hot","the earlier packet is now a hot supper")
	act("window","cloth")
	settle("zhang")
	act("door")
	for answer:String in ["pick1","pick0","pick0","pick0"]:reply(answer)
	check(g.has("warn") and "towel_tag" in g.s.proof and "一包" not in g.s.proof.towel_tag[1] and not g.s.stock.packet,"a towel still earns testimony without a duplicate meal")

func fallback()->void:
	g.night(2)
	settle("chen")
	if g.s.event!="chen":return
	act("door")
	reply("pick1")
	reply("pick1")
	reply("pick2")
	check(not g.s.stock.packet and "elder" not in g.s.friends,"declining the loan cannot earn supper")
	settle("drama")
	if g.s.page=="tv":choose("turn")
	check(not g.s.stock.packet and g.s.ad_left==30.,"the ad cannot create a packet")
	act("bed")
	check(g.option("sleep")==-1,"an active offer cannot be slept away")
	close()
	act("shoes","right")
	close()
	act("cup")
	check(g.s.page=="draft" and g.option("pair")>=0,"the second bottle can be returned during the countdown")
	if g.s.page!="draft":return
	choose("pair")
	close()
	check(g.s.stock.packet and "return_stub" in g.s.proof and not g.has("fed_tv"),"a real alternate favour, still not served")
	check("return_stub" in g.s.proof and "一包" in g.s.proof.return_stub[1],"an actual bottle exchange includes the meal on its stub")
	act("packet")
	act("thermos")
	g.use("table",1.08)
	check(g.s.event=="drama","cooking alone is not enough")
	act("tv")
	check(g.has("fed_tv") and not g.s.event and g.s.supper_left>0.,"one timely delivery")

func pages()->void:
	var pages_read:Dictionary={}
	g.start(false)
	for n:int in range(1,8):
		if n>1:g.night(n,g.pack())
		act("table","diary")
		check(g.s.page=="diary" and g.has("read"+str(n)) and g.s.body.length()>42,"a page in a person's voice")
		check(g.s.body not in pages_read,"individual diary page")
		pages_read[g.s.body]=true
		for forbidden:String in ["切勿","攻略","杂活","按住","答案","不要答","玩家","必须","主线"]:
			check(not forbidden in g.s.body,"instruction in diary "+str(n))
		choose("table")
		if n==7:check(g.option("letter")>=0,"the notches align in the last morning")
		close()
	check(g.book.has("ink") and not g.book.ink[1] and g.book.ink[5] and g.book.ink[6],"intrusion develops gradually")
	g.night(4)
	act("notice","keep_notice")
	check("coupon4" in g.s.proof and not "blue407" in g.s.proof,"a copied notice is not an original")
	var misleading:String=g.s.proof.coupon4[1]
	act("notice","peel")
	check(g.s.proof.coupon4[1]==misleading,"uncovering the lower copy does not rewrite the first impression")
	var intact:String=g.s.proof.blue407[1]
	close()
	g.s.veil=true
	g.journal("book")
	check(intact==g.s.proof.blue407[1] and g.option("jobs")==-1,"forgery cannot change originals")

func nurse_visit(bills:bool=false)->void:
	g.night(3)
	settle("meter")
	act("door")
	g.close()
	act("bed")
	check(g.option("sleep")>=0,"a conversation with no deadline does not hold the bed")
	close()
	act("door")
	reply("numbers" if bills else "decline")
	settle("nurse")

func interrupted_visit()->void:
	# Taking the entire bulletin after the bell used to bypass the knock.
	nurse_visit()
	g.advance(8.)
	act("radio","fm875")
	check(g.s.radio_left>g.s.visit_time,"the broadcast is longer than the remaining wait")
	g.advance(2.)
	check(g.s.mode=="breach" and g.s.night==3 and g.receipt.title=="无人应门","a radio cannot shelter an unanswered visit")
	g.retry()
	check(not g.has("ward") and not g.s.visitor and not g.s.radio_left,"no missed bulletin or knock survives retry")
	nurse_visit()
	intrude("ignored the nurse after meter")
	nurse_visit()
	act("door","pick0")
	check(g.s.page=="response" and g.option("next")>=0,"nurse has answered the first round")
	g.close()
	act("bed")
	check(g.option("sleep")>=0 and g.s.event=="nurse","a dangerous bed is still a choice while a response waits")
	close()
	act("door","next")
	g.close()
	act("bed")
	check(g.option("sleep")>=0 and g.s.visit_time>0.,"the next question still has a deadline")
	close()
	act("door")
	reply("pick0")
	reply("pick0")
	act("trash","reject")
	check(not g.s.trash,"no bill appears after declining the meter slips")
	act("bed","sleep")
	check(g.s.mode=="sleep","finishing the nurse releases the bed")
	g.advance(2.3)
	check(g.s.night==4 and g.s.mode=="room","finishing all callers permits sleep")

func stacked_bills(disposal:String)->void:
	nurse_visit(true)
	act("door")
	for i:int in 3:reply("pick0")
	var save:=Lease.new()
	save.snapshot(g)
	save.resume(g)
	check(g.s.trash=="qr" and g.has("unsorted"),"both papers survive a room snapshot")
	if disposal=="tool":
		act("cabinet","take_tool")
		g.use("trash",.1)
		g.use("trash",.1)
		check(g.s.f.tool_uses==3,"only the top paper can be cleared")
	else:
		act("mat")
		check(g.s.page=="mat" and g.option("sign")>=0 and g.option("res_bill")==-1,"the green code covers the bills")
		if g.s.page!="mat":return
		choose(disposal)
		if disposal=="sign":
			check(g.s.mode=="breach" and g.receipt.title=="代缴成功" and not g.has("billed"),"scanning the top paper never sorts the bills")
			return
	check(g.s.trash=="ads" and not g.has("billed"),"removing the code uncovers the original bills")
	if g.s.trash!="ads":return
	act("trash","res_bill")
	check(not g.s.trash and "meter" in g.s.proof and g.s.stock.packet,"the uncovered pair still earns one supper")

func meter(right:bool)->void:
	g.night(3)
	settle("meter")
	act("door")
	reply("numbers")
	check(not g.s.stock.packet and not "meter" in g.s.proof,"offering to sort the bills earns nothing by itself")
	act("breaker")
	check("2188" in g.s.title,"the physical meter can be read")
	close()
	act("trash")
	check(g.s.page=="draft" and g.option("res_bill")>=0 and g.option("biz_bill")>=0,"two copies still need separating")
	if g.s.page!="draft":return
	choose("res_bill" if right else "biz_bill")
	close()
	check(g.s.stock.packet==right and ("meter" in g.s.proof)==right,"only the house account earns supper")
	check(("misfile" in g.s.proof)!=right,"a mistaken copy survives")
	if right:check("meter" in g.s.proof and "面饼" in g.s.proof.meter[1],"the paper bag records the delivered meal")
	settle("nurse")
	act("door")
	for i:int in 3:reply("pick0")
	act("trash","reject")
	check(not g.s.trash and g.s.stock.packet==right,"a settled bill never returns with the code")
	g.night(7,g.pack())
	g.Court.split(g,"tear")
	choose("lights")
	check(("二一八八" in g.s.body)==right and ("八〇三一" in g.s.body)!=right,"reviewing a wrong slip can mislead the tenant")

func towel(share:bool,fetch:bool)->void:
	g.night(4)
	settle("wang")
	act("door")
	reply("food" if share else "decline")
	if share:
		act("offering")
		close()
	g.night(5,g.pack())
	if fetch:
		act("window","cloth")
		close()
	settle("zhang")
	act("door")
	reply("pick1")
	reply("pick0")
	var help:=share or fetch
	check((g.option("pick0")>=0)==help,"a towel has to exist before I hand it over")
	reply("pick0" if help else "pick1")
	reply("pick0" if help else "pick1")
	check(g.s.stock.packet==help and g.has("warn")==help and ("rider" in g.s.friends)==help,"the rider remembers who helped him")
	if help:check("towel_tag" in g.s.proof and "一包" in g.s.proof.towel_tag[1],"the rider's ticket describes the actual gift")
	settle("double")
	act("door")
	check(g.option("pick0")==-1,"no shared password when we never spoke to Liu")
	g.night(7,g.pack())
	g.Court.begin(g)
	g.s.trial=3
	g.Court.talk(g)
	check((g.option("warning")>=0)==help,"the rider knows which hand to watch")

func trust()->void:
	g.night(3)
	act("radio","fm875")
	g.advance(1.2)
	close()
	check(not g.has("ward"),"a fragment of the report is not enough")
	act("radio","fm875")
	g.advance(24.)
	close()
	check(g.has("ward"),"heard the duty roll")
	g.night(6)
	g.s.event="lu"
	g.Door.arrive(g)
	g.s.turn=4
	g.Door.open(g)
	check(g.option("pick1")==-1,"no physical charge or seal")
	for seal:int in [0,1]:
		g.night(6)
		act("cabinet","take_tool")
		g.s.seal=seal
		g.s.event="lu"
		g.Door.arrive(g)
		g.s.turn=4
		g.Door.open(g)
		reply("pick1")
		check(g.s.f.tool_uses==3+seal and not g.s.seal,"a paper seal takes priority and never spends both")

func _ready()->void:
	GlobalState.initialize()
	g=Game.new(GlobalState.s)
	run()
	remaining_visits()
	first_knock()
	abandoned_visit()
	favour(false)
	favour(true)
	exchange(false)
	exchange(true)
	saved_supper(false)
	saved_supper(true)
	fallback()
	pages()
	interrupted_visit()
	for disposal:String in ["reject","tool","sign"]:stacked_bills(disposal)
	meter(false)
	meter(true)
	towel(false,false)
	towel(false,true)
	towel(true,false)
	trust()
	print("THREADS checks=",count," failures=",errors)
	get_tree().quit(1 if errors else 0)
