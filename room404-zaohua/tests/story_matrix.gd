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
		for flag:String in ["deposit","loan","rest","seen","warn","breakfast"]:g.mark(flag)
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
