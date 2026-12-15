extends RefCounted
## The room and the held model consume one inventory. A hold is bound to both the item and its target.
const Belt:=preload("res://scripts/lease/inventory.gd")
const Sleep:=preload("res://scripts/bed_sleep_validator.gd")
const PROMPT:={"breaker":"拉开电表箱","table":"翻老黄历","wardrobe":"躲进衣柜","tv":"拧电视旋钮","notice":"看门边通告","thermos":"拿暖水瓶","packet":"拿干泡面","mop":"拿拖把","coat":"摸风衣口袋","cabinet":"拉开柜子","bin":"翻垃圾桶","pillow":"掀枕头","vent":"看看通风口","radio":"调收音机","phone":"拿起听筒","window":"拉开窗帘","altar_drawer":"拉开供桌抽屉","desk":"整理桌面","offering":"端起热饺子","stain":"看脚印","strip":"看排插","door":"看猫眼","mirror":"照镜子"}
const BRICKS:={"brick1":["T01","tape"],"brick2":["T07","money"],"brick3":["T09","smoke"]}
var game:Node
var s:Dictionary:
	get:return game.s
var _hold_key:=""
var _held:=0.
var _serial:=0
const HOLD_SOUNDS:={"thermos":"pour_flask","mop":"mop_stain","driver":"vent_turn","hot":"fog_glass","smoke":"offer_rub"}
const TAKE_SOUNDS:={"thermos":"take_flask","mop":"take_mop","noodles":"take_noodles","hot":"take_bowl",
	"incense":"take_incense","white":"take_incense","driver":"take_driver","tape":"take_tape",
	"smoke":"take_carton","money":"take_paper_money","dumpling":"take_bowl"}
const PUT_SOUNDS:={"thermos":"desk_flask","mop":"desk_wood","noodles":"desk_setdown","hot":"desk_bowl",
	"incense":"desk_wood","white":"desk_wood","driver":"desk_iron","tape":"desk_plastic",
	"smoke":"desk_setdown","money":"desk_setdown","dumpling":"desk_bowl"}
const SEARCH_SOUNDS:={"desk":"search_desk","altar_drawer":"altar_slide","cabinet":"cabinet_slide",
	"bin":"search_bin","coat":"search_coat","pillow":"lift_pillow"}

func _init(owner:Node)->void: game=owner

func reset()->void:
	s.stock={"thermos":true,"packet":true,"mop":true,"offering":false}
	s.offering=false
	s.curtain=false
	s.steam=""
	s.steam_left=0.
	s.recipes=false
	s.wiped=false
	s.drawer=""
	s.purchased=[]
	s.bricks=BRICKS.keys() if s.night>=3 and s.night<7 else []
	s.vent_open=false
	s.cal_under=false
	s.brewed=false
	s.pouring=false
	s.ritual=false
	s.revealed=""
	s.plate_time=0.
	cancel()

func cancel()->void:
	_release("cancel")

func _release(reason:String)->void:
	if _hold_key:game.effect.emit("hold_audio",[reason,_serial,"",""])
	_hold_key=""
	_held=0.
	s.hold=0.
	s.pouring=false

func take(item:String,qty:int=1,preferred:int=-1)->void:
	var old:=Belt.take(s,item,qty,preferred)
	if old: game.say("把"+Belt.NAMES[old]+"搁旁边的书桌上吧。","我")
	if old:game.cue(PUT_SOUNDS[old])
	if TAKE_SOUNDS.has(item):game.cue(TAKE_SOUNDS[item])
	cancel()

func tick(step:float)->void:
	s.steam_left=maxf(0.,s.steam_left-step)
	if s.steam_left<=0: s.steam=""
	s.plate_time=maxf(0.,s.plate_time-step)

func prompt(tag:String)->String:
	if s.hiding: return "离开衣柜"
	if s.panel=="boss":
		if tag=="breaker": return "拉开电表箱"
		if tag=="altar" and s.phase==2 and not s.solo: return "察看香炉"
		return ""
	if s.night==7 and tag not in ["door","desk","phone"]:return ""
	if s.night==7 and tag=="phone":return "拨打住户核验分机"
	if tag=="door":
		if s.night==7: return "开门"
		if s.defense: return ""
		if not s.visitor.is_empty(): return "看猫眼" if not s.taped else "听门外"
		return "解开门链" if s.locked else "反锁门链"
	if tag=="bed":
		if s.ghosts.has("bed"): return "接过东西"
		return "躺下" if s.ready else "看杂活单"
	if tag=="altar": return "拔掉白香" if s.anomaly=="white" else "查看供桌"
	if tag=="window" and s.curtain: return "合上窗帘"
	if tag=="phone" and s.ringing>0: return "接电话"
	if tag=="notice" and not s.notice: return ""
	if tag=="offering" and not s.offering: return ""
	if tag=="stain" and not s.stain: return ""
	if tag in ["mirror","tv"] and s.ghosts.has(tag): return ""
	if s.stock.has(tag) and not s.stock[tag] and tag!="offering": return ""
	if tag in ["T02","T03","T04","T08"]: return "读墙上字" if not PowerGridManager.circuits.light else ""
	if tag in s.broken and tag!="table": return ""
	return PROMPT.get(tag,"")

func verb(tag:String)->String:
	var item:=Belt.hand(s)
	if item=="tool":return "清障"
	if item=="dumpling":return "吃掉"
	if not item:return "伸手"
	if s.panel=="boss" and tag=="boss_contract" and item=="money":return "递钱"
	if item=="thermos":
		if tag in ["packet","desk","table"]:return "泡面"
		if tag in ["strip","stain"]:return "倒水"
	if tag=="desk" and s.panel!="boss":return "放下"
	if tag=="mirror" and s.ghosts.has("mirror") and item in ["hot","noodles"]:return "递面"
	if item in ["thermos","hot"] and tag in ["window","mirror"]:return "熏雾"
	if item=="mop" and tag in ["stain","strip"]:return "擦地"
	if item=="driver" and tag=="vent":return "拧开"
	if tag=="altar" and item in ["incense","white","smoke"]:return "上供"
	if tag in ["door","bed","trash"] and item=="money":return "递钱"
	return ""

func interact(tag:String)->void:
	if s.hiding:
		s.hiding=false
		game.cue("closet_move")
		return
	if s.panel=="boss" and tag!="breaker":
		if tag=="altar": use_item(tag)
		return
	match tag:
		"door": game.open_door()
		"breaker":
			s.overlay="power"
			game.cue("grid_panel")
		"tv","radio","phone": game.appliances.open(tag)
		"window":
			s.curtain=not s.curtain
			game.cue("curtain_pull")
			if s.curtain and s.weather=="无风无雨": game.cue("cloth")
		"altar":
			if s.anomaly=="white":
				s.anomaly=""
				game.cue("altar_pull")
			elif Belt.hand(s) in ["incense","white"]: use_item(tag)
			elif Belt.hand(s)=="smoke":game.say("得等烟头慢慢烧起来。","我")
			else: game.say("下头的抽屉好像没锁。","我")
		"bed":
			if s.ghosts.get("bed")=="real":
				game._resolve("bed",true)
			elif s.ghosts.get("bed")=="fake": game.lose("07","bed")
			elif not s.ready:
				s.bedside_list=true
				s.overlay="jobs"
				game.cue("journal_flip")
			elif game.director.next<game.director.waves.size() and s.visitor.is_empty():
				game.knock(game.director.waves[game.director.next])
				game.director.next+=1
			else: game.lie_down()
		"mirror":
			if Belt.hand(s) in ["noodles","hot"]: use_item(tag)
			elif not s.ghosts.has("mirror"): game.say("玻璃上留着几道指印。","我")
		"table":
			s.overlay="calendar"
			s.flipped=false
			s.cal_under=false
			game._read_calendar()
		"wardrobe":
			s.hiding=true
			if s.defense or s.visitor:game.cue("gasp")
			if not PowerGridManager.circuits.light: game.learn("T02")
			game.cue("closet_move")
		"notice":
			if not s.notice: return
			s.overlay="notice"
			if not s.notice.contains("FAKE"): game.complete("notice")
			game.cue("notice_read")
		"thermos","mop","packet","offering":
			if tag=="offering":
				if not s.offering: return
				s.offering=false
			elif not s.stock.get(tag,false): return
			elif tag=="packet" and Belt.hand(s)=="thermos":
				game.say("得稳住壶嘴，慢慢往桶里倒。","我")
				return
			s.stock[tag]=false
			take(Belt.SUPPLY[tag])
			if tag=="packet": s.recipes=true
			if tag in ["thermos","mop","packet"]: game.director.labor(s,tag)
		"desk","altar_drawer","cabinet","bin","coat","pillow":
			s.drawer=tag
			s.overlay="drawer"
			game.cue(SEARCH_SOUNDS[tag])
			if tag=="pillow": game.learn("T01")
		"vent":
			if Belt.hand(s)=="driver": use_item(tag)
			else: game.say("是个十字槽，指甲可拧不动。","我")
		"stain":
			if s.stain: game.say("排插底下全是水。" if s.wet else "泥下面像是刻了几个字。","我")
		"strip": game.say("老电视就接在这根线上。","我")
		"T02","T03","T04","T08":
			if not PowerGridManager.circuits.light: game.learn(tag)

func choose(id:String)->void:
	if s.overlay=="notice" and id=="peel": peel(true)
	elif s.overlay=="calendar" and id=="glass":
		s.cal_under=not s.cal_under
		if s.cal_under: game.learn("T02")
		game.cue("calendar_glass")
	elif s.overlay=="drawer":
		if id=="bin_out" and s.drawer=="bin" and s.bagged:
			s.bagged=false
			game.complete("bin")
			game.cue("bag_out")
			s.overlay=""
		elif id=="old_bill":
			if s.drawer=="altar_drawer": game.learn("T03")
			elif s.drawer=="bin": game.learn("T02")
			else: return
			s.plate_time=4.
			game.cue("notice_read")
		elif id.begins_with("pickup_"):
			var item:=id.trim_prefix("pickup_")
			if item not in Belt.contents(s): return
			if s.drawer=="desk": take(item,0)
			else:
				var key:String=s.drawer+"_"+item
				if item not in ["incense","noodles"]: s.purchased.append(key)
				if item=="incense" and s.items.incense>=3: take(item,0)
				else: take(item,3 if item=="incense" else 1)
				if item=="incense": game.director.labor(s,"incense")
			s.overlay=""
		elif id in ["store_1","store_2","store_3"] and s.drawer=="desk":
			var slot:=int(id.right(1))
			var stored:String=s.slots[slot]
			if Belt.put_away(s,slot):game.cue(PUT_SOUNDS[stored])

func peel(by_hand:bool)->void:
	if not s.notice.contains("FAKE"): return
	s.notice=s.actual_notice
	s.notice_text=RuleNotebook.rules.notices[s.notice].text
	game.learn("T08")
	game.complete("notice")
	if by_hand: RuleNotebook.award(5)
	game.cue("notice_peel")

func hold_seconds(tag:String)->float:
	var item:=Belt.hand(s)
	if item=="thermos" and tag in ["packet","mirror","window","desk","table"]:return 1.15
	if item=="mop" and tag=="stain":return 1.32
	if item=="driver" and tag=="vent":return .72
	if item=="smoke" and tag=="altar":return 1.
	if item=="hot" and tag in ["window","mirror"] and not (tag=="mirror" and s.ghosts.has("mirror")):return .62
	return 0.

func charge(tag:String,dt:float)->bool:
	var item:=Belt.hand(s)
	var seconds:=hold_seconds(tag)
	if seconds>0.:
		var key:=item+"/"+tag
		if key!=_hold_key:
			cancel()
			_hold_key=key
			_serial+=1
			game.effect.emit("hold_audio",["start",_serial,HOLD_SOUNDS[item],tag])
		_held+=dt
		s.hold=clampf(_held/seconds,0.,1.)
		s.pouring=item=="thermos"
		if _held<seconds: return false
	_release("finish")
	use_item(tag)
	return true

func use_item(tag:String)->void:
	var item:=Belt.hand(s)
	if item=="tool": game.fire(tag); return
	if item=="dumpling":
		if s.panel=="boss":
			game.effect.emit("boss_heal",null)
			return
		elif s.panel=="play" and not s.ate and s.night!=7:
			Belt.spend(s,item)
			s.ate=true
			game.say("还是热的。今晚能睡个踏实觉了。","我")
		else: return
		game.cue("eat_dumpling")
		return
	if s.panel=="boss":
		if tag=="altar" and item in ["smoke","incense"]: game.effect.emit("boss_use",tag)
		elif tag=="boss_contract" and item=="money": game.effect.emit("boss_offer",item)
		return
	if not item:
		interact(tag)
		return
	if tag=="desk" and item!="thermos":
		if Belt.put_away(s,s.selected):game.cue(PUT_SOUNDS[item])
		return
	if item in ["mop","thermos"] and (tag=="strip" or (tag=="stain" and s.wet)) and PowerGridManager.circuits.tv:
		if item=="mop" and tag=="stain": RuleNotebook.award(15)
		s.accident=true
		game.lose("12","strip")
	elif item=="thermos" and tag in ["packet","desk","table"]:
		if s.stock.packet:
			s.stock.packet=false
			take("hot")
		elif Belt.has(s,"noodles"):
			var slot:=Belt.index_of(s,"noodles")
			Belt.spend(s,"noodles")
			take("hot",1,slot)
		else:
			game.say("桌上没干面了。","我")
			return
		s.brewed=true
		s.recipes=true
		game.cue("cup_filled")
		game.director.labor(s,"brew")
	elif tag=="mirror" and s.ghosts.has("mirror") and item in ["hot","noodles"]:
		if s.ghosts.mirror=="fake": game.lose("08","mirror")
		elif item=="noodles":
			game.cue("dry_refused")
			RuleNotebook.award(8)
			game.say("让我干嚼调料包？好歹给口热水啊！","周明")
		else:
			Belt.spend(s,item)
			game.cue("serve_hot")
			game._resolve("mirror",true,false)
			game.say("汤真香。今晚睡前"+Sleep.label(Sleep.requirement(s))+"，准没错。","周明")
			game.complete("supper")
	elif item in ["thermos","hot"] and tag in ["mirror","window"]:
		if tag=="window" and not s.curtain:
			game.say("窗帘还没拉开。","我")
			return
		s.steam=tag
		s.steam_left=10.
		game.effect.emit("at",["fog_bead",tag])
		game.learn("T05" if tag=="mirror" else "T06")
		RuleNotebook.award(1)
		if item=="hot" and (tag=="mirror" or tag=="window" and "mirror" in s.broken): game.complete("supper")
	elif item=="mop" and tag=="stain" and s.stain:
		s.stain=false
		s.wiped=true
		game.learn("T07")
		game.complete("floor")
		game.cue("mop_lift")
	elif item=="driver" and tag=="vent":
		s.vent_open=true
		game.learn("T09")
		game.learn("T04")
		game.cue("vent_release")
	elif item=="money" and tag in ["trash","door"] and s.trash=="qr":
		Belt.spend(s,item)
		game.cue("paper_offer")
		RuleNotebook.award(7)
		game.door.clear("面额太大，找不开！")
	elif item=="money" and tag=="bed" and s.ghosts.get("bed")=="fake":
		Belt.spend(s,item)
		game.cue("paper_offer")
		RuleNotebook.award(7)
		game._resolve("bed",false)
		game.effect.emit("at",["coin_change","bed"])
	elif item in ["incense","white","smoke"] and tag=="altar":
		_offer(item)
	else: game.cue("cloth")

func _offer(item:String)->void:
	if item=="white":
		Belt.spend(s,item)
		PowerGridManager.blackout()
		game.cue("altar_cut")
		s.accident=true
		return
	if not PowerGridManager.circuits.altar:
		game.say("香炉没亮。","我")
		return
	var from_bed:bool=s.bed_gift
	if not Belt.spend(s,item): return
	game.cue("altar_tap")
	if item=="smoke":
		if from_bed: RuleNotebook.award(13)
		PowerGridManager.bless()
	else: PowerGridManager.offer()

func smash(tag:String)->bool:
	if tag in s.bricks and not PowerGridManager.circuits.light:
		s.bricks.erase(tag)
		game.effect.emit("at",["brick_chip",tag])
		s.broken.append(tag)
		var drop:Array=BRICKS[tag]
		game.learn(drop[0])
		take(drop[1])
		if tag not in s.opened: s.opened.append(tag)
		if s.opened.size()==3: RuleNotebook.award(2)
	elif tag=="trash" and s.trash in ["qr","ads"]: game.door.clear()
	elif tag=="notice" and s.notice.contains("FAKE"): peel(false)
	elif tag=="stool" and s.anomaly=="stool" or tag=="table" and s.anomaly=="wire":
		s.broken.append(tag)
		s.anomaly=""
		game.effect.emit("at",["furniture_split",tag])
	else: return false
	return true
