extends RefCounted
## One lease owns all mutable facts. The stage only translates input and projects these facts.
signal sound(id:String,anchor:String)
signal line(actor:String,words:String,scope:String)
signal committed
signal settle
signal respawn
const Book := preload("res://scripts/story/almanac.gd")
const Belt := preload("res://scripts/lease/inventory.gd")
const Kit := preload("res://scripts/story/story_kit.gd")
const Room := preload("res://scripts/story/household.gd")
const Media := preload("res://scripts/story/receivers.gd")
const Supper := preload("res://scripts/story/supper.gd")
const Rest := preload("res://scripts/story/night_rest.gd")
const Door := preload("res://scripts/story/visitors.gd")
const Court := preload("res://scripts/story/contract.gd")
const Diary := preload("res://scripts/story/folio.gd")
const Sheet:=preload("res://scripts/story/voice_sheet.gd")
const Intro := preload("res://scripts/story/prologue.gd")
const FILE := "res://data/story_book.json"
const VISITS := "res://data/story_visits.json"
const KEEP := ["items","slots","selected","f","proof","friends","opened","vigilance","echoes","balance","deposit","log","seal"]
const FILM_SECONDS := [0.,15.,16.,15.,14.,15.,14.]
var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FILE))
var dialogs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(VISITS))
var sheet:=Sheet.new()
var medals:Array=book.medals
var s:Dictionary
var base:Dictionary
var history:Dictionary={"awards":[],"cases":[],"failures":[],"watched":false}
var checkpoint:Dictionary={}
var receipt:Dictionary={}
var revision:=0
var _holding:=""
var _held:=0.
var _scheduled:Array=[]
var _seen:=-1

func _init(template:Dictionary)->void:
	base=template.duplicate(true)
	home()

func home()->void:
	_cancel_all()
	s=base.duplicate(true)
	s.merge({"mode":"menu","story":true,"unfinished":"","cover":true,"list":[],"page":"","age":0.,"f":{},"event":"",
		"listening":0.,"dialogue":"","reply":"","label":"","body":"","cut":false,"queued":"","delay":0.,"panel":"menu",
		"cue":"","focus":"","flavor":"","paused":false,"tint":false,"active":"","title":"","elapsed":0.,
		"replay":false,"ask":"","radio_left":0.,"voice_left":0.,"toast":"","toast_left":0.,"medal":"","medal_left":0.,"circuits":{"light":true,"tv":true,"altar":false},
		"hand":"","options":base.options,"log":[],"proof":{},"vigilance":0,"show_list":false},true)
	Engine.time_scale=1.
	revision+=1

func _cancel_all()->void:
	receipt={}
	_scheduled.clear()
	_seen=-1
	_held=0.
	_holding=""

func start(with_intro:bool=true)->void:
	night(1)
	if with_intro:
		mode("intro")
		s.clock="23:16"
		s.balance=90240
		s.deposit=0
		s.toast=""
		Intro.tick(self,0.,0.)
	committed.emit()

func replay(id:int)->void:
	if s.mode!="menu":return
	# The lobby can preview the opening without occupying or erasing a lease.
	if id!=0 and id not in history.cases:return
	var current:=checkpoint
	night(1 if id==0 else 7)
	checkpoint=current
	s.replay=true
	s.toast=""
	if id==0:
		mode("intro")
		s.clock="23:16"
		s.balance=90240
		s.deposit=0
		Intro.tick(self,0.,0.)
	else:
		s.end_no=id
		s.ep=0
		s.full=id==3 and 3 in history.awards
		s.clock="07:00"
		if id==6:mark("shoe_end")
		Court.film(self)

func back_to_album()->void:
	home()
	show("dossier","","")

func skip()->void:
	if s.mode!="intro":return
	if s.replay:
		back_to_album()
		return
	history.watched=true
	s.balance=240
	s.deposit=90000
	s.clock="00:00"
	s.elapsed=0.
	s.mutter=0.
	s.caption=""
	s.voice_left=0.
	_scheduled.clear()
	s.intro_shot=""
	mode("room")
	respawn.emit()
	committed.emit()

func night(n:int,carry:Dictionary={})->void:
	home()
	s.merge({"night":n,"clock":"05:40" if n==7 else "00:00","mode":"room","panel":"play",
		"balance":240,"deposit":90000,"job_names":{},"jobs":Book.JOBS[n].duplicate(),
		"items":Belt.EMPTY.duplicate(),"item_names":Belt.NAMES.duplicate(),"slots":Belt.START.duplicate(),
		"cover":n<=3,"calendar":Book.leaf(book,"daily",n),"meter":2188,"vigilance":32,
		"weather":"雨夜" if n in [4,5] else ("大风" if n==6 else "无风无雨"),
		"event_index":0,"since":0.,"echoes":[],"channel":1,"radio":0,
		"exchange":[],"impression":"","reply_id":"","change_from":32,"tape_left":0.,
		"ad_left":0.,"ad_on_air":false,"supper_left":0.,"hunger_wait":0.,"hunger_line":0,"fringe_wait":0.,
		"station":"","program":"","off_hook":false,"ringing":0.,"dial":"",
		"busy":0.,"pending":"","duration":0.,"confirmed":[],"trial":0,"seal":0,"roll":0,"ep":0,
		"fifth":n==5,"anomaly":"stool" if n==5 else "","moved":false,"altar_last":false,
		"bricks":[] if n<4 or n==7 else (["brick1"] if n==4 else ["brick1","brick2","brick3"]),
		"notice":"NTC_FAKE" if n in [4,5,6] else "","notice_text":"三路全关" if n in [4,5,6] else "",
		"grid_limit":3 if n==1 else 2,"overload":0.,"incense":0 if n<=3 or n==6 else 3,
		"altar_level":0,"veil":false,"vent_open":false,"taped":false,"cut":false,
		"stock":{"thermos":true,"packet":false,"mop":true},"dirt":0,"bagged":false,"wiped":false,
		"stain":"floor" in Book.JOBS[n],"wet":"floor" in Book.JOBS[n],"curtain":false,"steam":"","steam_left":0.,
		"circuits":{"light":true,"altar":n>=4,"tv":n<=2},"turn":0,"picked":-1,"ready":false,
		"aid_time":0.,"mirror_fake":n==5,"show_tips":false,"spared":false,"ear":"","alarm":0.,
		"history_page":0,"taps":0,"adverted":false,"danger_tag":"","progress":0.,"pulse":0.,"mutter":0.,
		"has_floor":false,"torn":false,"tv_after":false,"warning":"","waiting":0.},true)
	s.item_names.tool="清障工具"
	for key:String in KEEP:
		if carry.has(key):
			var v:Variant=carry[key]
			s[key]=v.duplicate(true) if v is Array or v is Dictionary else v
	Kit.prepare(s,carry)
	s.broken=s.opened.duplicate()
	s.vent_open=has("vent")
	s.tape_heard=has("tape")
	Supper.provisions(s)
	s.stock.mop=s.items.mop==0
	checkpoint={"night":n,"carry":pack()}
	respawn.emit()
	sync()

func pack()->Dictionary:
	var transfer:Dictionary={}
	for k:String in KEEP:transfer[k]=s[k]
	return transfer.duplicate(true)

func begin_sleep()->void:
	_scheduled.clear()
	speak("","","stop")
	s.caption=""
	s.mutter=0.
	s.toast_left=0.
	s.medal_left=0.
	s.ringing=0.
	s.hiding=false
	mode("sleep")
	fx("lie_down","bed")

func next_carry()->Dictionary:
	var transfer:=pack()
	Belt.next_night(transfer,s.night+1)
	return transfer

func tomorrow()->void:
	if s.mode!="sleep" or s.age<Rest.FALL or s.unfinished or not Rest.complete(s):return
	night(s.night+1,next_carry())
	committed.emit()

func retry()->void:
	if not checkpoint.is_empty():night(checkpoint.night,checkpoint.carry)
	else:start()

func has(key:String)->bool:
	return s.f.get(key,false)==true

func mark(key:String)->void:
	s.f[key]=true

func bond(key:String)->void:
	if key not in s.friends:s.friends.append(key)

func proof(key:String,title:String,content:String)->void:
	if key in s.proof:return
	s.proof[key]=[title,content]
	fx("truth_pencil")
	if "milk" in s.proof and "drawing" in s.proof:award(11)

func award(num:int)->void:
	if num in history.awards:return
	history.awards.append(num)
	s.medal=medals[num-1].name
	s.medal_left=3.2
	if s.mode not in ["breach","receipt"]:fx("honor_stamp")
	committed.emit()

func tension(change:int)->void:
	s.vigilance=clampi(s.vigilance+change,0,100)

func fx(id:String,anchor:String="")->void:
	sound.emit(id,anchor)

func later(delay:float,id:String,anchor:String="",receiver:bool=false)->void:
	_scheduled.append([delay,id,anchor,receiver])

func cancel_receiver_cues()->void:
	# Playback owns these cues. Visitors can share a sound or a speaker with it.
	for i:int in range(_scheduled.size()-1,-1,-1):
		if _scheduled[i][3]:_scheduled.remove_at(i)

func hint(msg:String,seconds:float=4.2)->void:
	s.toast=msg
	s.toast_left=seconds

func speak(actor:String,words:String,scope:String="room")->void:
	var length:=sheet.duration(actor,words)
	if s.ask:length+=sheet.duration("tenant",s.ask)+Sheet.GAP
	s.voice_left=length
	if s.mode=="peek" and not s.reply and s.event in dialogs and length>0.:
		s.listening=length+.18
	if s.mode=="room" and scope=="phone" and s.page=="call" and length>0.:
		s.busy=length+Sheet.PHONE_LATENCY+.17
		s.duration=s.busy
	if s.mode=="film":s.end_duration=maxf(FILM_SECONDS[s.end_no] if s.ep==0 else 10.,length+1.2)
	line.emit(actor,words,scope)
	s.ask=""

func note(who:String,text:String,actor:String="",seconds:float=5.)->void:
	s.speaker=who
	s.caption=text
	s.mutter=seconds
	if actor:
		speak(actor,text)
		s.mutter=maxf(s.mutter,s.voice_left+.36)

func mode(next:String)->void:
	cancel_hold()
	s.mode=next
	s.age=0.
	clear()
	sync()

func clear()->void:
	cancel_receiver_cues()
	s.page=""
	s.ask=""
	s.list=[]
	s.label=""
	s.title=""
	s.body=""
	s.focus=""
	s.flavor=""
	s.cue=""
	s.active=""
	s.duration=0.
	s.busy=0.
	s.pending=""
	s.off_hook=false
	s.broadcast_finished=false
	s.tape_left=0.
	s.radio_left=0.
	s.show_list=false
	revision+=1

func show(id:String,title:String,body:String,rows:Array=[],tag:String="")->void:
	cancel_hold()
	s.page=id
	s.title=title
	s.body=body
	s.list=rows
	s.label=tag
	revision+=1

func read_note(title:String,text:String,tag:String="收据夹",back:String="close")->void:
	show("read",title,text,[[back,"收好" if back=="close" else "翻回上页"]],tag)

func dismiss()->void:
	if s.off_hook:fx("hang","phone")
	if s.page in ["radio","phone","tv","call","operator","read","message"] and not (s.page=="tv" and s.event=="drama"):
		speak("","","stop")
	if s.page=="radio":s.radio=0
	if s.tape_left>0.:fx("tape_end","radio")
	clear()

func exploring()->bool:
	return s.mode=="room" and not s.page and not s.paused and s.delay<=0.

func close()->void:
	if s.replay:
		back_to_album()
	elif s.mode=="peek":
		Door.leave(self)
	elif s.mode=="room" and s.page:
		dismiss()
	elif s.mode=="menu":clear()
	else:pause()

func pause()->void:
	if s.mode in ["menu","breach","receipt","shoes","sleep"]:return
	cancel_hold()
	s.paused=not s.paused
	revision+=1

func option(id:String)->int:
	for i:int in s.list.size():
		var row:Array=s.list[i]
		if row[0]==id and (row.size()<4 or row[3]):return i
	return -1

func choose(id:String)->void:
	if s.paused or s.delay>0. or s.mode in ["sleep","breach","receipt"]:return
	if s.mode=="intro":
		if id=="skip":skip()
		return
	var index:=option(id)
	if index<0:return
	if id=="close":
		dismiss()
	elif s.mode=="peek":
		Door.choose(self,id,index)
	elif s.mode in ["table","audit","roll","film","shoes"]:
		Court.choose(self,id)
	elif s.page in ["book","papers","history","journal","awards","read"] and Diary.handles(id):
		Diary.act(self,id)
	elif s.page in ["radio","phone","tv","call","operator","message"]:
		Media.act(self,id)
	else:
		Room.act(self,id)
	sync()

func journal(id:String)->void:
	if not exploring() or not Diary.handles(id):return
	fx("journal_flip")
	Diary.act(self,id)

func interact(tag:String)->void:
	if not exploring():return
	Room.interact(self,tag)
	sync()

func select(index:int)->void:
	if not exploring() or s.hiding:return
	cancel_hold()
	if Belt.select(s,index):
		s.hand=Belt.hand(s)
		fx("belt_select")

func take(name:String,count:int=1)->void:
	var slot:=-1
	if s.slots.find("",1)<0 and name in ["noodles","thermos"] and not Belt.has(s,name):
		var other:="noodles" if name=="thermos" else "thermos"
		slot=s.selected if s.selected!=0 else 3
		if s.slots[slot]==other:slot=slot%3+1
	var swap:=Belt.take(s,name,count,slot)
	s.hand=Belt.hand(s)
	if swap:hint(s.item_names[swap]+"留在了书桌上。",1.8)
	fx(Room.PICKUP.get(name,"desk_setdown"))
	if name in s.stock:s.stock[name]=false
	if name=="noodles" and count>0 and s.stock.packet:
		s.stock.packet=false
		mark("collected_"+str(s.night))

func cancel_hold()->void:
	_held=0.
	_holding=""
	if s:s.hold=0.

func use(tag:String,dt:float)->void:
	if not exploring() or s.hiding:return
	var item:String=Belt.hand(s)
	if _holding!=tag+item:
		cancel_hold()
		_holding=tag+item
	var length:=Room.duration(s,tag)
	if _held==0. and length>0.:fx("fog_glass" if item=="thermos" and tag in ["mirror","window"] else Room.foley(item),tag)
	_held+=dt
	s.hold=clampf(_held/maxf(length,.001),0.,1.)
	if _held+.00001<length:return
	cancel_hold()
	Room.apply(self,tag)
	sync()

func done(task:String)->void:
	if task in s.jobs and task not in s.done:
		s.done.append(task)

func finish_event()->void:
	if not s.event:return
	s.event=""
	s.event_index+=1
	s.since=0.
	s.visitor={}
	s.ghosts.erase("bed")
	s.ghosts.erase("tv")
	s.trash=""
	s.monitor=false
	s.defense=""
	s.visit_time=0.
	s.ringing=0.
	s.reply=""
	s.dialogue=""
	s.hiding=false
	speak("","","stop")
	mode("room")

func _schedule(dt:float)->void:
	if s.night==7:return
	var entries:Array=Book.EVENTS[s.night]
	if s.event or s.page or s.hiding:return
	if s.event_index>=entries.size():
		# Kept as a migration marker only. Rest is never gated by this flag.
		s.ready=true
		return
	var row:Array=entries[s.event_index]
	# Household noise can bring a neighbour sooner. A quiet room gets
	# precisely the same visits, including a second knock after a refusal.
	s.since+=dt
	var pause_time:=2.5 if s.done.size()>=row[2] else 21.
	if s.since<pause_time or s.voice_left>.02:return
	s.clock=row[1]
	s.event=row[0]
	s.since=0.
	s.alarm=0.
	if s.event=="drama":
		Supper.start(self)
	elif s.event=="sun":
		s.ghosts.bed="real"
		fx("bed_warning","bed")
		note("床底","咳了两声。红白纸盒从床底伸出来。")
	else:
		Door.arrive(self)
	if s.night in [5,6] and s.clock>="02:00":
		s.tv_after=true
		if s.circuits.tv:s.channel=4
		fx("tube_snap","tv")
	sync()

func fail(title:String,reason:String,words:String,taboo:bool=false)->void:
	if s.mode in ["breach","receipt"]:return
	s.cut=taboo
	s.mode="breach"
	s.delay=0.
	s.age=0.
	s.vigilance=100
	s.paused=false
	cancel_hold()
	speak("","","stop")
	_scheduled.clear()
	var first:bool=20 not in history.awards
	var gets:=taboo or title=="带水试电"
	receipt={"title":title,"night_tag":"第%s夜 · 租赁终止"%("一二三四五六七"[s.night-1]),
		"breach_rule":reason,"epitaph":words,"cam_prefix":"监控中断","seal_text":"违约","is_good_ending":false,
		"achievement_name":medals[19].name if gets and first else "违约已归档　·　"+s.clock}
	if title not in history.failures:history.failures.append(title)
	receipt.retry_text="重试本夜"
	if gets:award(20)
	if s.unfinished:
		receipt.record_label="死因"
		receipt.achievement_name="破门入室　·　"+s.clock
	elif not (gets and first):receipt.record_label="归档"
	fx("breach_crack")
	match title:
		"住户代签":
			if s.event=="liu":speak("liu","刚才递笔给你的是谁？！","door")
		"门禁失守":
			if s.event=="nurse":speak("nurse","轮到你值夜了。","door")
		"终身入职":speak("liu","正式工，不用下班了。","door")
		"门房代答已收":speak("tenant","到。","door")
		Supper.SKIP:speak("tv",Supper.REBUKE,"tv")
		Supper.LATE:speak("tv",Supper.HUNGRY,"tv")
	revision+=1
	if not (gets and first):committed.emit()

func sync()->void:
	s.panel={"room":"play","menu":"menu","intro":"intro","sleep":"sleep","peek":"peek","table":"play",
		"audit":"boss","roll":"boss","shoes":"play","film":"finale","receipt":"ending"}.get(s.mode,s.panel)
	s.overlay="pause" if s.paused else ("phone" if s.off_hook else s.page)
	s.hand=Belt.hand(s)
	s.mood="blackout" if not s.circuits.light else ("eerie" if s.vigilance>=70 else "cozy")
	s.void_audio=s.vigilance>=70 or s.mode in ["breach","receipt","shoes"]
	s.remaining=s.visit_time if s.mode=="peek" and not s.reply else 0.
	s.phase=0
	s.noise=s.channel==4 and s.night>=4
	s.alert=s.vigilance*.01
	if s.mode=="intro":s.void_audio=false
	if s.mode=="peek" and s.listening>0.:s.remaining=0.
	if s.radio_left>0.:s.overlay="radio"

func advance(dt:float,mark_id:String="",moving:bool=false)->void:
	if s.paused or dt<=0. or s.mode=="menu":return
	var prev:float=s.age
	s.age+=dt
	s.elapsed+=dt
	s.medal_left=maxf(0.,s.medal_left-dt)
	s.toast_left=maxf(0.,s.toast_left-dt)
	s.mutter=maxf(0.,s.mutter-dt)
	s.voice_left=maxf(0.,s.voice_left-dt)
	if s.mutter<=0.:s.caption=""
	s.steam_left=maxf(0.,s.steam_left-dt)
	if s.steam_left==0.:s.steam=""
	for pulse:Array in _scheduled.duplicate():
		pulse[0]-=dt
		if pulse[0]<=0.:
			fx(pulse[1],pulse[2])
			_scheduled.erase(pulse)
	if s.mode in ["room","peek"]:Media.listen(self,dt)
	if s.mode=="room" and s.night==2:
		Supper.tick(self,dt)
		if s.mode=="breach":
			sync()
			return
	if s.delay>0.:
		Door.wait_for(self,dt,moving)
		sync()
		return
	match s.mode:
		"intro":Intro.tick(self,prev,s.age)
		"room":
			Media.tick(self,dt,mark_id)
			if s.mode=="room":
				if s.visitor:Door.tick(self,dt)
				else:_schedule(dt)
		"peek":Door.tick(self,dt)
		"table","audit","roll","film","shoes":Court.tick(self,prev,dt)
		"sleep":Rest.tick(self)
		"breach":
			if s.age>=.6:
				settle.emit()
				mode("receipt")
				s.ending_id="breach"
		"receipt":
			if prev<1.045 and s.age>=1.045:fx("forfeit_stamp")
	sync()
