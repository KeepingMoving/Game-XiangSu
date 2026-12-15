extends Node
## Authoritative simulation. Room, HUD and audio never decide the outcome of a night.
signal effect(kind: String, value: Variant)
signal panel_changed(id: String)
const INCIDENT_CUT := .40
const INCIDENT_BLACK := .56
const ACTIONS_AT := 1.08
const Director := preload("res://scripts/threat_director.gd")
const Door := preload("res://scripts/peephole_dialog.gd")
const Sleep := preload("res://scripts/bed_sleep_validator.gd")
const Belt:=preload("res://scripts/lease/inventory.gd")
const Labor:=preload("res://scripts/lease/housework.gd")
const Broadcast:=preload("res://scripts/lease/appliances.gd")
const SHOTS := [
	["rent",3.65,"月租三百。免首月，再倒贴一千元看房补贴。","room"],
	["offer",4.0,"第七晚交房。周日清早六点五十五，退还押金。","landlady"],
	["promise",3.3,"她把备用钥匙也给了我。","promise"],
	["",4.3,"门一响，先看猫眼。隔门多问两句，再决定怎么回。","door"],
	["",5.0,"拿桌上的暖水瓶，给电视柜上的面倒热水。端到镜前，玻璃就起雾。","supper"],
	["",4.6,"书桌上能换东西，手账里夹着每天的杂活单。","desk"],
	["vip",3.6,"电视三台能看楼道。可二台住着个爱追剧的。","tv"],
	["",4.7,"明晚起最多同时开两路电。关了主灯，有些字才看得见。","breaker"],
	["",4.2,"忙完了就睡。先扣好门链，再看一眼屋里有没有多出东西。","bed"],
	["realize",3.4,"一间单人房，门口怎么有五双拖鞋？","shoes"]
]
var s: Dictionary = {}
var director: Director = Director.new()
var script_book:=preload("res://room404/audio/lines.gd").new()
var lines:Dictionary
var door:=Door.new(self)
var labor:=Labor.new(self)
var appliances:=Broadcast.new(self)
var _awards:Array=[]
var _murmur:=0.
var _return_to:=""
var _paused:=""
var _alarm:=false
var _last_beat: int = -1
var _gold: float = 0
var _caption_end: float = 0
var _hint_end: float = 0
var _seen_tv: bool = false
var _fed_tv: bool = false
var _safe_tv: float = 0
var _safe_mirror: float = 0
var _shot: int = 0
var _shot_time: float = 0
var _review: bool = false
var _tension: float = 0

func _ready() -> void:
	lines=script_book.entries
	call_deferred("initialize")

func initialize() -> void:
	if not s.is_empty():
		return
	PowerGridManager.tripped.connect(_tripped)
	PowerGridManager.changed.connect(_switched)
	PowerGridManager.restored.connect(_blessed)
	PowerGridManager.corruption_changed.connect(_corruption)
	RuleNotebook.discovered.connect(_learned)
	RuleNotebook.roll.earned.connect(_earned)
	home()

func _blank() -> Dictionary:
	return {
		"ending_id":"","ending_time":"","ending_first":false,"taboo_index":-1,"taboo_elapsed":0.,
		"responding":false,"vigilance":0,"verified_calls":[],"snow_exposure":0.,"bedside_list":false,
		"panel":"menu","overlay":"","elapsed":0.0,"night":1,"clock":"00:00",
		"locked":true,"hiding":false,"hide_time":0.0,"prompt":"","objective":"",
		"visitor":{},"visit_time":0.0,"asked":false,"monitor":false,"visited":false,"defense":"","handled":0,
		"ghosts":{},"ghost_time":{},"builds":{},"trash":"","anomaly":"","notice":"","notice_text":"",
		"phase":0,"boss":{},"bricks":[],"broken":[],"friends":[],"items":RuleNotebook.EMPTY.duplicate(),
		"calendar":"","flipped":false,"power_rule":"","spoken_rule":"","override_rule":"","proposed_rule":"",
		"meter":0,"weather":"","repair":false,"ate":false,"forgiven":false,
		"hint":"","speaker":"","caption":"","bearing":0.0,"hazard":"","receipt":0,"betrayal":false,
		"intro_shot":"","intro_t":0.0,"eyelids":0.0,"tv_done":false,"mirror_done":false,
		"walnut":false,"walnut_time":0.0,"mood":"cozy","ready":false,"fail_clock":"","behind":false,
		"death_tag":"","frost":0.0,"grace":0.0,"sleep_checked":false,"checkpoint":false,
		"slots":Belt.START.duplicate(),"selected":0,"item_names":Belt.NAMES,"run_truths":[],"opened":[],
		"report":false,"hostile":false,"bed_gift":false,"tape_saved":false,"tv_peace":false,"tv_shot":false,
		"giving":false,"reading_meter":false,"taped":false,"last_ask":-1,"asked_ids":[],"monitored":false,
		"ad_on_air":false,"news":"","radio_news":"","advert":false,"tape_heard":false,"call_guest":0,
		"alibi":false,"bad_tip":"","chalk":"","neighbor_note":"","actual_notice":"","fines":0,"alarm":false,
		"jobs":[],"job_names":Director.LIST,"done":[],"labors":[],"corrupt_ids":[2,5],"bed_fake":false,
		"bagged":false,"dirt":0,"wet":false,"stain":false,"accident":false,"hand_action":"","hold":0.,
		"hand":"","verb":"","note_flash":0.,"stamp_time":0.,"stamp_text":"","end_no":0,"end_time":0.,
		"end_duration":0.,"solo":false,"damage_taken":false,"alert":0.,"direction":"","note_id":"",
		"grade":"","offer_tip":"","feed_age":0.,"actor":"","stage_title":"","peeked":false,"look":""
	}

func home() -> void:
	_awards.clear()
	s = _blank()
	_clear_night()
	PowerGridManager.reset(1)
	_panel("menu")
	sync()

func _panel(id: String) -> void:
	s.panel = id
	labor.cancel()
	s.overlay = ""
	s.elapsed = 0.0
	s.prompt = ""
	s.caption = ""
	s.speaker = ""
	_caption_end = 0
	s.eyelids = 0.0
	panel_changed.emit(id)

func hint(text: String, seconds: float = 3.5) -> void:
	s.hint = text
	_hint_end = seconds

func voice(key: String) -> void:
	if not lines.has(key):
		return
	var line: Array = lines[key]
	s.speaker = {"tenant":"我","landlady":"房东","mirror":"老周","bed":"老哥","altar":"关二爷","tv":"卡顿姐","aunt":"王阿姨","guard":"夜巡","elder":"陈大爷"}.get(line[0],"")
	s.caption = line[1]
	_caption_end = maxf(2.6,String(line[1]).length()*0.21)
	effect.emit("voice",key)

func say(text: String, who: String="") -> void:
	s.caption = text
	s.speaker = who
	_caption_end = clampf(text.length()*0.16,2.5,6.0)
	var key:="" if s.overlay=="phone" else script_book.story(who,text)
	if key:
		_caption_end=maxf(_caption_end,script_book.duration(key)+.16)
		effect.emit("voice",key)

func guest_line(number:int,text:String,question:String="",closing:bool=false)->void:
	var answer:=script_book.reply(number,text)
	if not answer:return
	var ask:=script_book.find("tenant",question) if question and not RuleNotebook.options.quick else ""
	if closing:_caption_end=maxf(_caption_end,script_book.duration(answer)+.18)
	effect.emit("interview",[ask,answer,closing])

func cue(id: String) -> void:
	effect.emit("sfx",id)

func _clear_night()->void:
	_gold=0.
	_tension=0.
	_last_beat=-1
	_seen_tv=false
	_fed_tv=false
	_safe_tv=0.
	_safe_mirror=0.
	_alarm=false
	_murmur=0.
	_return_to=""
	_paused=""
	appliances.reset()
	labor.reset()

func learn(id:String)->void:
	if not id: return
	if id not in s.run_truths: s.run_truths.append(id)
	RuleNotebook.learn(id)

func _learned(id:String)->void:
	cue("truth_pencil")
	s.note_id=id
	s.note_flash=1.

func _earned(record:Dictionary)->void:
	_awards.append(record.title)

func tick_stamps(dt:float)->void:
	s.stamp_time=maxf(0.,s.stamp_time-dt)
	if s.stamp_time<=0. and not _awards.is_empty():
		s.stamp_text=_awards.pop_front()
		s.stamp_time=2.2
		cue("honor_stamp")

func suspense(sound:String)->void:
	_tension=2.05
	cue(sound)

func take(item:String,amount:int=1)->void: labor.take(item,amount)

func complete(key:String)->void:
	if director.complete(s,key):
		cue("job_mark")
		s.ready=director.ready(s)
		if s.ready and not _alarm:
			_alarm=true
			s.alarm=true
			cue("ready_yawn")
			s.hand_action="yawn"
			effect.emit("alarm",null)

func _corruption(on:bool)->void:
	if on:
		cue("altar_fault")
		effect.emit("shake",.13)

func _blessed()->void:
	_gold=2.4
	complete("altar")
	befriend("altar")
	cue("altar_restored")
	voice("restored")
	if s.defense=="altar": door.clear()

func gold_flash() -> void:
	_gold = 1.8

func _switched() -> void:
	if not s.get("panel","") in ["play","peek","boss"]:return
	appliances.power_changed()
	cue("grid_toggle")
	if PowerGridManager.overload > 0.0:
		cue("grid_overload")

func _tripped() -> void:
	if s.panel=="boss":
		PowerGridManager.toggle("light")
		effect.emit("surcharge",null)
	else:
		lose("12","breaker")

func befriend(friend: String) -> void:
	if friend not in s.friends:
		s.friends.append(friend)
		if friendship()==5: RuleNotebook.award(14)

func friendship()->int:
	var total:=0
	for name_tag:String in Belt.CREW:
		if name_tag in s.friends: total+=1
	return total

func start_intro(review: bool) -> void:
	_review = review
	_shot = -1
	_panel("intro")
	_next_shot()

func _next_shot() -> void:
	_shot += 1
	if _shot>=SHOTS.size():
		_finish_intro()
		return
	_shot_time = 0
	var shot: Array = SHOTS[_shot]
	s.intro_index=_shot
	s.intro_count=SHOTS.size()
	s.intro_shot = shot[3]
	s.intro_t = 0.
	effect.emit("shot",shot[3])
	s.ghosts = {"tv":"real"} if shot[3]=="tv" else {}
	s.caption = ""
	s.speaker = ""
	hint(shot[2],shot[1])
	if shot[0]!="":
		voice(shot[0])
	else:
		cue("knock_normal" if shot[3]=="door" else "journal_flip")
		effect.emit("voice","st_"+str(shot[3]))

func _finish_intro() -> void:
	RuleNotebook.watched = true
	RuleNotebook.save()
	if _review: home()
	else: new_run()

func new_run() -> void:
	_awards.clear()
	s = _blank()
	RuleNotebook.roll.count("perfect_chore_streak",true)
	RuleNotebook.checkpoint = {}
	RuleNotebook.save()
	begin_night(1)

func begin_night(n:int)->void:
	var bag:=Belt.pack(s)
	if n!=1: Belt.next_night(bag,n)
	_enter_night(n,bag,false)

func _enter_night(n:int,bag:Dictionary,resuming:bool)->void:
	s=_blank()
	if n!=1: s.merge(bag,true)
	s.night=n
	_clear_night()
	director.plan(s)
	PowerGridManager.reset(n)
	if n==7:
		s.solo=friendship() in [1,2] and not s.hostile
		if not resuming:save_callbacks()
	_panel("play")
	effect.emit("spawn",n)
	sync()

## Only a checkpoint inside the flat includes the (possibly empty) phone
## ledger. Crossing the door commits the original corridor-only payload.
func save_callbacks()->void:
	if s.night!=7 or s.verified_calls.size()>=8 or s.ending_id:return
	var waiting:=Belt.pack(s)
	waiting.verified_calls=s.verified_calls.duplicate()
	RuleNotebook.checkpoint=waiting
	RuleNotebook.save()

func _continue_seventh(force_corridor:bool)->void:
	var cp:=RuleNotebook.checkpoint
	if cp.is_empty():
		new_run()
		return
	_enter_night(7,cp.duplicate(true),true)
	if force_corridor or not cp.has("verified_calls"):open_door()

func retry_boss()->void:
	_continue_seventh(true)

func open_door()->void:
	if s.panel!="play": return
	if s.night!=7:
		door.open()
		return
	# Gear can be retrieved from the desk just before breaching the corridor.
	var bag:=Belt.pack(s)
	if bag!=RuleNotebook.checkpoint:
		RuleNotebook.checkpoint=bag
		RuleNotebook.save()
	effect.emit("shake",.48)
	if s.report:
		finale(3)
		cue("door_kick_boom")
		return
	if friendship()==0 or friendship()<3 and s.hostile:
		betray()
		cue("door_kick_boom")
		return
	s.phase=1
	s.selected=0
	s.hand="tool"
	_panel("boss")
	effect.emit("arena",null)
	say("想拿我一千块？挑出一条毛病扣一百！","王大妈")

func knock(wave:Dictionary)->void: door.knock(wave)
func answer(id:String)->void: door.answer(id)

func buildup(tag: String) -> void:
	if s.builds.has(tag) or s.ghosts.has(tag) or tag in s.broken:
		return
	if tag=="mirror":
		if s.mirror_done: return
		s.mirror_done = true
	s.builds[tag] = 2.05
	_tension = 2.05
	cue({"bed":"bed_warning","tv":"tv_shiver","mirror":"mirror_warning"}[tag])

func reveal(tag: String) -> void:
	s.builds.erase(tag)
	var fake: bool = (tag=="bed" and (s.meter%2!=0 or s.bed_fake)) or (tag=="mirror" and director.mirror_fake)
	s.ghosts[tag] = "fake" if fake else "real"
	s.ghost_time[tag] = DeviceAdapter.deadline(float(RuleNotebook.ghosts[tag].timeout))
	match tag:
		"tv":
			_seen_tv=false
			_fed_tv=PowerGridManager.circuits.tv
			_safe_tv=0.
			cue("tv_occupant")
			voice("shy")
		"bed":
			cue("bed_token" if fake else "bed_cough")
		"mirror":
			cue("mirror_empty" if fake else "mirror_meal")

func _resolve(tag: String, friendly: bool, thank:bool=true) -> void:
	s.ghosts.erase(tag)
	s.ghost_time.erase(tag)
	effect.emit("depart",tag)
	if friendly:
		befriend(tag)
		if tag=="bed":
			take("smoke")
			s.bed_gift=true
			voice("gift")
		elif tag=="mirror" and thank:
			voice("noodles")

	else:
		s.broken.append(tag)

func _ghost_tick(dt: float, looking: String) -> void:
	for key: String in s.builds.keys():
		s.builds[key] -= dt
		if s.builds[key]<=0:
			reveal(key)
	for key: String in s.ghosts.keys():
		var fake: bool = s.ghosts[key]=="fake"
		if key=="tv":
			var viewing:bool=looking=="tv" and PowerGridManager.circuits.tv
			_seen_tv = _seen_tv or viewing
			_safe_tv = 0.0 if viewing else _safe_tv+dt
			if _safe_tv>=3.0 or PowerGridManager.tv_off >=3:
				var attentive:bool=_seen_tv or (_fed_tv and PowerGridManager.tv_off>=3.)
				if attentive and s.ghost_time[key]>=DeviceAdapter.deadline(8.):s.tv_peace=true
				_resolve(key,true)
				continue
			if looking!="tv" or not PowerGridManager.circuits.tv: continue
		if key=="mirror" and not fake:
			# Both reflections must count down alike. Look at the bowl to tell them apart.
			# Missing Zhou costs this chance at trust, never a fabricated death.
			_safe_mirror+=dt
			s.ghost_time[key]-=dt
			if _safe_mirror>=3. and looking!="mirror" and s.panel=="play" and not s.overlay:
				_resolve(key,true)
			elif s.ghost_time[key]<=0:
				s.ghosts.erase(key)
				s.ghost_time.erase(key)
				effect.emit("depart",key)
				say("你这么看着我，面都泡胀了。","周明")
			continue
		s.ghost_time[key] -= dt
		if s.ghost_time[key]<=0:
			lose({"tv":"G01","bed":"G03","mirror":"08"}[key],key)
			return

func _read_calendar() -> void:
	var index: int = mini(5,s.night-1)
	var page: Dictionary = RuleNotebook.calendar[index]
	var front: String = page.front
	complete("calendar")
	if index==4:
		front = "周五 · 旧楼检修\n"+("宜：修缮电路" if s.repair else "忌：装修动土")+"\n忌：替人签字"
	elif s.repair:
		front += "\n宜：修缮电路"
	s.calendar = front
	if s.flipped:
		s.calendar = page.high if s.friends.size()>=maxi(1,index-1) else page.low
		learn(page.truth)
	cue("calendar_flip")

func prompt(tag:String)->String: return labor.prompt(tag)

func interact(tag:String)->void:
	if s.overlay or s.panel not in ["play","boss"]: return
	labor.interact(tag)

func lie_down()->void:
	_panel("sleep")
	cue("lie_down")
	s.sleep_checked=false
	_last_beat=-1

func fire(tag:String)->void:
	if s.panel=="boss":
		if tag=="tv": s.tv_shot=true
		effect.emit("boss_fire",tag)
		return
	if s.panel!="play" or s.hiding or s.overlay: return
	if s.trash=="pink" or s.defense=="still":
		lose("13","door")
		return
	if tag in ["","floor","ceiling"]: return
	if tag=="tv": s.tv_shot=true
	if labor.smash(tag): pass
	elif tag=="altar":
		s.hostile=true
		lose("03","altar")
		return
	elif s.ghosts.has(tag):
		if s.ghosts[tag]=="real":
			s.hostile=true
			lose({"tv":"02","mirror":"04","bed":"05"}[tag],tag)
			return
		_resolve(tag,false)
	elif tag not in s.broken:
		s.broken.append(tag)
		effect.emit("smash",tag)
		lose("00",tag)
		return
	else: return
	effect.emit("smash",tag)

## Capture is synchronous. No panel change, damage hint or sound may precede it.
func trigger_ending(ending_id:String,in_game_time:String="",taboo_index:int=-1)->bool:
	if not EndingDatabase.ENDINGS.has(ending_id) or s.ending_id:return false
	if s.panel in ["fail","win","death","betrayal","finale"]:return false
	if taboo_index!=-1 and (s.panel!="peek" or not s.responding or taboo_index not in range(3)):return false
	s.ending_id=ending_id
	s.ending_time=EndingDatabase.time_for(ending_id,in_game_time)
	s.taboo_index=taboo_index
	s.taboo_elapsed=0.
	s.vigilance=100
	effect.emit("freeze_frame",s.panel)
	_awards.clear()
	s.stamp_time=0.
	if s.night<7:RuleNotebook.roll.count("perfect_chore_streak",true)
	s.ending_first=RuleNotebook.file_case(ending_id)
	s.hiding=false
	if taboo_index>=0:
		effect.emit("interrupt",null)
	else:
		_panel("ending")
		match ending_id:
			"ending_tv_channel4":cue("signal_drop")
			"ending_landlady_assimilate":cue("paper_tick")
			"ending_chore_neglect":cue("door_chain")
	sync()
	return true

func _interrupt(dt:float)->void:
	var previous:float=s.taboo_elapsed
	s.taboo_elapsed+=dt
	if previous<INCIDENT_CUT and s.taboo_elapsed>=INCIDENT_CUT:
		cue("signal_drop")
		cue("breach_crack")
	if s.taboo_elapsed>=INCIDENT_BLACK:
		_panel("ending")
		s.elapsed=s.taboo_elapsed-INCIDENT_BLACK

func lose(code: String, tag: String) -> void:
	if s.ending_id or s.panel in ["death","fail","win","betrayal","finale"]: return
	effect.emit("freeze_frame",s.panel)
	if s.night<7:
		RuleNotebook.roll.count("perfect_chore_streak",true)
		if s.tv_peace and not s.tv_shot: RuleNotebook.award(12)
	s.receipt = RuleNotebook.record(code)
	s.death_tag = tag
	s.fail_clock = "03:33" if s.panel=="sleep" else s.clock
	s.hiding = false
	_panel("death")
	effect.emit("shake",0.38)
	effect.emit("breach",[code,tag])
	if code=="12": say("线路事故，医药费从押金里扣。" if s.accident else "阶梯电价账单   ¥9,800","物业")
	elif code=="16": voice("deposit")
	elif tag=="door" and not s.visitor.is_empty():
		if s.visitor.id==6:cue("guard_board")
		else:effect.emit("voice","st_close"+str(s.visitor.id))
	else:
		var failure:={"tv":"tv","bed":"bed","altar":"altar","strip":"strip","mirror":"mirror","door":"door"}
		effect.emit("voice","st_fail_"+str(failure.get(tag,"object")))

func betray()->void:
	s.phase=0
	if s.tv_peace and not s.tv_shot:RuleNotebook.award(12)
	s.end_no=5
	s.receipt=RuleNotebook.record("16",true)
	s.betrayal=true
	s.fail_clock="06:55"
	RuleNotebook.checkpoint={}
	RuleNotebook.finish(5)
	_panel("betrayal")
	say("这是你这六天的表现，我们已经整理成幻灯片了。","404 室友群")

func shatter_contract()->void:
	if not s.damage_taken: RuleNotebook.award(16)
	s.end_no=2 if s.solo else 1
	_panel("escape")
	say("押金奖金放桌上了，老娘跳广场舞去了！","王大妈")

func finale(number:int)->void:
	if number==5:
		betray()
		return
	s.end_no=number
	s.phase=0
	s.end_time=0.
	s.end_duration=[0.,10.,10.,12.,11.,15.,13.][number]
	if s.tv_peace and not s.tv_shot: RuleNotebook.award(12)
	RuleNotebook.checkpoint={}
	RuleNotebook.finish(number)
	_panel("finale")
	if number==1:cue("cash_ding")
	if number==1: voice("relief")
	elif number==3: say("我们是联合检查组，先量一下您楼上那个水箱。","街道办")
	elif number==4: say("钥匙拿来。欠的工资，先从拖地开始抵吧。","我")
	elif number==2: say("三百押金，一千补贴。出门右转，楼梯间。","我")

func win()->void:
	if s.ending_id:return
	effect.emit("freeze_frame",s.panel)
	_panel("win")
	cue("paper_flip")

func _perfect()->void:
	var clean:bool=not (s.accident or s.stain or s.bagged or s.forgiven)
	RuleNotebook.count("perfect_chore_streak",not clean)
	if s.tape_saved and s.taped and s.get("tape_honest",true): RuleNotebook.award(9)
	if s.bad_tip and not s.forgiven and not Sleep.matches(s.bad_tip,PowerGridManager.circuits): RuleNotebook.award(10)

func _sleep_tick() -> void:
	var beat: int = mini(2,int(s.elapsed/.76))
	if beat!=_last_beat:
		_last_beat = beat
		effect.emit("beat",beat)
	s.eyelids = smoothstep(0.,2.5,s.elapsed)
	if s.elapsed >= 1.9 and not s.sleep_checked:
		s.sleep_checked = true
		var failure: String = Sleep.check(s,PowerGridManager)
		if failure:
			lose(failure,"bed")
			return
	if s.elapsed>=2.5:
		_perfect()
		_panel("morning")
		s.clock = "07:00"
		cue("morning_alarm")
		if s.forgiven: say("幸亏吃了王阿姨的热饺子，顶住了阴气！")

func frozen() -> bool:
	return s.overlay in ["settings","pause","archive"] or s.panel in ["fail","menu","win"]

func advance(dt: float, looking: String="", moving: bool=false) -> void:
	if frozen(): return
	if s.ending_id:
		if s.panel=="peek":_interrupt(dt)
		else:s.elapsed+=dt
		return
	s.elapsed += dt
	tick_stamps(dt)
	s.note_flash=maxf(0.,s.note_flash-dt)
	_hint_end -= dt
	_caption_end -= dt
	if _hint_end<=0:
		s.hint = ""
	if _caption_end<=0:
		s.caption = ""
		s.speaker = ""
	_gold = maxf(0.,_gold-dt)
	_tension = maxf(0.,_tension-dt)
	match s.panel:
		"intro":
			_shot_time += dt
			s.intro_t = minf(1.,_shot_time/float(SHOTS[_shot][1]))
			if s.intro_t>=1: _next_shot()
		"play","peek":
			if s.night!=7: _night_tick(dt,looking,moving)
			elif s.overlay=="phone":appliances.verify_call(dt)
		"checkout":
			if s.elapsed>=2.15:trigger_ending("ending_true_checkout","06:00")
		"boss": PowerGridManager.tick(dt)
		"sleep": _sleep_tick()
		"escape":
			if s.elapsed>=2.5: finale(s.end_no)
		"finale":
			s.end_time=s.elapsed
			if s.elapsed>=s.end_duration: win()
		"death":
			if s.elapsed>=2.:
				if s.night<7:
					s.items=Belt.EMPTY.duplicate()
					s.slots=Belt.START.duplicate()
					s.friends=[]
					s.selected=0
				_panel("fail")
		"morning":
			if s.elapsed>=3.0: begin_night(s.night+1)
		"betrayal":
			if s.elapsed>=15:
				effect.emit("freeze_frame",s.panel)
				_panel("fail")
			elif s.elapsed>=11 and s.elapsed-dt<11:
				voice("deposit")
				effect.emit("shake",.6)
			elif s.elapsed>=6 and s.elapsed-dt<6:
				say("干得漂亮！一人一张举报费。至于你小子……","王大妈")
			elif s.elapsed>=3 and s.elapsed-dt<3:
				say("人在这儿！激光笔指的地方！","老周")
				cue("vip_popup")
	sync()

func _night_tick(dt:float,looking:String,moving:bool)->void:
	var step:=dt*DeviceAdapter.reading(s.panel,s.overlay)
	PowerGridManager.tick(step)
	if s.panel=="death": return
	var pressure:=step*(1.5 if PowerGridManager.level==2 else 1.)
	door.tick(dt*(1.5 if PowerGridManager.level==2 else 1.) if s.panel=="peek" else pressure,moving)
	if s.panel=="death": return
	s.look="tv" if s.overlay=="tv" else (looking if not s.overlay and s.panel=="play" and not s.hiding else "")
	if appliances.watched_snow(dt):return
	# The TV resident still notices peripheral attention. Only the new
	# fourth-channel condition requires looking at the actual picture.
	_ghost_tick(pressure,"tv" if s.look=="tv_surround" else s.look)
	if s.panel=="death": return
	labor.tick(step)
	appliances.tick(step)
	s.walnut_time=maxf(0,s.walnut_time-step)
	s.walnut=s.walnut_time>0
	for event:Variant in director.advance(step,s,PowerGridManager):
		if event is Dictionary: knock(event)
		elif event=="mutation":
			s.anomaly=director.distortion
			suspense("mutation_shift")
		elif event=="walnut":
			s.walnut_time=4.
			cue("ceiling_nut")
			voice("nuts")
		else: buildup(event)
	if not PowerGridManager.circuits.light and s.look in ["T02","T03","T04","T08"] and PowerGridManager.dark_seconds>.4:
		learn(s.look)
	s.ready=director.ready(s)

func action(id: String) -> void:
	if s.panel=="checkout":return
	if s.ending_id:
		if s.panel=="ending" and s.elapsed>=ACTIONS_AT:
			if id=="retry":new_run()
			elif id=="home":home()
		return
	if id=="skip_cleaning":
		if s.overlay=="jobs" and s.bedside_list and (s.stain or s.bagged):
			trigger_ending("ending_chore_neglect",s.clock)
		return
	if id=="supplement" and s.panel=="play" and s.night==7 and s.overlay=="drawer" and s.drawer=="desk":
		s.overlay="supplement"
		cue("paper_tick")
		return
	if id=="sign_extension":
		if s.night==7 and s.panel=="play" and s.overlay=="supplement":
			trigger_ending("ending_landlady_assimilate",s.clock)
		return
	if id in ["slot_0","slot_1","slot_2","slot_3","slot_prev","slot_next"] and s.panel in ["play","boss"] and not s.overlay:
		var i:=int(id.right(1)) if id.length()==6 else posmod(s.selected+(1 if id=="slot_next" else -1),4)
		if Belt.select(s,i):
			labor.cancel()
			cue("belt_select")
		sync()
		return
	match id:
		"home": home()
		"start":
			if not RuleNotebook.checkpoint.is_empty(): _continue_seventh(false)
			elif RuleNotebook.watched: new_run()
			else: start_intro(false)
		"restart": new_run()
		"replay": start_intro(true)
		"retry":
			if s.night==7 and not s.betrayal: retry_boss()
			else: new_run()
		"archive","settings","pause","honors","collection","jobs","controls":
			if id=="pause":
				if s.panel=="menu" or s.overlay=="pause": return
				_paused=s.overlay
			elif id in ["honors","collection","controls"]: _return_to=s.overlay
			if id=="jobs":s.bedside_list=false
			s.overlay=id
			if id in ["archive","honors","collection","jobs","controls"]:cue("journal_flip")
		"resume":
			s.overlay=_paused
			_paused=""
		"back":
			if s.overlay=="settings" and s.panel!="menu": s.overlay = "pause"
			elif s.overlay=="pause":
				s.overlay=_paused
				_paused=""
			elif s.overlay in ["honors","collection","controls"]:
				s.overlay=_return_to
				_return_to=""
			elif s.overlay=="supplement": s.overlay="drawer"
			elif s.overlay:
				appliances.leave()
				s.overlay = ""
			elif s.panel=="peek":
				if s.giving or s.reading_meter:
					s.giving=false
					s.reading_meter=false
				else:
					s.responding=false
					_panel("play")
			elif s.panel=="finale": win()
			elif s.panel=="intro": _finish_intro()
			elif s.hiding: interact("")
			elif s.panel in ["play","boss"]: s.overlay = "pause"
		"next":
			if s.panel=="intro": _next_shot()
		"book":
			if s.panel in ["play","boss"] and s.overlay in ["","book","jobs"]:
				s.overlay = "" if s.overlay else "book"
				RuleNotebook.unread = false
				cue("journal_flip")
		"flip":
			if s.overlay=="calendar":
				s.cal_under=false
				s.flipped = not s.flipped
				_read_calendar()
		"switch_light","switch_altar","switch_tv":
			if s.overlay=="power":
				var dark: float = PowerGridManager.dark_seconds
				PowerGridManager.toggle(id.trim_prefix("switch_"))
				if id=="switch_light" and PowerGridManager.circuits.light:cue("lamp_wake")
				if id=="switch_light" and dark>=8 and PowerGridManager.circuits.light and s.night>=3 and s.night<7:
					buildup("mirror")
		_:
			if s.panel=="peek" and not s.overlay: answer(id)
			elif s.overlay in ["radio","phone","tv"]: appliances.action(id)
			elif s.overlay in ["notice","calendar","drawer"]: labor.choose(id)
	sync()

func sync() -> void:
	var grid: Node = PowerGridManager
	s.options = RuleNotebook.options
	s.mobile = DeviceAdapter.is_mobile
	s.low = s.options.low
	s.insured = grid.insured
	s.ally_label = ""
	s.ally_bearing = 0.
	s.safe_margins = DeviceAdapter.safe_margins()
	s.circuits = grid.circuits
	s.overload = grid.overload
	s.grid_limit = grid.limit
	s.altar_level = grid.level
	s.incense = grid.incense
	s.decay = grid.decay_left()
	s.affinity=friendship()
	s.case_ids=RuleNotebook.case_ids
	s.case_achievements=RuleNotebook.case_achievements
	s.ach_ids=RuleNotebook.roll.ids
	s.final_ids=RuleNotebook.roll.ending_ids
	s.achievements=RuleNotebook.roll.awards
	s.finales=RuleNotebook.roll.finales
	s.hand=Belt.hand(s)
	s.endings = RuleNotebook.endings
	s.unlocked = RuleNotebook.unlocked
	s.betrayed = RuleNotebook.betrayed
	s.truth_ids = RuleNotebook.truth_ids
	s.rules = RuleNotebook.rules.rules
	s.truths = RuleNotebook.rules.truths
	s.unread = RuleNotebook.unread
	s.checkpoint = not RuleNotebook.checkpoint.is_empty()
	s.power_rule = Sleep.label(Sleep.requirement(s))
	if s.ending_id:s.clock=s.ending_time
	elif s.panel in ["death","fail"]: s.clock = s.fail_clock
	elif s.panel in ["win","morning"]: s.clock = "07:00"
	elif s.panel=="checkout":s.clock="06:00"
	elif s.night==7: s.clock = "05:59" if s.panel=="play" else "06:55"
	elif s.panel!="menu": s.clock = director.clock()
	if s.panel=="peek" and not s.ending_id:s.vigilance=Door.Responses.vigilance(s)
	s.mood = "cozy"
	if s.panel in ["win","morning","finale"] and s.end_no!=6: s.mood = "morning"
	elif _gold>0: s.mood = "gold"
	elif s.overload>0: s.mood = "overload"
	elif not s.circuits.light: s.mood = "blackout"
	elif _tension>0 or s.panel in ["death","betrayal"]: s.mood = "eerie"
	s.void_audio = _tension>0.0 and _tension<=.25
	s.hazard = ""
	s.danger_tag = ""
	s.remaining = 0.
	s.objective=""
	if s.panel=="boss":
		s.hazard="查房"
		s.objective=s.boss.get("objective","冲出 404 室")
	if s.panel in ["play","peek","boss"]:
		var urgent: float = 999.
		if s.visit_time>0:
			s.hazard=Door.GOAL.get(s.defense,"敲门声")
			s.danger_tag = "door"
			urgent = s.visit_time
		for key: String in s.ghost_time:
			if s.ghost_time[key]<urgent:
				urgent = s.ghost_time[key]
				s.hazard = {"bed":"床底","tv":"电视","mirror":"镜面"}[key]
				s.danger_tag = key
		if s.overload>0 and s.overload<urgent:
			urgent = s.overload
			s.hazard = "过载"
			s.danger_tag = "breaker"
		s.remaining=urgent if urgent<999 else 0.
