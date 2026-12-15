extends Node
## Simulate the doors with completely empty pockets. Samples of the visual
## response are taken in story_walk. The mixer suite measures the real voices.
const Session:=preload("res://scripts/story/session.gd")
const VISITS:={"liu":1,"chen":2,"nurse":3,"copy":4,"zhang":5,"double":5,"lu":6,
	"meter":3,"wang":4,"guard":5,"repair":5,"qing":6}
var g:Session
var errors:=0
var checks:=0
var decisions:=0
var heard:Array[String]=[]

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<=24:push_error(what)

func choose(id:String)->void:
	check(g.option(id)>=0,"missing %s on %s %s %s"%[id,g.s.event,g.s.turn,g.s.page])
	g.choose(id)

func finish()->void:
	if g.s.delay>0.:g.advance(g.s.delay+.05)
	choose("next")

func pick(i:int)->void:
	choose("pick"+str(i))
	finish()

func arrive(id:String,turn:int=0,carry:Dictionary={})->void:
	var n:int=VISITS[id]
	g.night(n,carry)
	var pos:int=0
	for row:Array in g.Book.EVENTS[n]:
		if row[0]==id:break
		pos+=1
	g.s.event_index=pos
	g.s.event=id
	g.Door.arrive(g)
	g.s.turn=turn
	g.interact("door")

func empty_pockets()->void:
	for id:String in VISITS:
		var main:bool=id in g.dialogs
		for i:int in (g.dialogs[id].rounds.size() if main else 1):
			arrive(id,i)
			var label:="%s/%d"%[id,i+1]
			var bodies:={}
			var viable:=0
			for choice:Array in g.s.list:
				var action:String=choice[0]
				if g.option(action)<0 or action=="fetch":continue
				check(choice.size()>=3 and not bodies.has(choice[2]),label+" duplicate or empty option")
				bodies[choice[2]]=true
				if main and g.dialogs[id].rounds[i].answers[int(action.trim_prefix("pick"))].has("fatal"):continue
				viable+=1
			check(viable>=2,label+" is a forced decision without inventory or prior clues")
			decisions+=1
	check(decisions==29,"24 main rounds and five neighbours")

func elder()->void:
	arrive("chen")
	pick(0)
	pick(1)
	check(g.option("fetch")>=0 and g.option("pick0")<0,"space to go looking without an imaginary loan")
	if g.option("fetch")>=0:
		choose("fetch")
		var left:float=g.s.visit_time
		check(left>=18. and g.exploring(),"Chen really waits")
		g.advance(g.s.listening+1.)
		g.interact("door")
		choose("fetch")
		check(is_equal_approx(g.s.visit_time,left-1.),"stepping away twice cannot renew the wait")
		g.interact("cabinet")
		choose("take_driver")
		g.interact("door")
		choose("pick0")
		check("loan" in g.s.proof and g.s.stock.packet and g.s.items.driver==0,"the promised receipt and bag arrive during the reply")
		var receipt:Dictionary=g.s.proof.duplicate(true)
		g.close()
		g.interact("door")
		check(g.s.page=="response" and g.s.proof==receipt,"reading the response again cannot trade twice")
		finish()
		check(g.s.proof==receipt and g.s.stock.packet and "elder" in g.s.friends,"the slip survives closing")
		var pact:=g.pack()
		arrive("copy",0,pact)
		choose("pick1")
		check(g.has("caught") and "loan" in g.s.proof,"the same neighbour remembers what he returned")
	arrive("chen",2)
	choose("pick2")
	check("敲两下" not in g.s.reply and not g.s.stock.packet and "elder" not in g.s.friends,"polite refusal costs the favour")
	finish()
	arrive("chen",2)
	pick(3)
	check("pipes" in g.s.proof and not g.s.stock.packet and "elder" not in g.s.friends,"the pipe offer earns information without supplies")
	arrive("copy",1,g.pack())
	check("两" in g.s.cue and "一" in g.s.cue,"a remembered rhythm changes the next encounter")
	arrive("chen",2)
	var before:int=g.s.vigilance
	pick(4)
	check(g.s.vigilance>before and g.has("bluff") and not g.s.stock.packet,"a phone call made before Friday backfires")
	arrive("copy",0,g.pack())
	check("电话" in g.s.cue,"the lie comes back in a different mouth")

func neighbours()->void:
	arrive("zhang",1)
	pick(2)
	check(g.has("rider_note"),"he shows his ticket")
	pick(1)
	check(g.option("pick0")<0,"turning him down cannot earn the left hand")
	pick(2)
	check("dispatch" in g.s.proof and not g.has("warn") and "rider" not in g.s.friends,"a second sort of help earns a different lead")
	arrive("double",0,g.pack())
	check("7162" in g.s.cue,"a delivery number shows up on the recruitment slip")
	var v:int=g.s.vigilance
	pick(2)
	check(g.has("leaked") and g.s.vigilance>v,"the caller obtains your voice")
	arrive("lu",0,g.pack())
	check("听得见" in g.s.cue,"the voice is borrowed behind the chain")
	arrive("nurse",1)
	pick(3)
	check("badge" in g.s.proof,"checking the back of the card leaves a witness mark")
	arrive("repair")
	choose("repair")
	check("electric" in g.s.proof and g.sheet.lookup("repair",g.s.reply).size()>0,"even without opening the calendar a real repairman replies")
	finish()
	arrive("guard")
	var start:int=heard.size()
	choose("register")
	check("guard" in g.s.friends and heard.size()==start,"the real guard never speaks")

func after_dark()->void:
	arrive("qing")
	choose("pencil")
	check("teeth" in g.s.proof and g.s.exchange.size()==2,"the teeth on Xu's pencil are a clue")
	finish()
	check(g.s.page=="talk" and not g.s.reply and g.s.voice_left<=0. and g.option("pencil")<0,"no repeated information or overlapping answer")
	choose("fetch")
	g.interact("coat")
	g.dismiss()
	g.interact("door")
	choose("match")
	check(g.has("qing") and "reel" in g.s.proof,"investigating still allows the matching halves")
	finish()
	arrive("copy",3)
	g.bond("elder")
	pick(3)
	check(g.has("lost") and "elder" not in g.s.friends and "erase" in g.s.proof,"signing costs a witness and leaves a copy")
	g.night(7,g.pack())
	check(g.Court.result(g)==5,"erased witness has no vote in the settlement")
	g.Court.begin(g)
	for path:String in ["surname","account","phone","carbon"]:
		var v:int=g.s.vigilance
		choose(path)
		check(v!=g.s.vigilance and g.s.page=="answer","a visible reaction at the table "+path)
		choose("continue")
	choose("tear")
	check(g.option("rub")>=0 and g.option("lights")>=0,"unprepared tenant can still inspect both sides")
	choose("rub")
	check(g.has("rubbing") and g.option("residential")>=0 and g.option("commercial")>=0,"pencil and light both expose numbers")
	choose("residential")
	choose("hand"+str(g.s.left_slot))
	choose("pull")
	for i:int in 7:
		choose("name"+str(i))
		choose("next_name")
	check(g.s.page=="signature" and g.s.list.size()>=3,"a blank contract can be challenged")
	choose("ask_owner")
	check(g.s.voice_left>1. and g.s.page=="admit","the landlady responds")
	choose("ask_again")
	check(g.option("ask_owner")<0 and g.option("agent")>=0,"the name cannot be farmed for calm")
	choose("leave_blank")
	choose("withdraw")
	check(g.option("leave_blank")>=0 and g.option("agent")>=0,"an unsigned page can still be taken back")
	choose("leave_blank")
	choose("lose_copy")
	check(g.s.mode=="film" and g.s.end_no==5 and not g.s.deposit,"abandoning both copies forfeits the deposit")

func speech()->void:
	# No spoken action captions and no spoken answers without a local recording.
	const MOTION:=["loan","cigarette","inspect","shift_form","tap","press","seal_eye","lost","warn",
		"monitor","hide","still","chain","unsealed","silent","blind","seat","return","copy"]
	const TEXT_ONLY:=["inspect","stall","shift_form","tap","press","dark","seal_eye","lost","monitor",
		"hide","still","chain","unsealed","blind"]
	for id:String in g.dialogs:
		var d:Dictionary=g.dialogs[id]
		for turn:int in d.rounds.size():
			var r:Dictionary=d.rounds[turn]
			var actor:String="landlady" if id=="lu" and not turn else d.actor
			check(g.sheet.duration(actor,r.line)>0.,"spoken visit "+r.line)
			for option:Dictionary in r.answers:
				if "fatal" in option:continue
				var verb:String=option.get("effect","")
				var action:bool=verb in MOTION or (id=="lu" and turn==0 and option==r.answers[1])
				check((g.sheet.duration("tenant",option.body)>0.)!=action,"tenant "+option.body)
				check((g.sheet.duration(d.actor,option.answer)>0.)!=(verb in TEXT_ONLY),"answer "+option.answer)
	for id:String in g.Door.EXTRA:
		var d:Array=g.Door.EXTRA[id]
		check((g.sheet.duration(id,d[2])>0.)==(id!="guard"),"neighbour speaks or shows board "+id)
		for item:Array in d[3]:
			arrive(id)
			if item[0]=="match":g.mark("pencil")
			if item[0]=="cigs":g.take("smoke")
			g.Door.round_at(g,false)
			choose(item[0])
			if item[0]=="fetch":
				check(g.exploring() and g.s.voice_left>0.,"audible request to wait")
				continue
			check(g.s.reply!="" and (g.sheet.duration(id,g.s.reply)>0.)==(id!="guard"),"reply or chalk "+id+"/"+item[0])
	for i:int in 5:
		g.night(7)
		g.mark("luo")
		g.mark("report")
		g.mark("warn")
		g.s.seal=1
		g.proof("whole","账本","")
		g.proof("half","合同","")
		g.Court.begin(g)
		g.s.trial=i
		g.Court.talk(g)
		var all:Array=g.s.list.duplicate(true)
		check(g.sheet.duration("landlady",g.s.body)>0. and all.size()>=2,"spoken table turn "+str(i))
		for choice:Array in all:
			var k:String=choice[0]
			if k in ["sign","tear"]:continue
			check(g.sheet.duration("tenant",choice[2])>0.,"spoken objection "+k)
			g.mode("table")
			g.s.trial=i
			g.Court.talk(g)
			choose(k)
			check(g.s.voice_left>=g.sheet.duration("tenant",choice[2]),"whole turn "+k)

func sources()->void:
	# Hallway, receiver and radio must also have the right byline in the folio.
	var who:String="听筒里的小刘"
	arrive("double")
	choose("pick2")
	var phone:Array=g.sheet.lookup("liu",g.s.reply)
	check(phone.size()==1 and g.sheet.route(phone[0],"door")==g.sheet.Mix.PHONE,"the borrowed phrase comes from the receiver")
	check(g.s.title==who and g.s.log.back()==[who,g.s.reply],"the receipt of the test call has a voice")
	var size:int=g.s.log.size()
	g.close()
	g.interact("door")
	check(g.s.log.size()==size and g.s.log.back()[0]==who,"a repeated response keeps its original source and is not logged twice")
	arrive("zhang")
	choose("pick1")
	check(g.s.log.back()==["值班室",g.s.reply],"the porter answers the call")
	var reply:String=g.s.reply
	g.close()
	g.interact("phone")
	choose("zero")
	choose("dial02")
	g.advance(g.s.busy+.05)
	check(g.has("check_2") and g.s.log.back()[0]=="墙机","a completed call adds a later entry")
	var after_call:Array=g.s.log.duplicate(true)
	choose("close")
	g.interact("door")
	check(g.s.page=="response" and g.s.title=="值班室" and g.s.body==reply,"the original answer can still be read")
	check(g.s.log==after_call,"returning to the peephole after a call must not copy the answer into the folio")
	arrive("copy",3)
	choose("pick1")
	g.advance(5.1)
	check(g.s.log.back()==["收音机",g.s.reply],"the correction is a broadcast")
	arrive("chen",2)
	var waiting:String=g.s.list[g.option("fetch")][2]
	choose("fetch")
	check(g.exploring() and g.s.caption==waiting and g.s.speaker=="我","the request to wait follows the player into the room")
	for patrol:bool in [false,true]:
		for act:String in ["half","seal","hotline","tear"]:
			g.night(7)
			if patrol:g.bond("guard")
			g.mark("report")
			g.s.seal=1
			g.proof("half","原件","陆明")
			g.Court.begin(g)
			g.s.trial=4
			g.Court.talk(g)
			heard.clear()
			choose(act)
			var quote:="两张单钉在一起，哪有分开的道理。"
			check(heard.count(quote)==int(not patrol),"the red armband keeps the owner quiet "+act)
			choose("rub")
			check(heard.count(quote)==int(not patrol),"the rubbing must not replay the exchange "+act)

func cost()->void:
	for available:int in 4:
		arrive("lu",4)
		var stamp:bool=bool(available&1)
		var tool:bool=bool(available&2)
		if stamp:g.s.seal=2
		if tool:g.Kit.discover(g.s)
		g.Door.round_at(g,false)
		var index:int=g.option("pick1")
		check((index>=0)==(stamp or tool),"cannot offer a return without a real cost")
		if index<0:continue
		var kind:String="印签" if stamp else "清障工具"
		var expected:int=1 if stamp else g.Kit.CAPACITY-1
		var shown:String=g.s.list[index][2]
		check(shown.contains(kind),"see the item before the choice "+kind)
		choose("pick1")
		check(g.s.seal==int(stamp) and g.s.f.tool_uses==(int(tool)*g.Kit.CAPACITY-int(not stamp)),"only the displayed item is consumed "+kind)
		check(kind in g.s.impression and str(expected) in g.s.impression,"show what is left "+kind)
		check(["我",shown] in g.s.log,"the folio records the specific action")
		var funds:Array=[g.s.seal,g.s.f.tool_uses]
		g.close()
		g.interact("door")
		check(funds==[g.s.seal,g.s.f.tool_uses],"reopening cannot spend again")
		check(g.s.impression.contains(kind),"the same receipt on re-entry")

func wrong_turns()->void:
	arrive("liu",2)
	pick(0)
	g.interact("trash")
	choose("cross_ticket")
	check("crossed" in g.s.proof and "liu" not in g.s.friends and not g.s.stock.packet,"cutting the extra ticket leaves a scrap, no parcel")
	arrive("chen",2,g.pack())
	check("裁掉" in g.s.cue,"a lost surname turns up at the door")
	pick(2)
	g.interact("shoes")
	choose("right")
	g.dismiss()
	g.interact("cup")
	choose("void_pair")
	check("void_milk" in g.s.proof and not g.s.stock.packet,"the milk station sends a cancelled slip, never the reward")
	arrive("copy",0,g.pack())
	check("销掉" in g.s.cue and g.s.visit_time<5.,"the impostor returns the voided slip")
	arrive("guard")
	g.take("smoke")
	g.Door.round_at(g,false)
	choose("cigs")
	check(g.has("patrol_fine") and g.s.exchange.size()==2,"chalk ticket in hand")
	finish()
	g.night(7,g.pack())
	g.Court.begin(g)
	choose("surname")
	choose("continue")
	check("罚款" in g.s.cue,"the same ticket at checkout")

func _ready()->void:
	GlobalState.initialize()
	g=Session.new(GlobalState.s)
	g.line.connect(func(actor:String,text:String,_scope:String)->void:
		if actor and text and g.sheet.lookup(actor,text):heard.append(text))
	empty_pockets()
	elder()
	neighbours()
	after_dark()
	speech()
	sources()
	cost()
	wrong_turns()
	print("PORCH decisions=",decisions," checks=",checks," errors=",errors)
	get_tree().quit(1 if errors else 0)
