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

func run()->void:
	g.start(false)
	for night:int in range(1,7):
		check(g.s.night==night and g.s.done.is_empty(),"nothing has been done "+str(night))
		check(not g.s.hand and not g.s.stock.packet,"no free item before a favour")
		g.journal("jobs")
		check(not g.s.page,"no secret shortcut to the old checklist")
		close()
		act("bed")
		check(g.option("jobs")==-1 and g.option("sleep")>=0,"sleep offered with zero chores")
		if g.option("sleep")<0:return
		choose("sleep")
		check(g.s.mode=="sleep","voluntary rest was not punished")
		g.advance(2.3)
	check(g.s.night==7 and not g.s.proof and not g.s.friends and g.Court.result(g)==5,"six quiet nights have a delayed price")
	check(not g.Media.ready(g) and not g.Court.can_take(g),"no imagined evidence")
	g.interact("table")
	check(g.option("letter")==-1,"unread sheets cannot assemble themselves")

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
	check(not g.s.stock.packet and g.s.ad_left>100.,"the ad cannot create a packet")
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
	favour(false)
	favour(true)
	fallback()
	pages()
	meter(false)
	meter(true)
	towel(false,false)
	towel(false,true)
	towel(true,false)
	trust()
	print("THREADS checks=",count," failures=",errors)
	get_tree().quit(1 if errors else 0)
