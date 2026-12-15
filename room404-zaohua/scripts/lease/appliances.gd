extends RefCounted
## Broadcast, wall phone, and the two ends of the intercom. No external services.
const Sleep:=preload("res://scripts/bed_sleep_validator.gd")
const TUNER:=[0,404,631,875,932,988,1017,1062]
const TAPE:=[
	"二〇〇五年七月十五。四〇四，孙建国。",
	"房东坚持说，楼上只有个水箱。那水箱问我借过两回盐。",
	"电表箱背后是商业用电的红票。三百押金，没一笔退过。",
	"要是哪天我不在了，把黄历翻过来……我留了底。"
]
const CHIME:=[
	"《街坊奇事》今晚大结局，第八百一十四集。",
	"“你嫁给我是为了我的钱？”",
	"“不，你家看电视不用先看广告。”",
	"应版权方要求，本集暂停播出。"
]
const CALLS:={1:"我还在小区门卫这儿，你那份麻辣烫还没出锅呢。",2:"我在五楼找我的核桃，没下去敲你门。",3:"我今晚歇班，有人冒我名义收费？",4:"我在菜场买韭菜呢，哪儿来的饺子？",5:"我还在公司加班，你别重启我家光猫呀！",7:"我在另一栋抢修，没派人去你屋。"}
var game:Node
var s:Dictionary:
	get: return game.s
var _radio_step:=-1
var _radio_time:=0.
var _channel_step:=-1
var _tv_age:=0.
var _ring_gap:=0.
var _pending_extension:=0
var _verification_left:=0.
const VERIFY_KEYS:=["","dv_call_1","dv_call_2","dv_call_3","dv_call_4","dv_call_5","","dv_call_7","v08_a1"]
var _snap:=0.
var _channel:=-1
var _fm_slot:=-1
var _news_slot:=-10
var _last_broadcast:=""
var _last_station:=""

func _program(device:String,words:String="",delay:float=0.)->void:
	var key:String=game.script_book.program(device,words) if words else ""
	if words and not key:push_error("Unbound "+device+" line: "+words)
	game.effect.emit("program",[device,key,delay])

func _lift()->void:
	if s.off_hook:return
	s.off_hook=true
	game.cue("lift")

func _cradle(drop:bool=true)->void:
	_pending_extension=0
	s.at_phone=false
	_program("phone")
	if not s.off_hook:return
	s.off_hook=false
	if drop:game.cue("hang")

func leave()->void:
	if s.overlay=="tv":s.snow_exposure=0.
	if s.overlay=="phone" and s.off_hook:_cradle()

func power_changed()->void:
	if s.is_empty() or s.get("panel","") not in ["play","peek"] or s.get("night",0)>=7:return
	if not PowerGridManager.circuits.tv:s.snow_exposure=0.
	if PowerGridManager.circuits.tv!=(_channel!=-1):game.cue("tv_on" if PowerGridManager.circuits.tv else "tv_off")
	_update_tv(0.)
	if s.radio==404:_update_radio(0.)

func _init(owner:Node)->void: game=owner

func reset()->void:
	_pending_extension=0
	_verification_left=0.
	_channel=-1
	_news_slot=-10
	_fm_slot=-1
	_last_station=""
	_last_broadcast=""
	_radio_step=-1
	_radio_time=0.
	_channel_step=-1
	_tv_age=0.
	_ring_gap=0.
	_snap=0.
	s.channel=1
	s.radio=0
	s.dial=""
	s.broadcast=""
	s.station=""
	s.ringing=0.
	s.caller=""
	s.call_text=""
	s.at_phone=false
	s.off_hook=false
	s.drama=0.
	s.recording=0.
	s.noise=false
	s.ad_on_air=false

func ring(wave:Dictionary)->void:
	s.ringing=DeviceAdapter.deadline()
	s.caller="房东"
	s.call_text="小伙子，今晚有什么事都听我那张红头通知啊。"
	s.call_guest=0
	if wave.fake and wave.id in CALLS and s.night>=4:
		s.call_guest=wave.id
		s.caller=s.visitor.name
		s.call_text=CALLS[wave.id]
	_ring_gap=0.

func _answer()->void:
	_lift()
	s.at_phone=s.ringing>0
	if s.at_phone:
		s.ringing=0.
		if s.visitor.get("id",-1)==s.call_guest and s.visitor.get("fake",false): s.alibi=true
		game.say(s.call_text,s.caller)
		_program("phone",s.call_text)
	else:
		game.cue("dial_tone")
		s.caller=""
		s.call_text="嘟……"
	s.dial=""

func open(tag:String)->void:
	s.overlay=tag
	match tag:
		"phone": _answer()
		"tv":
			game.cue("click")
			_update_tv(0.)
		"radio":
			game.cue("click")
			_update_radio(0.)

func action(id:String)->void:
	if s.overlay=="tv" and id in ["channel_1","channel_2","channel_3","channel_4"]:
		if not PowerGridManager.circuits.tv: return
		if s.channel==int(id.right(1)):return
		s.snow_exposure=0.
		s.channel=int(id.right(1))
		_tv_age=0.
		_channel_step=-1
		game.cue({3:"cctv_relay",4:"signal_drop"}.get(s.channel,"channel_cut"))
		_update_tv(0.)
	elif s.overlay=="radio" and id in ["tune_left","tune_right","radio_off"]:
		var idx:=TUNER.find(s.radio)
		_program("radio")
		_fm_slot=-1
		_last_station=""
		s.radio=TUNER[posmod(idx+(1 if id=="tune_right" else -1),TUNER.size())] if id!="radio_off" else 0
		s.recording=0.
		_radio_time=0.
		_radio_step=-1
		game.effect.emit("cancel_audio","tuner")
		game.cue("radio_click" if s.radio==0 else "tuner")
		if s.radio==988 or s.radio==404 and not PowerGridManager.circuits.light:game.cue("tuner_lock")
		_update_radio(0.)
	elif s.overlay=="phone":
		if id=="answer_call" and s.ringing>0: _answer()
		elif id=="hang_up":
			# The same button clears digits while dialing. A receiver which is
			# already down cannot land a second time when the panel closes.
			if s.at_phone or s.ringing>0.:_cradle()
			elif s.dial:game.cue("dial_return")
			s.ringing=0.
			s.dial=""
			s.call_text="嘟……"
			s.caller=""
		elif id.begins_with("dial_") and id.length()==6 and id.right(1).is_valid_int() and not s.at_phone:
			_lift()
			if s.dial.length()>=7: s.dial=""
			s.dial+=id.right(1)
			game.cue("dial_contact")
		elif id=="place_call" and not s.at_phone and s.ringing<=0:
			_lift()
			s.at_phone=true
			game.cue("disconnect")
			if s.night==7 and s.dial in ["401","402","403","404","405","406","407","408"]:
				_verify(int(s.dial)-400)
				return
			s.caller="总机"
			s.call_text="您拨的号码暂时无法接通。"
			if s.dial=="12345":
				s.caller="市民热线"
				s.call_text="您好，请补全材料后再来电。"
				if s.night==6 and s.ready and ["T01","T08","T10"].all(func(k:String)->bool:return k in RuleNotebook.truth_ids):
					s.report=true
					s.call_text="楼顶加盖、冒用公章、克扣押金。三份材料收悉，明早六点五十五上门核查。"
					game.say("我实名举报，幸福小区四栋。","我")
			_program("phone",s.call_text)

func _verify(index:int)->void:
	_pending_extension=index
	var key:String=VERIFY_KEYS[index]
	s.caller=RuleNotebook.visitors[index-1].name
	if not key:
		s.call_text="（听筒里响起三声有间隔的叩击。）"
		_verification_left=1.95
		game.cue("phone_guard")
		return
	s.call_text=game.lines[key][1]
	_verification_left=game.script_book.duration(key)+.50
	game.effect.emit("program",["phone",key,0.])

func verify_call(dt:float)->void:
	if not _pending_extension or not s.at_phone or not s.off_hook:return
	_verification_left-=dt
	if _verification_left>0.:return
	if _pending_extension not in s.verified_calls:
		s.verified_calls.append(_pending_extension)
		game.save_callbacks()
	_pending_extension=0
	if s.verified_calls.size()==8:
		_cradle(false)
		game._panel("checkout")
		game.cue("hang")
	else:
		s.caller="已核验   %d / 8"%s.verified_calls.size()
		game.cue("paper_tick")

func watched_snow(dt:float)->bool:
	# The membership card replaces the picture. Reuse the same condition
	# as both the room screen and the receiver before counting exposure.
	var covered:bool=s.ghosts.has("tv") or "tv" in s.broken
	if covered or s.look!="tv" or not PowerGridManager.circuits.tv or s.channel!=4 or s.clock<"02:00":
		s.snow_exposure=0.
		return false
	s.snow_exposure+=dt
	if s.snow_exposure<3.:return false
	return game.trigger_ending("ending_tv_channel4",s.clock)

func _update_radio(dt:float)->void:
	var on_tape:bool=s.radio==404 and not PowerGridManager.circuits.light
	if not on_tape:
		if _radio_step>=0:_program("radio")
		s.recording=0.
		_radio_step=-1
	if s.radio==0:
		s.station="收音机没开。"
	elif s.radio==988:
		_radio_time+=dt
		var line:String="四栋业委会广播。今晚就寝前"+Sleep.label(Sleep.requirement(s))+"。"
		s.station=line if fmod(_radio_time,10.)<5. else s.radio_news
		var slot:=floori(_radio_time/5.)
		if slot!=_fm_slot or s.station!=_last_station:
			_fm_slot=slot
			_last_station=s.station
			_program("radio",s.station,.14 if slot==0 else .0)
		game.complete("radio")
	elif on_tape:
		s.recording+=dt
		var i:int=mini(3,floori(s.recording/3.65))
		if i!=_radio_step:
			_radio_step=i
			s.station=TAPE[i]
			_program("radio",s.station)
		if s.recording>=14.6 and not s.tape_heard:
			s.tape_heard=true
			game.cue("tape_end")
			game.learn("T10")
			RuleNotebook.award(3)
			s.station="（磁带空转，录音到此为止。）"
	else:
		s.station="沙……滋滋……"

func _update_tv(dt:float)->void:
	s.noise=(s.visitor.get("fake",false) and s.visitor.get("id",0) in [2,3,4,5,6,8]) or not s.anomaly.is_empty() or (not game.director.distortion.is_empty() and not game.director.mutated)
	if not PowerGridManager.circuits.tv:
		s.drama=0.
		s.broadcast=""
		if _channel!=-1:
			_program("tv")
			_channel=-1
			_last_broadcast=""
		return
	# Restore the selected slot from its start after a power cut. The event's
	# separate continuous-viewing clock below still restarts at zero.
	if _channel==-1 and _channel_step>=0 and s.channel in [1,2]:
		_tv_age=float(_channel_step)*4.
	_tv_age+=dt
	s.drama=s.drama+dt if s.channel==2 else 0.
	s.ad_on_air=false
	var step:=floori(_tv_age/4.)
	match s.channel:
		1:
			s.ad_on_air=s.advert and step%3==1
			s.broadcast="王姐公寓诚聘合租！睡前"+Sleep.label(Sleep.opposite(Sleep.requirement(s)))+"，另送鸡蛋两只。" if s.ad_on_air else s.news
		2:
			# Latch both subtitle and speaker together at the start of the slot.
			# Newly befriended Xiaoxue replaces the next even turn, never half a line.
			if _channel!=2 or step!=_channel_step:
				s.broadcast=CHIME[step%4]
				if "tv" in s.friends and step%2==0:s.broadcast="晓雪路过  ·  门口那张纸可别只看最上面。"
		3:
			s.broadcast="四楼东侧   "+s.clock
			if s.taped and s.overlay=="tv" and s.visitor:s.monitored=true
		4:
			s.broadcast="无信号"
			_snap-=dt
			if s.noise and _snap<=0.:
				_snap=.85
				game.cue("tube_snap")
	var changed:bool=s.channel!=_channel
	var slot:bool=step!=_channel_step
	var programme:bool=s.channel<=2 and s.broadcast!=_last_broadcast
	# Leave space after an identical bulletin. A switched channel or a new
	# advertisement still starts on the original four-second boundary.
	var repeat_news:bool=s.channel==1 and step-_news_slot>=3
	if changed or programme or (slot and (s.channel==2 or repeat_news)):
		if s.ad_on_air:game.cue("ad_jam")
		if s.channel==2 and step%4==1:game.cue("show_room")
		_program("tv",s.broadcast if s.channel<=2 else "",.085 if changed else 0.)
		if s.channel==1:_news_slot=step
		_last_broadcast=s.broadcast
		_channel=s.channel
	_channel_step=step

func tick(step:float)->void:
	if s.ringing>0:
		s.ringing=maxf(0.,s.ringing-step)
		_ring_gap-=step
		if s.ringing<=0.:
			game.effect.emit("cancel_audio","ring")
			s.caller=""
			s.call_text="嘟……"
			s.call_guest=0
		elif _ring_gap<=0.:
			_ring_gap=1.75
			game.cue("phone_ring")
	_update_radio(step)
	_update_tv(step)
