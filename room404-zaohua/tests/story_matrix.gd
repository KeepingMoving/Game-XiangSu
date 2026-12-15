extends Node
## Branch, timing and asset checks. mix_story.tscn separately validates sound output.
const Game:=preload("res://scripts/story/session.gd")
const ActorCache:=preload("res://room404/audio/voice_cache.gd")
const MAIN:={"liu":1,"chen":2,"nurse":3,"copy":4,"zhang":5,"double":5,"lu":6}
var g:Game
var checks:=0
var failures:=0
var turns:=0
var options:=0
var fatal:=0
var speeches:Array=[]
var effects:Array[String]=[]

func check(ok:bool,which:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<24:push_error(which)

func _ready()->void:
	GlobalState.initialize()
	g=Game.new(GlobalState.s)
	g.line.connect(func(who:String,text:String,src:String)->void:
		if who and text:speeches.append([who,text,src]))
	g.sound.connect(func(id:String,_anchor:String)->void:effects.append(id))
	material()
	for id:String in MAIN:
		var tree:Dictionary=g.dialogs[id]
		for t:int in tree.rounds.size():
			rounds(id,t,tree.rounds[t])
	for j:int in 2:denied(j)
	paper_and_static()
	for powered:bool in [false,true]:sample_channel(powered)
	for steal:bool in [false,true]:recording(steal)
	for n:int in [2,3,4,5,6,7]:
		air(n)
	phone()
	device_tails()
	witness()
	late_supper()
	saved_supper()
	hunger_calls()
	full_pockets()
	carry_dry_packet()
	print("STORY MATRIX ",checks," failures=",failures," rounds=",turns," options=",options," taboo=",fatal)
	get_tree().quit(1 if failures else 0)

func material()->void:
	var mem:=ActorCache.new()
	var baseline:=mem.files.size()
	var seen:Dictionary={}
	g.sheet.install(mem)
	for role:String in g.sheet.lines:
		for words:String in g.sheet.lines[role]:
			var keys:Array=g.sheet.lookup(role,words)
			for k:String in keys:
				seen[k]=1
				check(k in g.sheet.voices and k in mem.files,"bound "+k)
	for k:String in g.sheet.voices:
		var v:Dictionary=mem.fetch(k)
		check(v and k in seen,"indexed "+k)
		if not v:continue
		check(v.actor==g.sheet.voices[k][0],"actor "+k)
		check(absf(v.sample.get_length()-g.sheet.voices[k][1])<.001,"time "+k)
		check(v.levels.size()>2 and Array(v.levels).max()>.29,"lip "+k)
	check(mem.cache.size()<=24 and seen.size()>=270,"bounded voice bank")
	for i:int in g.Intro.CUTS.size():
		var cue:Array=g.Intro.CUTS[i]
		if not cue[4]:continue
		var next:float=g.Intro.CUTS[i+1][0]
		if cue[4]=="landlady" and i==6:next=g.Intro.CUTS[8][0]
		var duration:float=g.sheet.duration(cue[4],cue[3])
		check(duration>0. and cue[0]+duration<=next-.035,"speech fits scene "+str(i))
	g.sheet.uninstall(mem)
	check(mem.files.size()==baseline and mem.cache.is_empty(),"classic restored")
	var loops:=0
	for key:String in AudioManager.field.groups:
		var spec:Dictionary=AudioManager.field.groups[key]
		if not spec.loop:continue
		for i:int in int(spec.count):
			var ogg:AudioStreamOggVorbis=load("res://room404/audio/air/%s_%02d.ogg"%[key,i+1])
			check(ogg!=null and ogg.loop and absf(ogg.get_length()-spec.seconds)<.03,"OGG "+key)
			loops+=1
	check(loops==12,"all room channels")

func enter(id:String,t:int,earned:bool)->void:
	g.night(MAIN[id])
	var s:Dictionary=g.s
	s.event=id
	s.clock=g.Book.EVENTS[s.night].back()[1]
	g.Door.arrive(g)
	s.turn=t
	if earned:
		check(g.Kit.discover(s),"the available actor carries the tool")
		for flag:String in ["deposit","loan","rest","seen","warn","breakfast","towel","ward","read6"]:g.mark(flag)
		s.cover=false
		s.incense=3
		s.circuits.altar=true
		for item:String in ["tape","driver","smoke"]:g.take(item)
	elif s.night==5:s.veil=true
	speeches.clear()
	g.Door.open(g)

func rounds(id:String,t:int,row:Dictionary)->void:
	turns+=1
	enter(id,t,false)
	var label:=id+":"+str(t)
	var s:=g.s
	check(speeches.size()==1 and g.sheet.lookup(speeches[0][0],s.dialogue).size()>0,"visitor performance "+label)
	check(s.listening>0. and s.visit_time==float(g.dialogs[id].times[t]),"deadline "+label)
	for j:int in row.answers.size():
		if row.answers[j].get("requires",""):check(g.option("pick"+str(j))<0,"locked "+label+str(j))
	g.advance(s.listening+.25)
	var remaining:float=s.visit_time
	g.close()
	g.advance(.25)
	g.interact("door")
	check(is_equal_approx(s.visit_time,remaining-.25),"reentry "+label)
	g.pause()
	g.advance(9.)
	check(is_equal_approx(s.visit_time,remaining-.25),"paused deadline "+label)
	g.pause()
	g.advance(s.visit_time+.05)
	check(g.s.mode=="breach" and g.receipt.title=="迟到的答复","unanswered "+label)
	for j:int in row.answers.size():
		enter(id,t,true)
		options+=1
		var a:Dictionary=row.answers[j]
		var key:="pick"+str(j)
		var tag:=label+"/"+key
		var k:=g.option(key)
		check(k>=0 and not str(g.s.list).contains("禁忌"),"equivalent choices "+tag)
		if k<0:continue
		var v:int=g.s.vigilance
		var left:float=g.s.visit_time
		g.choose(key)
		if a.has("fatal"):
			fatal+=1
			check(g.s.cut and g.s.mode=="breach" and g.receipt.title==a.fatal,"taboo "+tag)
			g.choose("next")
			g.advance(.599)
			check(g.s.vigilance==100 and g.s.visit_time==left and g.s.mode=="breach","locked "+tag)
			g.advance(.002)
			check(g.s.mode=="receipt" and 20 in g.history.awards,"settled "+tag)
		else:
			if g.s.delay>0.:g.advance(g.s.delay+.01)
			check(g.s.page=="response" and g.s.reply!="" and g.option("next")>=0,"reply "+tag)
			check(g.s.vigilance==clampi(v+int(a.delta),0,100),"consequence "+tag)
			if a.get("effect","")=="lost":check(g.has("lost") and "陈福来" not in g.Court.witnesses(g),"lost witness")
			g.choose("next")
			check(g.s.turn==t+1 and (g.s.event=="" or g.s.page=="talk"),"following "+tag)

func denied(kind:int)->void:
	if kind==0:
		enter("double",1,true)
		g.choose("pick1")
		g.advance(.2,"",true)
		check(g.s.mode=="breach","movement while hiding in place")
	else:
		enter("lu",3,true)
		g.choose("pick0")
		g.advance(2.999)
		check(g.s.delay>0. and not g.has("silent"),"silence pending")
		g.advance(.002)
		check(g.has("silent"),"silence lasts three seconds")

func paper_and_static()->void:
	enter("copy",2,true)
	g.s.locked=false
	effects.clear()
	g.choose("pick1")
	g.advance(.51)
	check(not g.s.locked and "desk_iron" in effects and "bed_cough" in effects,"Chen still uses the cup and cough")
	enter("lu",2,true)
	g.s.locked=false
	effects.clear()
	g.choose("pick0")
	g.advance(.51)
	check(g.s.locked and "door_chain" in effects,"Lu physically locks the chain")
	check("desk_iron" not in effects and "bed_cough" not in effects,"Lu does not replay Chen's cup")
	g.choose("next")
	check(g.s.channel==4 and g.s.circuits=={"light":false,"altar":true,"tv":true},"Lu preserves the altar within the two-circuit limit")
	check("tv_on" in effects and "grid_overload" not in effects and g.s.incense==3,"Lu starts TV without a trip")
	check(effects.count("grid_toggle")==1,"one breaker strike during the automatic transfer")
	enter("lu",2,true)
	g.s.circuits={"light":true,"altar":false,"tv":true}
	g.choose("pick1")
	effects.clear()
	g.choose("next")
	check(g.s.channel==4 and g.s.circuits.light and g.s.circuits.tv and "tv_on" not in effects and "tv_off" not in effects,"live TV only retunes")

func sample_channel(powered:bool)->void:
	enter("copy",3,true)
	g.s.circuits.light=false
	g.s.circuits.tv=powered
	g.history.awards.erase(14)
	g.mark("cup4")
	g.choose("pick1")
	g.advance(5.01)
	check(g.s.radio_left>0. and speeches.back()==["station",g.Book.CORRECTION,"radio"],"FM 87.5 correction plays")
	g.advance(g.s.radio_left+.01)
	check(14 in g.history.awards,"automatic retune preserves the correction")
	g.choose("next")
	check(g.s.circuits.tv==powered and g.s.channel==4,"Chen sets channel four without changing power "+str(powered))
	g.interact("tv")
	if not powered:g.choose("toggle_tv")
	g.advance(3.2,"tv")
	check(g.s.mode=="room" and "样张" in g.s.body and not g.s.tv_after,"fourth-night sample stays safe "+str(powered))

func recording(steal:bool)->void:
	enter("liu",2,false)
	g.choose("pick2" if steal else "pick1")
	g.night(5,g.pack())
	g.done("floor")
	g.advance(2.6)
	g.interact("door")
	g.choose("pick0")
	var recent:="外卖呢？举起来我看看。"
	var original:="你说的陆师傅，搬走前跟你说什么了？"
	check(g.s.echoes.back()==recent and (original in g.s.echoes)==steal,"Zhang displaces Liu on the recording")
	g.night(6,g.pack())
	var path:="user://test-echo-"+str(Time.get_ticks_usec())+".json"
	var ledger=preload("res://scripts/story/lease_file.gd").new(path)
	ledger.snapshot(g)
	check(ledger.save(g),"save recordings")
	g.home()
	check(ledger.load_into(g),"reload recordings")
	ledger.resume(g)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.s.event_index=1
	g.s.done=g.s.jobs.duplicate()
	g.advance(2.6)
	check(g.s.event=="lu" and speeches.back()==["tenant",original if steal else recent,"room"],"Lu plays the saved recording "+str(steal))
	if steal:
		g.s.echoes.erase(original)
		g.Door.arrive(g)
		check(speeches.back()==["tenant",recent,"room"],"absent stolen recording falls back to the latest")

func air(n:int)->void:
	g.night(n)
	g.interact("radio")
	g.choose("fm988")
	check(g.s.radio_left>0. and g.sheet.duration("committee",g.s.station)>0.,"tuned "+str(n))
	g.advance(g.s.radio_left-.04)
	g.choose("fm875")
	g.advance(.11)
	check(not g.has("fm"+str(n)),"cancelled notice "+str(n))
	g.choose("fm988")
	g.advance(g.s.radio_left+.001)
	check(g.has("fm"+str(n)),"full notice "+str(n))
	g.dismiss()
	if n==4:
		g.mark("cup4")
		g.mark("answered_copy")
		g.history.awards.erase(14)
		g.Media.radio(g,875)
		g.advance(g.s.radio_left-.1)
		g.dismiss()
		check(14 not in g.history.awards,"cut news")
		g.Media.radio(g,875)
		g.advance(g.s.radio_left+.01)
		check(14 in g.history.awards,"correction delivered")
	if n==6:
		g.mark("qing")
		g.proof("cassette","磁带","证物")
		g.Media.radio(g,404)
		check(g.s.tape_left==0.,"cassette light")
		g.s.circuits.light=false
		g.Media.radio(g,404)
		g.advance(13.99)
		g.dismiss()
		check(not g.has("tape"),"cut tape missing")
		check(g.sheet.duration("bed",g.Book.TAPE)<=13.9,"recording fits")

func device_tails()->void:
	for interrupted:bool in [true,false]:
		g.night(7)
		g.interact("phone")
		g.choose("extensions")
		g.choose("dial406")
		g.advance(.43)
		g.later(.98,"guard_chalk","door")
		effects.clear()
		if interrupted:
			g.dismiss()
			g.interact("phone")
		else:
			g.pause()
			g.advance(4.)
			check(not effects.has("guard_chalk"),"paused phone holds pending chalk")
			g.pause()
		g.advance(1.28)
		check(effects.count("guard_chalk")== (1 if interrupted else 2),"only the live call and independent door may sound. Interrupted="+str(interrupted))
		g.dismiss()
	for action:String in ["fm988","fm0","close","keep"]:
		g.night(2)
		g.interact("radio")
		g.choose("fm875")
		g.advance(.04)
		effects.clear()
		if action!="keep":g.choose(action)
		g.advance(24.)
		check(effects.count("reel_drag")==int(action=="keep"),"late 87.5 tape after "+action)
		check(effects.count("tuner_lock")==int(action in ["keep","fm988"]),"single active tuner after "+action)
		g.dismiss()

func phone()->void:
	g.night(6)
	for num:String in ["01","02","03","04","05","114","504","403","10086","404","message1","message2","12345","999"]:
		g.Media.phone(g)
		g.Media.dial(g,num)
		check(g.s.busy>.0 and g.sheet.lookup(speeches.back()[0],g.s.body),"line "+num)
		g.advance(g.s.busy+.03)
		check(not g.has("report") and not g.s.pending,"unaccepted "+num)
		g.dismiss()
	for mask:int in 8:
		g.night(6)
		for i:int in 3:
			if mask & (1<<i):g.proof(["drawing","blue407","aligned"][i],"原件","比对")
		g.Media.phone(g)
		g.Media.dial(g,"12345")
		check(g.sheet.duration("hotline",g.s.body)>1.,"missing proof speech "+str(mask))
		g.advance(g.s.busy-.05)
		g.dismiss()
		check(not g.has("report"),"early hangup "+str(mask))
		g.Media.phone(g)
		g.Media.dial(g,"12345")
		g.advance(g.s.busy+.1)
		check(g.has("report")== (mask==7),"report "+str(mask))
	g.night(7)
	for idx:int in range(401,409):
		g.Media.phone(g)
		speeches.clear()
		g.Media.dial(g,str(idx))
		check(speeches.is_empty()==(idx==406),"silent patrol "+str(idx))
		g.advance(g.s.busy+.1)
		g.dismiss()
	check(g.s.confirmed.size()==8,"all verified")

func witness()->void:
	for i:int in 5:
		g.night(7)
		for j in i:g.bond(["liu","elder","rider","former"][j])
		check(g.Court.result(g)==(5 if i==0 else (2 if i<3 else 1)),"witness count "+str(i))
		g.mark("report")
		check(g.Court.result(g)==3 and not g.Court.can_take(g),"hotline priority")
	g.night(7)
	g.mark("report")
	g.Court.end(g,3)
	check(not g.s.full and 3 not in g.history.awards,"report alone cannot unlock reunion")

func _second_night()->void:
	g.night(2)
	check(preload("res://tests/story_parcel.gd").earn(g),"earn noodles from Chen")
	g.done("bin")
	g.done("radio")
	speeches.clear()

func late_supper()->void:
	_second_night()
	g.advance(2.6)
	check(g.s.event=="drama" and g.s.page=="tv" and g.s.ad_left==30.,"the ad starts a 30-second deadline")
	g.choose("skip_ad")
	check(g.s.mode=="breach" and not g.has("fed_tv"),"pressing skip immediately violates the lease")
	var first:String=g.receipt.get("title","")
	g.advance(.61)
	check(g.s.mode=="receipt" and first in g.history.failures,"skipping has its own file")
	g.retry()
	check(not g.s.event and not g.s.ghosts and g.s.ad_left==0. and g.s.night==2,"retry removes the interruption")
	_second_night()
	g.advance(2.6)
	g.close()
	check(g.exploring(),"back closes the CRT without pausing the room")
	g.advance(22.,"bed")
	check(g.s.ad_left==8. and g.s.event=="drama" and "tv" not in g.s.friends,"turning around doesn't settle the ad")
	g.journal("book")
	g.advance(7.99)
	check(g.s.mode=="room" and g.s.ad_left>0. and g.s.ad_left<.011,"time passes in the journal")
	g.pause()
	g.advance(45.)
	check(g.s.mode=="room" and g.s.ad_left>0. and g.s.ad_left<.011,"pause freezes the final frame")
	g.pause()
	g.advance(.01)
	check(g.s.mode=="breach" and not g.has("fringe") and not g.has("fed_tv"),"zero means death even while reading")
	g.advance(.61)
	check(g.s.mode=="receipt" and g.receipt.get("title","") not in [first,""],"starvation is a separate violation")
	_second_night()
	g.interact("thermos")
	g.interact("packet")
	g.use("table",1.)
	check(g.s.hand=="hot" and not g.has("fed_tv"),"early preparation is allowed")
	g.advance(2.6)
	g.choose("turn")
	g.use("tv_guest",1.5)
	check(g.s.toast_left<=0.,"ordinary item use does not incorrectly reject the right meal")
	g.advance(3.,"tv")
	check(g.s.items.hot==1 and g.s.event=="drama" and not g.has("fed_tv"),"using instead of interacting cannot feed her")
	g.interact("desk")
	g.choose("stow")
	g.dismiss()
	g.interact("tv")
	check(not g.s.page and not g.Room.prompt(g.s,"tv") and g.s.items.hot==1,"desk cannot feed the guest")
	g.dismiss()
	g.interact("desk")
	g.choose("take_hot")
	var slot:int=g.s.selected
	g.select(0)
	g.interact("tv")
	check(g.exploring() and g.s.event=="drama" and g.s.items.hot==1,"a bowl in the wrong slot cannot feed her")
	g.dismiss()
	g.select(slot)
	effects.clear()
	g.interact("tv")
	g.interact("tv")
	check(g.has("fed_tv") and not g.s.event and g.s.items.hot==0 and g.s.friends.count("tv")==1 and not g.s.page,"one handover even on double input")
	g.advance(1./60.)
	check(g.s.ready and "tv_occupant" in effects and "ready_yawn" not in effects,"no yawn over her first words on receiving the bowl")
	g.advance(120.)
	check(g.s.mode=="room" and not g.s.ad_on_air and g.s.ad_left==0. and g.s.ready and "ready_yawn" not in effects,"cleared ad cannot expire or replay a yawn later")
	check(speeches.count(["tv",g.Supper.FRINGE,"tv"])==1 and g.s.log.count(["林晓雪",g.Supper.FRINGE])==1,"the spoken remark is recorded once")
	_second_night()
	g.advance(2.6)
	g.choose("turn")
	g.interact("packet")
	g.interact("thermos")
	g.use("table",1.1)
	g.interact("tv")
	g.journal("book")
	check(g.s.page=="book" and g.has("fringe") and speeches.back()==["tv",g.Supper.THANKS,"tv"],"the favour and thanks are immediate")
	check(g.Supper.THANKS in g.s.body and g.Supper.FRINGE not in g.s.body,"opening the folio must not reveal the next line")
	g.advance(g.s.fringe_wait+.05)
	g.close()
	g.advance(5.)
	check(["tv",g.Supper.FRINGE,"tv"] not in speeches and g.s.log.back()==["林晓雪",g.Supper.THANKS],"a skipped remark leaves only the thanks in the folio")
	g.night(1)
	g.s.event_index=1
	g.done("floor")
	g.done("supper")
	effects.clear()
	g.advance(.1)
	g.advance(2.)
	check(g.s.ready and "ready_yawn" not in effects,"no audible task-completed prompt")
	_second_night()
	g.s.stock={"thermos":false,"packet":false,"mop":true}
	g.advance(2.6)
	g.choose("turn")
	check(g.s.stock.thermos and g.s.stock.packet,"an already earned parcel remains available when the ad starts")
	g.interact("packet")
	g.interact("thermos")
	g.use("table",.99)
	g.pause()
	g.pause()
	g.use("table",.02)
	check(not g.s.items.hot,"pausing cancels a half-poured bowl")
	g.use("table",.98)
	check(g.s.hand=="hot" and g.s.items.hot==1 and g.s.items.noodles==0,"holding the flask to the end makes one bowl")
	g.advance(30.,"tv")
	check(g.s.mode=="breach" and not g.has("fed_tv") and g.s.items.hot==1,"waiting with a hot bowl is fatal")
	_second_night()
	g.advance(2.6)
	for i:int in 1799:g.advance(1./60.,"tv")
	check(g.s.mode=="room" and g.s.page=="tv" and g.s.ad_left>0. and g.s.ad_left<.017,"last 60 Hz frame on the CRT")
	check(g.s.voice_left<=0.,"no interrupted final hunger call at natural expiry")
	g.advance(1./60.,"tv")
	check(g.s.mode=="breach" and g.receipt.title=="最后一顿夜宵","the open CRT expires exactly at 30 seconds")

func saved_supper()->void:
	_second_night()
	g.advance(2.6)
	g.choose("turn")
	g.interact("packet")
	g.interact("thermos")
	g.use("table",1.1)
	g.advance(15.25,"bed")
	var path:="user://test-supper-"+str(Time.get_ticks_usec())+".json"
	var ledger=preload("res://scripts/story/lease_file.gd").new(path)
	ledger.snapshot(g)
	check(ledger.save(g),"save an active interruption")
	g.home()
	check(ledger.load_into(g),"restore active interruption")
	ledger.resume(g)
	check(g.s.event=="drama" and g.s.ad_left==14.75 and g.s.hand=="hot" and not g.has("fed_tv"),"reopening does not gift extra time or take the meal")
	check(not g.s.caption and g.s.hunger_wait>0.,"a stopped TV voice leaves no stale subtitles but keeps the interval")
	var before:Dictionary=ledger.pending.duplicate(true)
	for value:Variant in [-1.,30.001,119.,120.,INF,NAN,"later",30]:
		ledger.pending.ad_left=value
		check(not ledger.save(g),"invalid countdown "+str(value))
	ledger.pending=before.duplicate(true)
	ledger.pending.erase("hunger_line")
	ledger.pending.erase("hunger_wait")
	ledger.pending.away=1.75
	ledger.pending.ad_left=0.
	var older:=Game.new(GlobalState.s)
	older.checkpoint=g.checkpoint.duplicate(true)
	ledger.resume(older)
	check(older.s.mode=="breach" and not older.has("fed_tv"),"a zero-time pre-update ad cannot be won by reloading")
	ledger.pending=before.duplicate(true)
	ledger.pending.event=""
	ledger.pending.event_index=2
	ledger.pending.ready=true
	check(not ledger.save(g),"erasing an active ad must not bypass the handover")
	ledger.pending=before
	g.interact("tv")
	ledger.snapshot(g)
	check(ledger.save(g),"save the completed favour")
	g.home()
	check(ledger.load_into(g),"restore completed favour")
	ledger.resume(g)
	g.advance(120.)
	check(g.has("fed_tv") and not g.s.event and not g.s.items.hot and g.s.ready,"cannot spend the saved bowl twice")
	for file:String in [path,path+".bak",path+".next"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	# An older seven-night save knows only the completed ad, never a meal.
	g.night(7)
	g.mark("ad_watched")
	g.mode("audit")
	g.s.left_slot=0
	g.s.fake_boxes=[]
	g.Court.choose(g,"residential")
	check(g.s.ad_left==119. and "面" not in g.s.body and 16 in g.history.awards,"an earlier lease keeps the original rescue")
	g.advance(120.)
	check(g.s.mode=="audit" and g.s.ad_left==0.,"the seventh-night favour has a harmless timer")

func hunger_calls()->void:
	_second_night()
	g.advance(2.6)
	g.choose("turn")
	check(speeches==[["tv","我好饿……","tv"]] and g.s.caption=="我好饿……" and g.s.voice_left>3.,"her voice comes first and survives leaving the CRT")
	check(g.s.toast_left<=0.,"no objective on leaving the ad")
	for word:String in ["热面","干面","暖水瓶","递给","冲泡","跳过"]:
		check(not word in g.Diary.notes(g)+g.Room.GLOW.T04[1],"no instructions on the wall or journal "+word)
	g.advance(4.1)
	check(speeches.size()==1 and g.s.voice_left<=0.,"silence between pleas")
	g.interact("radio")
	g.choose("fm988")
	var spoken:int=speeches.size()
	var until:float=g.s.radio_left
	g.advance(until-.02)
	check(speeches.size()==spoken and speeches.back()[0]=="committee","no hunger voice over an active bulletin")
	g.dismiss()
	g.advance(.2)
	check(speeches.size()==spoken+1 and speeches.back()==["tv","我好饿……我好饿……","tv"],"the deferred second request is heard once")
	# Listen to the uninterrupted run separately. The full radio bulletin
	# occupies almost half the clock, so its missed lines must not queue up.
	_second_night()
	g.advance(2.6)
	g.choose("turn")
	var end:float=g.s.elapsed+g.s.voice_left
	var gaps:Array[float]=[]
	for i:int in 1799:
		var previous:int=speeches.size()
		g.advance(1./60.)
		if g.s.mode!="room":break
		if speeches.size()==previous:continue
		check(speeches.size()==previous+1 and g.s.elapsed>end+1. and g.s.voice_left>3.,"spaced complete hunger requests "+str(i))
		check(speeches.back()==["tv",g.s.caption,"tv"],"each request matches its live subtitle")
		check(g.s.caption.begins_with("我好饿") and not "水" in g.s.caption,"no recipe in any of the repeated whispers")
		gaps.append(g.s.elapsed-end)
		end=g.s.elapsed+g.s.voice_left
	check(gaps.size()==4 and gaps[0]>gaps[1] and gaps[1]>gaps[-1] and gaps[-1]<2.,"more urgent requests near zero without overlap "+str(gaps))
	check(g.s.elapsed-end>.38 and g.s.mode=="room","the last plea ends before expiry")
	g.advance(1./60.)
	check(g.s.mode=="breach" and speeches.back()==["tv","那我……吃你吧。","tv"],"the final threat replaces the reminder")
	g.advance(5.)
	check(speeches.size()==6 and g.s.mode=="receipt","no extra threat or reminder after expiry")
	g.retry()
	speeches.clear()
	g.advance(120.)
	check(speeches.is_empty() and not g.s.caption,"retry cancels all delayed TV lines")

func full_pockets()->void:
	_second_night()
	for tag:String in ["packet","thermos"]:
		g.interact(tag)
		g.interact("desk")
		g.choose("stow")
		g.dismiss()
	for item:String in ["driver","mop","smoke"]:g.take(item)
	g.advance(2.6)
	g.choose("turn")
	check(not g.s.stock.packet and not g.s.stock.thermos and g.s.toast_left<=0.,"nothing is cloned or signposted when stowed")
	for item:String in ["noodles","thermos"]:
		g.interact("desk")
		g.choose("take_"+item)
		check(g.s.items[item]==1,"retrieved the original "+item)
	g.use("table",1.)
	check(g.s.hand=="hot" and not g.s.items.noodles and g.s.items.hot==1,"can brew with three full pockets")
	check(g.s.toast_left<=0. and not "递" in g.s.caption,"brewing does not reveal the answer")
	g.interact("tv")
	check(g.has("fed_tv") and g.s.items.thermos==1 and g.s.items.smoke==1,"only the bowl is spent")
	g.advance(3.)
	check(g.s.ready and g.s.toast_left<=0.,"no new objective after supper")

func carry_dry_packet()->void:
	_second_night()
	g.interact("packet")
	g.interact("desk")
	g.choose("stow")
	g.dismiss()
	g.night(g.s.night+1,g.next_carry())
	check(g.s.night==3 and "noodles" in g.Belt.stowed(g.s),"unopened packets travel with the desk inventory")
	g.interact("desk")
	g.choose("take_noodles")
	check(g.s.hand=="noodles" and g.s.items.noodles==1 and g.has("collected_2"),"same packet came out")
	check(not g.has("collected_3") and not g.has("parcel_3"),"picking up stored food cannot collect the third-night gift")
