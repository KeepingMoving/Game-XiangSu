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
var _snap:=0.

func _init(owner:Node)->void: game=owner

func reset()->void:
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
	s.at_phone=s.ringing>0
	if s.at_phone:
		s.ringing=0.
		if s.visitor.get("id",-1)==s.call_guest and s.visitor.get("fake",false): s.alibi=true
		game.say(s.call_text,s.caller)
		game.cue("receiver")
	else:
		s.caller=""
		s.call_text="嘟……"
	s.dial=""

func open(tag:String)->void:
	s.overlay=tag
	match tag:
		"phone": _answer()
		"tv":
			game.cue("click")
			_channel_step=-1
			_update_tv(0.)
		"radio":
			game.cue("tune")
			_update_radio(0.)

func action(id:String)->void:
	if s.overlay=="tv" and id in ["channel_1","channel_2","channel_3","channel_4"]:
		if not PowerGridManager.circuits.tv: return
		s.channel=int(id.right(1))
		_tv_age=0.
		_channel_step=-1
		game.cue("tv_static")
		_update_tv(0.)
	elif s.overlay=="radio" and id in ["tune_left","tune_right","radio_off"]:
		var idx:=TUNER.find(s.radio)
		s.radio=TUNER[posmod(idx+(1 if id=="tune_right" else -1),TUNER.size())] if id!="radio_off" else 0
		s.recording=0.
		_radio_time=0.
		_radio_step=-1
		game.cue("tune")
		_update_radio(0.)
	elif s.overlay=="phone":
		if id=="answer_call" and s.ringing>0: _answer()
		elif id=="hang_up":
			s.ringing=0.
			s.at_phone=false
			s.dial=""
			s.call_text="嘟……"
			s.caller=""
			game.cue("receiver")
		elif id.begins_with("dial_") and id.length()==6 and id.right(1).is_valid_int() and not s.at_phone:
			if s.dial.length()>=7: s.dial=""
			s.dial+=id.right(1)
			game.cue("dial")
		elif id=="place_call" and not s.at_phone:
			s.at_phone=true
			game.cue("receiver")
			s.caller="总机"
			s.call_text="您拨的号码暂时无法接通。"
			if s.dial=="12345":
				s.caller="市民热线"
				s.call_text="您好，请补全材料后再来电。"
				if s.night==6 and s.ready and ["T01","T08","T10"].all(func(k:String)->bool:return k in RuleNotebook.truth_ids):
					s.report=true
					s.call_text="楼顶加盖、冒用公章、克扣押金。三份材料收悉，明早六点五十五上门核查。"
					game.say("我实名举报，幸福小区四栋。","我")

func _update_radio(dt:float)->void:
	var on_tape:bool=s.radio==404 and not PowerGridManager.circuits.light
	if not on_tape:
		s.recording=0.
		_radio_step=-1
	if s.radio==0:
		s.station="收音机没开。"
	elif s.radio==988:
		_radio_time+=dt
		var line:String="四栋业委会广播。今晚就寝前"+Sleep.label(Sleep.requirement(s))+"。"
		s.station=line if fmod(_radio_time,10.)<5. else s.radio_news
		game.complete("radio")
	elif on_tape:
		s.recording+=dt
		var i:int=mini(3,floori(s.recording/3.65))
		if i!=_radio_step:
			_radio_step=i
			s.station=TAPE[i]
			game.cue("tape_hiss")
		if s.recording>=14.6 and not s.tape_heard:
			s.tape_heard=true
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
		return
	_tv_age+=dt
	s.drama=s.drama+dt if s.channel==2 else 0.
	s.ad_on_air=false
	var step:=floori(_tv_age/4.)
	match s.channel:
		1:
			s.ad_on_air=s.advert and step%3==1
			s.broadcast="王姐公寓诚聘合租！睡前"+Sleep.label(Sleep.opposite(Sleep.requirement(s)))+"，另送鸡蛋两只。" if s.ad_on_air else s.news
		2:
			s.broadcast=CHIME[step%4]
			if "tv" in s.friends and step%2==0: s.broadcast="晓雪路过  ·  门口那张纸可别只看最上面。"
		3:
			s.broadcast="四楼东侧   "+s.clock
			if s.taped and s.overlay=="tv" and s.visitor:s.monitored=true
		4:
			s.broadcast="无信号"
			_snap-=dt
			if s.noise and _snap<=0.:
				_snap=.85
				game.cue("tube_crack")
	_channel_step=step

func tick(step:float)->void:
	if s.ringing>0:
		s.ringing=maxf(0.,s.ringing-step)
		_ring_gap-=step
		if _ring_gap<=0.:
			_ring_gap=1.75
			game.cue("phone_ring")
	_update_radio(step)
	_update_tv(step)
