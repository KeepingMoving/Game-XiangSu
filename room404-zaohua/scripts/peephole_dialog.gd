extends RefCounted
## All occupant actions, evidence and countermeasures at the single front door.
const Sleep := preload("res://scripts/bed_sleep_validator.gd")
const Belt := preload("res://scripts/lease/inventory.gd")
const DEFENSE := {2:"dark",3:"qr",4:"hide",5:"still",6:"altar",7:"ads"}
const GOAL := {"dark":"核桃声","qr":"纸张摩擦","hide":"门锁撬动","still":"键盘敲击","altar":"玻璃结霜","ads":"纸张摩擦"}
const METER_READING := ["双数","单数"]
const OUTSIDE := {"大风":"正刮大风","雨夜":"下着大雨","无风无雨":"没风也没雨"}
const Responses:=preload("res://scripts/lease/door_responses.gd")
var game:Node
var s:Dictionary:
	get: return game.s

func _init(owner:Node)->void: game=owner

static func make(state: Dictionary, wave: Dictionary, data: Array) -> Dictionary:
	var v:Dictionary=data[int(wave.id)-1].duplicate(true)
	v.id=int(wave.id)
	v.fake=wave.fake
	v.variant=wave.get("variant",0)
	v.misled=wave.get("misled",false) and not v.fake
	v.opening=v.opening_fake if v.fake else v.opening
	v.item=""
	v.bait=v.fake and v.variant!=2
	var replies:Array=v.lies if v.fake else v.answers
	if v.fake and not v.bait:
		# Some impostors know the address, but still contradict the environment.
		replies[1]=v.answers[1]
	if v.fake and v.variant==1 and v.id in [1,3,5]: replies[0]=v.answers[0]
	var weather:String=OUTSIDE[state.weather]
	var contrary:String="没下雨" if state.weather=="雨夜" else "在下大雨"
	var parity:int=int(state.meter)%2
	var evidence:={
		"weather":weather,"contrary":contrary,
		"parity":METER_READING[parity],"wrong_parity":METER_READING[1-parity],
		"rule":Sleep.label(Sleep.requirement(state))
	}
	for i:int in 3:
		replies[i]=replies[i].format(evidence)
	v.replies=replies
	v.answer=replies[0]
	return v

func knock(wave:Dictionary)->void:
	if not s.visitor.is_empty(): return
	s.visitor=make(s,wave,RuleNotebook.visitors)
	s.visit_time=DeviceAdapter.deadline()
	s.responding=false
	s.vigilance=24
	s.monitored=false
	s.visited=false
	s.asked=false
	s.asked_ids=[]
	s.last_ask=-1
	s.frost=0.
	s.monitor=false
	s.giving=false
	s.reading_meter=false
	s.alibi=false
	s.locked=false
	s.defense=""
	game.suspense("knock_guard" if wave.id==6 else ("knock_heavy" if wave.id in [3,7] else "knock_normal"))
	if wave.id==5 and wave.fake: s.trash="pink"
	if wave.id==4 and wave.fake: game.cue("lock_pick")
	if wave.get("phone",false): game.appliances.ring(wave)

func open()->void:
	if s.visitor.is_empty():
		s.locked=not s.locked
		game.cue("door_chain" if s.locked else "door_unchain")
		game.say("链子扣紧了。" if s.locked else "门链松开了。","我")
	elif s.defense.is_empty():
		var first:bool=not s.visited
		if first:
			s.visited=true
			s.visit_time=DeviceAdapter.deadline()
		game._panel("peek")
		s.monitor=s.taped or (s.channel==3 and PowerGridManager.circuits.tv)
		if s.monitor and PowerGridManager.circuits.tv:s.monitored=true
		if first:game.guest_line(s.visitor.id,s.visitor.opening)
		game.cue("peephole_shift")

func clear(message:String="",who:String="")->void:
	if s.visitor.is_empty(): return
	var number:int=s.visitor.id
	var name_tag:String=s.visitor.name
	if s.tape_saved and not s.monitored:s.tape_honest=false
	if s.alibi and s.visitor.fake: RuleNotebook.award(11)
	s.visitor={}
	s.visit_time=0.
	s.responding=false
	s.vigilance=0
	s.monitor=false
	s.locked=true
	s.defense=""
	s.hide_time=0.
	s.handled+=1
	s.hiding=false
	s.frost=0.
	s.giving=false
	s.reading_meter=false
	s.trash=""
	if s.panel=="peek": game._panel("play")
	game.cue("door_chain")
	game.effect.emit("cancel_audio","threat")
	if message:
		game.say(message,who if who else name_tag)
		if not who:game.guest_line(number,message,"",true)

func ask(i:int)->void:
	if i<0 or i>2 or s.ending_id or s.responding:return
	if i in s.asked_ids:
		# Rereading an answer does not replay the bonus or advance the bait counter.
		if i!=s.last_ask:
			s.last_ask=i
			s.visitor.answer=s.visitor.replies[i]
			game.effect.emit("hush",null)
			game.cue("paper_tick")
		return
	s.last_ask=i
	s.asked=true
	s.asked_ids.append(i)
	s.visitor.answer=s.visitor.replies[i]
	s.visit_time+=5. if DeviceAdapter.is_mobile else 4.
	s.giving=false
	s.reading_meter=false
	if i==1 and s.visitor.bait: RuleNotebook.count("bait_success_total")
	game.guest_line(s.visitor.id,s.visitor.answer,s.visitor.questions[i])
	game.cue("paper_tick")

func _decide(index:int)->void:
	if not s.responding or s.giving or s.reading_meter or index not in range(3):return
	var row:Dictionary=Responses.responses(s.visitor.id)[index]
	if row.get("is_taboo",false):
		game.trigger_ending(row.ending,s.clock,index)
		return
	if row.action=="unlatch" and not (s.asked or s.monitored or s.alibi):
		game.trigger_ending("ending_door_open",s.clock,index)
		return
	s.responding=false
	match row.action:
		"reject":_reject()
		"excuse":
			if s.visitor.fake:_reject()
			else:clear("那不打扰了。")
		"unlatch":answer("accept")
		"questioning":game.cue("paper_tick")

func answer(id:String)->void:
	var v:Dictionary=s.visitor
	if v.is_empty() or s.panel!="peek" or s.ending_id or s.overlay:return
	if id in ["respond","questioning"]:
		if s.giving or s.reading_meter:return
		s.responding=id=="respond"
		game.cue("paper_tick")
		return
	if id in ["response_0","response_1","response_2"]:
		_decide(int(id.right(1)))
		return
	if s.responding and id not in ["monitor","listen"]:return
	if id in ["ask","ask_0","ask_1","ask_2"]:
		ask(0 if id=="ask" else int(id.right(1)))
	elif id=="listen":
		game.guest_line(v.id,v.answer if s.asked else v.opening)
	elif id=="monitor" and PowerGridManager.circuits.tv and not s.taped:
		s.monitor=not s.monitor
		if s.monitor:
			s.channel=3
			s.monitored=true
		game.cue("cctv_relay")
	elif id=="give":
		s.giving=not s.giving
		s.reading_meter=false
		game.cue("journal_flip")
	elif id=="cancel_read":
		s.reading_meter=false
	elif id in ["reading_0","reading_1"] and s.reading_meter and v.id==3:
		s.reading_meter=false
		if v.fake: game.lose(v.failure,"door")
		elif int(id.right(1))!=s.meter%2: clear("表尾对不上，我把你这单退回去了。")
		else: _accept()
	elif id in ["present_1","present_2","present_3"] and s.giving:
		var idx:=int(id.right(1))
		if s.slots[idx] and Belt.select(s,idx): _present(Belt.hand(s))
	elif id=="accept" and not s.giving and not s.reading_meter:
		if v.id==3: s.reading_meter=true
		elif v.id==2 and Belt.hand(s) in ["driver","smoke"]: _present(Belt.hand(s))
		elif v.fake: game.lose(v.failure,"door")
		else: _accept()
	elif id=="reject" and not s.giving and not s.reading_meter:
		_reject()

func _accept()->void:
	var v:Dictionary=s.visitor
	game.cue("door_handle")
	match int(v.id):
		1:
			if game.director.coin(): game.take("noodles")
			_tip(v.misled,"谢啦！刚看了眼楼下的通知，")
		2: clear("你两手空空，拿啥借我？我再去隔壁问问。")
		3:
			PowerGridManager.permit_three()
			_tip(false,"尾数对了。今晚给你批三路，")
		4:
			s.offering=true
			game.befriend("wang")
			clear("饺子搁门边了。趁热，别又拿泡面糊弄自己。")
		5:
			game.befriend("liu")
			if v.misled: _tip(true,"楼门口刚贴了张纸，")
			else: clear("通了！床尾、电视右边、供桌左边，关灯后看墙砖。")
		6:
			game.befriend("guard")
			_tip(false,"（粉笔字）")
		7:
			PowerGridManager.insured=true
			PowerGridManager.bless(false)
			clear("保险丝换好了。这一晚上，关老爷绝对清清楚楚。")
		8:
			game.learn("T10")
			game.take("smoke")
			clear("我的押金一毛没退。烟留着，天亮时用得着。")

func _tip(misled:bool,preface:String)->void:
	var actual:String=Sleep.requirement(s)
	var suggestion:String=Sleep.opposite(actual) if misled else actual
	if misled: s.bad_tip=suggestion
	elif not s.override_rule: s.spoken_rule=suggestion
	s.neighbor_note=s.visitor.name+"写着，就寝前"+Sleep.label(suggestion)+"。"
	s.chalk=Sleep.label(suggestion) if s.visitor.id==6 else ""
	clear(preface+"睡前"+Sleep.label(suggestion)+"。")

func _present(item:String)->void:
	var v:Dictionary=s.visitor
	if not Belt.has(s,item): return
	s.giving=false
	if item=="tape":
		if s.taped: return
		Belt.spend(s,item)
		s.taped=true
		s.monitor=PowerGridManager.circuits.tv
		game.cue("peephole_tape")
		if v.fake and v.id in [2,6]:
			s.tape_saved=true
			s.monitored=true
			clear("门外忽然就没动静了。","我")
		return
	if item=="money" and v.id==3 and v.fake:
		Belt.spend(s,item)
		game.cue("paper_offer")
		RuleNotebook.award(7)
		clear("找不开！这么大的面额叫我上哪儿找零去？")
		return
	if v.fake:
		game.lose(v.failure,"door")
		return
	if item in ["driver","smoke"] and v.id==2:
		Belt.spend(s,item)
		game.befriend("elder")
		game.learn("T01")
		_tip(false,"借到了。楼顶五〇四有啥事喊我，")
	elif item=="smoke" and v.id==6:
		Belt.spend(s,item)
		s.fines+=50
		game.cue("stamp_slam")
		clear("（他举起一块黑板）楼道禁烟，罚款五十。")
	elif item=="money":
		Belt.spend(s,item)
		s.hostile=true
		clear("你有病吧？拿这个东西咒谁呢！")
	else:
		clear("这玩意儿我用不上。你自个儿留着吧。")

func _reject()->void:
	var v:Dictionary=s.visitor
	if not v.fake:
		clear("那不打扰了。")
		return
	if not DEFENSE.has(v.id):
		clear("嗯，王姐说得对。我明早还得打卡，先睡了。" if v.id==8 else "三〇四在楼下。别敲了。","我")
		return
	s.defense=DEFENSE[v.id]
	s.locked=true
	game._panel("play")
	s.monitor=false
	if s.defense in ["dark","hide","still"]:
		s.hide_time=5.
		s.visit_time=maxf(s.visit_time,5.1)
	if s.defense in ["ads","qr"]:
		s.trash=s.defense
		game.cue("ad_spit")
	if s.defense=="still": game.cue("keyboard")
	game.cue("door_chain")

func tick(dt:float,moving:bool)->void:
	if s.visitor.is_empty(): return
	var safe:bool=not PowerGridManager.circuits.light
	match s.defense:
		"hide": safe=safe and s.hiding
		"still": safe=safe and (s.hiding or not moving)
		"dark": pass
		_: safe=false
	if safe:
		s.hide_time=maxf(0.,s.hide_time-dt)
		if s.hide_time<=.00001:
			clear("脚步声远了。","我")
			game.cue("distant_gate")
		return
	if s.defense in ["dark","hide","still"]: s.hide_time=5.
	s.visit_time-=dt
	if s.panel=="peek" and s.visitor.id==6 and s.visitor.fake:
		s.frost=minf(.85,s.frost+dt*.85/3.)
	if s.visited and s.taped and PowerGridManager.circuits.tv: s.monitored=true
	if s.visit_time<=0: game.lose(s.visitor.failure,"door")
