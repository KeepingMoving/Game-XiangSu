extends RefCounted
## Physical verbs. Evidence never consumes a belt slot.
const Favors:=preload("res://scripts/story/favors.gd")
const Kit:=preload("res://scripts/story/story_kit.gd")
const B:=preload("res://scripts/story/almanac.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")
const Supper:=preload("res://scripts/story/supper.gd")
const PICKUP:={"thermos":"take_flask","noodles":"take_noodles","mop":"take_mop","driver":"take_driver",
	"tape":"take_tape","money":"take_paper_money","smoke":"take_carton","incense":"take_incense","white":"take_incense","dumpling":"take_bowl"}
const VERBS:={"door":"查看防盗门","table":"圆桌 · 老黄历与玻璃板","cup":"轻敲搪瓷杯","shoes":"查看拖鞋",
	"stool":"检查红凳","stool2":"检查红凳","thermos":"拿暖水瓶","packet":"拿干泡面","mop":"拿拖把",
	"bed":"坐到床沿","pillow":"掀开枕头","window":"拉窗帘","radio":"调床头收音机",
	"coat":"摸风衣口袋","wardrobe":"查看衣柜","bin":"翻垃圾桶","notice":"核对物业通告",
	"breaker":"电表箱 · 三路电闸","desk":"书桌 · 寄存和取回","vent":"查看通风口","mirror":"看穿衣镜",
	"tv":"看电视","cabinet":"拉开杂物门","strip":"检查排插","altar":"查看供桌","altar_drawer":"打开香抽屉",
	"phone":"拿起听筒","stain":"查看脚印","offering":"拾起热饺子","trash":"看门垫","mat":"检查门垫",
	"brick1":"松动的墙砖","brick2":"焦黑的墙砖","brick3":"空心的墙砖","receipt":"掀开玻璃板",
	"T02":"读衣柜刻字","T03":"读屋顶字迹","T04":"读电视旁的字","T08":"读门链背板"}
const GLOW:={"T02":[4,"床架的漆上拓着个手印，小指少半截指甲。"],"T03":[3,"关爷糊了脸，我那本账竟多出一笔蓝字。"],"T04":[2,"戏少掉十秒，桌边却多出一双筷子。"],"T08":[1,"有人在锁扣上练过签名，最后两笔越写越像我。"]}

# The general appliance target includes the bezel and accepts aim assist.
# For supper only the first physical contact with the guest can be served.
static func focus(s:Dictionary,aim:Dictionary,eye:Vector3,reach:float)->Dictionary:
	if aim.mark=="tv_guest":
		aim.item="tv_guest"
		aim.use="tv" if eye.distance_to(aim.point)<=minf(reach,Supper.REACH) and Supper.can_feed(s) else ""
	elif s.event=="drama" and aim.use=="tv":aim.use=""
	return aim

static func prompt(s:Dictionary,tag:String)->String:
	if tag not in VERBS:return ""
	if s.night==7 and tag not in ["table","receipt","door","phone","desk","cup","shoes","stool","stool2","mirror","radio"]:return ""
	if tag in GLOW and (s.circuits.light or s.night<GLOW[tag][0]):return ""
	if tag.begins_with("brick") and not can_clear(s,tag):return ""
	if tag=="door":
		if s.night==7:return "回到圆桌查房"
		if s.visitor:return "查看猫眼"
	if tag=="bed" and s.event=="sun":return "看向床底"
	if tag=="tv":
		if s.get("supper_left",0.)>0.:return ""
		if s.event=="drama":return "递热面" if Supper.can_feed(s) else ""
	if tag=="altar" and s.cover:return "看蒙布的供桌"
	if tag=="altar_drawer" and s.cover:return ""
	if tag=="trash" and s.offering:return "拾起热饺子"
	if tag=="stain" and not s.stain:return ""
	if tag in s.stock and not s.stock[tag]:return ""
	if tag=="offering" and not s.offering:return ""
	if tag=="notice" and not s.notice:return ""
	return VERBS[tag]

static func duration(s:Dictionary,tag:String)->float:
	if s.hand=="mop" and tag=="stain":return 1.2
	if s.hand=="driver" and tag=="vent":return 1.25
	if s.hand in ["thermos","hot"] and tag in ["mirror","window"]:return .85
	if s.hand=="incense" and tag in ["altar","altar_drawer"]:return .48
	if s.hand in ["thermos","noodles"] and Bag.has(s,"noodles") and Bag.has(s,"thermos"):return 1.
	return 0.

static func foley(item:String)->String:
	return {"mop":"mop_stain","driver":"vent_turn","incense":"offer_rub","hot":"fog_glass"}.get(item,"pour_flask")

static func item_hint(s:Dictionary,tag:String)->String:
	if tag=="tv_guest":return ""
	if s.hand=="mop" and tag=="stain":return "长按拖干"
	if s.hand=="driver" and tag=="vent":return "长按拧开"
	if s.hand in ["thermos","hot"] and tag in ["mirror","window"]:return "长按熏玻璃"
	if s.hand in ["incense","white"] and tag.begins_with("altar"):return "供香"
	if s.hand in ["thermos","noodles"] and Bag.has(s,"noodles") and Bag.has(s,"thermos"):return "长按冲泡"
	if s.hand=="dumpling":return "吃饺子"
	if s.hand=="tool" and can_clear(s,tag):return "清除"
	return ""

static func interact(g,tag:String)->void:
	var s:Dictionary=g.s
	var n:int=s.night
	if s.hiding:
		s.hiding=false
		g.fx("closet_move","wardrobe")
		return
	if prompt(s,tag)=="":return
	match tag:
		"door":
			if n==7:g.Court.begin(g)
			elif s.visitor:g.Door.open(g)
			else:
				g.fx("door_handle","door")
				g.show("chain","防盗门","门链背后的铁皮上，密密地划着一道道正字。",[["chain","解开门链" if s.locked else "扣紧门链"],["look","看一眼楼道"],["close","离开"]],"四栋　/　404")
		"cup":g.Door.cup(g)
		"shoes":
			g.fx("clothes","door")
			if n<2:g.hint("鞋尖一双双朝着床，我数了两遍。五双。")
			elif not g.has("shoes"):g.show("shoes","鞋尖又朝里了","一张泛黄的纸露在鞋底外面。",[["right","把鞋尖摆朝门外"],["close","不碰"]])
			else:g.read_note("鞋底的押条",s.proof.milk[1])
		"table","receipt":table(g)
		"stool","stool2":
			if s.fifth:
				g.show("stool","地上只有四个积灰圈","我沿着凳脚数过去，数到第五条。指甲一刮，沾了一手蓝。",[["peel_leg","揭开纸边"],["close","先放着"]])
			elif n==6 and not s.moved:
				g.show("stool","红塑料凳","凳子四条腿，刚好落进四个灰圈。门槛旁还有块空地方。",[["move","挪到门边"],["close","先放着"]])
			else:g.hint("四个凳脚，四个灰圈。"+("凳子已经挪到门边。" if s.moved else ""))
		"thermos","packet","mop":
			g.take("noodles" if tag=="packet" else tag)
		"cabinet","coat","altar_drawer","desk":drawer(g,tag)
		"stain":g.hint("黑脚印还没干。")
		"strip":
			var info:="排插边是湿的。电线泡在水里。" if s.wet else "排插已干。靠墙有双脚印，到电视柜就断了。"
			g.show("strip","老式排插",info,[["plug","按下试电开关"],["close","不碰它"]])
		"bin":
			if s.bagged:g.hint("纸壳摊平叠好了。罗师傅还在算斤两。");return
			g.fx("search_bin","bin")
			var line:="纸盒展平能卖两毛！谁又把汤倒纸上了？" if n!=6 else "二〇一二年十一月九号。我媳妇来了三趟，她说非本人不退。那九百块，我叫罗大勇，记我名下。"
			if n>=2:
				g.mark("audit_joke")
				g.Diary.teatime(g)
				g.proof("bill","旧缴费单","四栋居民用电，缴款人罗大勇。背面写着一斤纸壳的价钱。")
			if n==6:
				g.mark("luo")
				g.proof("luo","罗大勇的证言",line)
			if n>=2:g.speak("luo",line)
			g.show("bin","厨余和旧报纸" if n<2 else "罗师傅的废品账",line if n>=2 else "几只泡面盖，外加一摞捆得整整齐齐的旧报纸。",[["bag","打包清走"],["close","放回去"]],"衣柜旁")
		"notice":
			g.fx("notice_read","bin")
			if s.notice.begins_with("NTC_FAKE"):g.show("notice","物业通告",B.RED_NOTICE,[["peel","沿翘边揭开上层"],["keep_notice","抄下这张"],["close","放回去"]],"代章　/　四栋")
			else:g.read_note("蓝圆凹章",B.POWER[n],"业委会　原件")
		"window":
			if n==5 and not g.has("towel") and not g.has("warn"):
				g.show("draft","晾衣绳","雨水从窗框里渗进来。外头的衣裳全湿透了，屋里晾着的那条毛巾倒还干着。",
					[["curtain","拉窗帘"],["cloth","取下干毛巾"],["close","松手"]],"窗边　/　旧衣架")
				return
			s.curtain=not s.curtain
			g.fx("curtain_pull","window")
			g.hint(("雨棚上还在滴水。雨已经停了。" if n==1 else s.weather+"。窗外四层楼，屋顶还有一盏灯。") if s.curtain else "拉上窗帘。")
		"radio":g.Media.radio(g,s.radio if s.radio!=404 else 0)
		"tv":
			if s.event=="drama":Supper.feed(g)
			else:g.Media.tv(g)
		"phone":g.Media.phone(g)
		"wardrobe":
			g.fx("closet_move","wardrobe")
			g.show("wardrobe","旧衣柜","风衣从袖口磨出一道白边。"+("主灯亮着，柜门合不拢。" if s.circuits.light else ""),[["search_coat","摸风衣口袋"],["hide","躲进衣柜","",not s.circuits.light],["close","离开"]])
		"pillow":
			g.fx("lift_pillow","bed")
			if n<5:g.hint("枕套里有纸。封线还没脱，先别扯破。")
			else:
				g.proof("drawing","五〇四楼层草图","四楼往上十二级，水箱左侧有床、灯、奶瓶架。门牌 504，住户陈福来。")
				g.read_note("枕下草图",s.proof.drawing[1],"四栋　/　手绘")
		"mirror":mirror(g)
		"altar":
			if s.cover:g.hint("旧布垂到抽屉上。右下角一根红线，快垂到地上了。")
			else:
				var line:="关爷的眉眼糊成了一团。香炉边落满白灰。" if s.veil else ("香炉没通电。" if not s.circuits.altar else "三炷香已上 %d 炷。"%s.incense)
				if g.Door.available(g,"clear") and s.visitor:line+=("灯影裂成两道，香灰齐断。" if s.visitor.fake else "红灯稳，香灰一长两短。")
				g.read_note("红布内侧的绣字",line+"\n"+B.BEFORE,"供桌　/　守夜人")
		"bed":bed(g)
		"breaker":g.fx("grid_panel","grid");grid(g)
		"vent":
			if s.vent_open:g.read_note("通风口","只剩两枚锈螺钉，裁纸的毛边还粘在铁皮上。")
			elif n<4:g.hint("通风口的百叶上积了一层灰。")
			else:g.hint("四角的螺钉松了，缝里夹着纸屑。")
		"brick1","brick2","brick3":brick(g,tag)
		"offering","mat","trash":mat(g)
		_:if tag in GLOW:g.hint(GLOW[tag][1])

static func table(g)->void:
	var s:Dictionary=g.s
	g.fx("calendar_glass","table")
	var rows:Array=[["diary","翻到背面"],["handover","掀玻璃板"],["cup","敲搪瓷杯"]]
	if s.night==6 and "red" in s.proof:rows.insert(1,["align","叠上那张红票"])
	if s.night==7 and Favors.all_pages(g):rows.insert(1,["letter","拼起六道裁口"])
	rows.append(["close","放下"])
	g.show("table","幸福小区",g.book.daily[s.night],rows,"圆桌　/　"+B.NIGHTS[s.night][0])

static func drawer(g,tag:String)->void:
	var s:Dictionary=g.s
	var n:int=s.night
	s.drawer=tag
	var title:String={"cabinet":"电视柜的杂物门","coat":"风衣口袋","altar_drawer":"供桌下层","desk":"书桌"}[tag]
	var rows:Array=[]
	var list:Array=[]
	var body:=""
	match tag:
		"cabinet":
			g.fx("cabinet_slide","cabinet")
			if n>=2 and not s.items.driver and not (n==2 and g.has("loan")):list.append("driver")
			if not g.has("tool_found"):list.append("tool")
			if n>=2 and not s.items.smoke and not g.has("carton"):list.append("smoke")
			if n>=3 and g.has("loan"):body="起子柄上多了一圈带花的布。"
		"altar_drawer":
			g.fx("altar_slide","altar")
			body="红香用纸扎作一束。旁边的白香上留了半枚指纹。"
			if not s.items.incense and s.incense<3:list.append("incense")
			if not s.items.white:list.append("white")
			rows.append(["wage","展开压在抽屉底的工资单"])
		"coat":
			g.fx("search_coat","coat")
			if n<3:body="衣袖缝死了，里面有个细细的硬物。"
			else:
				if not g.has("pencil"):
					g.mark("pencil")
					g.proof("pencil","断蓝铅笔芯","从旧风衣袖口抖出的半截铅笔芯，断口一高一低。")
				body="断铅笔芯已夹进手账。口袋里还沾着蓝粉。"
				if not g.has("found_tape"):list.append("tape")
				if not g.has("banknote"):list.append("money")
		"desk":
			g.fx("search_desk","desk")
			list=Bag.stowed(s)
			body="换下的东西寄存在这里。取回时，优先用空格。"
			if n>=6:rows.append(["ledger","依页码拼旧账"])
			if n==7:rows.push_front(["supplement","查看补签与退租协议"])
			for i:int in range(1,4):
				var item:String=s.slots[i]
				var action:="stow" if i==s.selected and item else "stow_"+str(i)
				var caption:="放下  "+str(s.item_names[item]) if item else "空"
				rows.append([action,caption,"",not item.is_empty()])
	for key:String in list:rows.append(["take_"+key,("取回" if tag=="desk" else "拿起")+s.item_names[key]+(" × 3" if key=="incense" and tag!="desk" else "")])
	rows.append(["close","合上"])
	g.show("drawer",title,body if body else ("已经空了。" if rows.size()==1 else "门轴转了半圈，卡了一下。"),rows,"四栋　/　404")

static func mat(g)->void:
	var s:Dictionary=g.s
	if s.offering:
		s.offering=false
		g.take("dumpling")
		g.bond("wang")
		g.mark("towel")
		g.proof("share","饺子摊平摊条","八个，十二块。收陆师傅八毛，余下的陈叔、小刘、张强几家平摊。碗没豁口，底下还兜着条干毛巾。")
		g.read_note("碗底垫着一张纸",s.proof.share[1],"明天还有")
	elif s.trash:
		if Favors.on_mat(g):return
		var name:String={"ads":"代领单","pink":"粉色招聘单","qr":"绿色收款码"}[s.trash]
		g.show("mat",name,"纸张一直压在门缝下面。",[["sign","拿起来"+("扫码" if s.trash=="qr" else "签字")],["reject","用脚尖推回去"]])
	else:g.hint("门垫干干净净，没有人进来过。")

static func mirror(g)->void:
	var s:Dictionary=g.s
	if s.ghosts.get("mirror")=="real":
		g.show("mirror","穿衣镜　·　周明","白衬衫，鱼纹睡裤。镜里那人捧着一碗冒热气的面，对着镜框挤出一个笑。",[["rehearse","等他吃完，陪他练一次面试"],["feed","把热面递过去","",Bag.has(s,"hot")],["close","让他安静吃面"]])
	elif s.ghosts.get("mirror")=="fake":
		g.show("mirror","穿衣镜","它歪着脖子笑，齿缝一格格错开。碗底干净得能照见灯泡。",[["feed","把热面递过去","",Bag.has(s,"hot")],["clear_mirror","抹掉雾，转开视线"],["close","先离开"]])
	else:g.hint("镜子里，我身后的红凳像刚坐过人。")

static func can_rest(s:Dictionary)->bool:
	# No penalty for an unvisited door or an unread page. An accepted
	# timed encounter keeps its clock until the actual decision.
	return s.night<7 and s.event!="drama" and not (s.visitor and s.visited and s.visit_time>0.)

static func bed(g)->void:
	var s:Dictionary=g.s
	if s.event=="sun":
		g.show("bed","床底递来一只盒子","红白纸盒磕了下床腿。托着它的手张开了五根指头，小指甲缺了一角。",[["meter","看抄表记录"],["accept","接下纸盒"],["decline","把盒子轻轻推回去"],["close","起身"]],"铁架床　/　02:32")
		return
	var rows:Array=[["close","起身"]]
	if can_rest(s):rows.push_front(["sleep","拉被躺下"])
	var clue:="床栏上绕着一截红白相间的包装纸。"
	if s.night>=3:clue="床底传来一声轻咳，像有人清了清嗓子。"
	if s.event=="drama":clue="荧光隔着被子，一明一灭。"
	elif s.visitor:clue="楼道的感应灯还亮着。"
	g.show("sleep","铁架床",clue,rows,"床沿　/　"+s.clock)

static func grid(g)->void:
	var s:Dictionary=g.s
	var rows:Array=[]
	for k:String in ["light","tv","altar"]:
		var word:String={"light":"主灯","tv":"电视","altar":"电子香炉"}[k]
		rows.append(["power_"+k,word+"　　 "+("通电" if s.circuits[k] else "断电"),"",k!="altar" or not s.cover])
	rows.append(["close","关上电表箱"])
	g.mark("meter_seen")
	var message:="首晚试电不限。" if s.night==1 else "同时至多接通两路。"
	if s.cover:message+="第三路缠着红布。"
	if s.warning:message+="\n"+s.warning
	g.show("grid","民 404　·　2188",message,rows,"右墙　/　电表箱")

static func toggle(g,key:String,manual_click:bool=true)->void:
	var s:Dictionary=g.s
	if not key in s.circuits or key=="altar" and s.cover:return
	s.warning=""
	var c:Dictionary=s.circuits
	if key=="tv" and s.event=="drama":
		s.warning="闸柄自己弹了回来。"
		g.fx("tv_shiver","tv")
		return
	if not c[key] and c.values().count(true)>=s.grid_limit:
		g.fx("grid_overload","grid")
		g.tension(10)
		s.warning="保护开关弹回。先断掉另一路。"
		g.hint(s.warning)
		return
	if manual_click:g.fx("grid_toggle","grid")
	c[key]=not c[key]
	s.altar_last=key=="altar" and not c.altar and not c.light and not c.tv
	if key=="tv":
		g.fx("tv_on" if c.tv else "tv_off","tv")
		s.snow_exposure=0.
		if not c.tv:
			g.speak("","","stop")
	if key=="altar" and not c.altar and s.night in [3,4,6] and s.incense>0:
		s.veil=true
		s.altar_level=2
		s.incense=0
		s.warning="香断了。手账上多了一层蓝墨。"
		g.fx("altar_cut","altar")
	if key=="light" and c.light and s.radio==404:s.radio=0

static func sleep(g)->void:
	var s:Dictionary=g.s
	if not can_rest(s):return
	# Only an action the tenant already took can create a present danger.
	if not s.locked:
		g.fail("门禁失守","门链还挂在一旁。","半夜有人轻轻推开了门，像回自己家一样。")
		return
	if s.ghosts.get("mirror")=="fake":
		g.fail("镜里的空碗","玻璃里那只空碗还在等。","灯一灭，筷子就在枕边响了。")
		return
	g.speak("","","stop")
	g.fx("lie_down","bed")
	g.mode("sleep")
	g.later(1.45,"morning_alarm","clock")

static func can_clear(s:Dictionary,tag:String)->bool:
	if Bag.hand(s)!="tool" or not Kit.available(s):return false
	if tag.begins_with("brick"):
		return not s.circuits.light and tag in s.bricks and tag not in s.opened
	if tag=="mirror":return s.ghosts.get("mirror")=="fake"
	return tag=="trash" and not s.offering and s.trash in ["pink","qr"]

static func brick(g,tag:String)->void:
	var s:Dictionary=g.s
	if not can_clear(s,tag) or not Kit.spend(s):return
	s.opened.append(tag)
	s.broken.append(tag)
	g.fx("brick_chip",tag)
	match tag:
		"brick1":
			g.proof("slip","陆明的短笺","我是零三，你是零四。四个凹点，只剩四下。对不起，柜里那东西我也没敢多碰。")
			g.mark("shield")
			g.read_note("给零四号",s.proof.slip[1],"床尾砖　/　2B 铅笔")
		"brick2":
			g.proof("burn","焦黑旧账　13—14 页","老李，二十。陈叔，四十。高利贷于 2012 年 11 月 8 日结清。次日，罗家九百不退。")
			g.proof("red","孙建国的双面红票","正面签收，背面压着另一行字。票角的油渍，恰好和桌上的玻璃缺口一样大。")
			g.read_note("两页焦黑的账纸",s.proof.burn[1]+"\n"+s.proof.red[1],"电视柜右侧")
		"brick3":
			g.proof("cassette","半张标签　·　.4","孙建国　2005 年冬。带子好好的，压带轮不见了。")
			g.take("money")
			g.read_note("旧磁带和一叠冥币",s.proof.cassette[1],"供桌左侧")
	if s.opened.size()==3:g.award(9)

static func apply(g,tag:String)->void:
	var s:Dictionary=g.s
	var item:String=Bag.hand(s)
	# Only the interaction control hands it over. A generic "wrong item"
	# response to the use button would contradict the actual offer.
	if s.event=="drama" and item=="hot" and tag in ["tv","tv_guest"]:return
	if item=="thermos" and tag in ["mirror","window"]:
		s.steam=tag
		s.steam_left=5.
		g.hint("雾里浮出一行字。" if tag=="mirror" else "窗台上留着两瓶牛奶的圆印。")
	elif item in ["thermos","noodles"] and Bag.has(s,"noodles") and Bag.has(s,"thermos"):
		var pos:=Bag.index_of(s,"noodles")
		Bag.spend(s,"noodles")
		Bag.take(s,"hot",1,pos)
		g.fx("cup_filled")
		s.toast_left=0.
	elif item=="mop" and tag=="stain" and s.stain:
		g.hint(B.INK[s.dirt],5.)
		s.ink_floor=B.INK[s.dirt]
		s.dirt+=1
		s.wiped=true
		if s.night==3 and s.cover:
			s.cover=false
			g.fx("altar_pull","altar")
			g.proof("cloth","红布内侧刺绣",B.BEFORE)
			g.note("我","拖把勾住了旧红布。布底下，站着一位没点香的关二爷。","tenant",6.)
		if s.dirt>=3:
			s.stain=false
			s.wet=false
			g.done("floor")
	elif item=="hot" and tag in ["mirror","window"]:
		s.steam=tag
		s.steam_left=5.
		if tag=="mirror":
			g.done("supper")
			if s.night==1 and Bag.spend(s,"hot"):
				g.fx("slurp","mirror")
				g.proof("steam","镜框上的铅笔拓印","玻璃起雾时，奶瓶留下的两道圆圈中间浮出三个字：陈福来。另一头还印着个歪鞋跟。")
			elif s.night in [3,5] and not s.spared:
				s.ghosts.mirror="real" if s.night==3 else "fake"
				g.fx("mirror_turn" if s.night==3 else "mirror_empty","mirror")
				g.hint("雾里多了一张脸。")
			else:g.hint("镜框上的水珠向上滚了一小截。")
		else:g.hint("雾里露出两只奶瓶的印子。窗台上刻着一个孙字。")
	elif item in ["incense","white"] and tag in ["altar","altar_drawer"] and not s.cover:
		if not s.circuits.altar:g.hint("香炉没有通电。");return
		if item=="white":
			Bag.spend(s,item)
			s.circuits={"light":false,"tv":false,"altar":false}
			s.incense=0
			s.veil=true
			s.altar_level=2
			g.tension(22)
			g.fx("altar_fault","altar")
			g.hint("白香刚碰到铜炉，整间屋子就黑了。",6.)
		elif s.incense<3:
			Bag.spend(s,item)
			s.incense+=1
			g.fx("altar_tap","altar")
			if s.incense==3:
				s.veil=false
				s.altar_level=0
				g.done("altar")
				if s.night==3:g.award(8)
				g.mark("guan")
				g.fx("altar_restored","altar")
				g.note("关二爷","小兄弟，替关某打听打听。欠薪二十年，劳动仲裁还管不管用？","altar",7.)
			else:g.hint("香炉里已经有 %d 炷红香。"%s.incense)
	elif item=="driver" and tag=="vent" and s.night>=4 and s.night<7 and not s.vent_open:
		s.vent_open=true
		s.seal=2
		g.mark("vent")
		g.proof("ledger","王桂兰旧账　1—12 页","二〇〇三，王姐给下岗工人免半个月房租。二〇〇四，修电视的孙师傅不收街坊钱，给小满每天多订两瓶鲜奶。\n二〇〇五，天台违建失火，罚三万，利滚到六万八。")
		g.proof("half","合同残页与两枚退回印签","下联“本人自愿留房，以工抵扣，期满自动续租”。签字线低了一行。")
		g.fx("vent_release","vent")
		if s.night==4:g.award(7)
		g.read_note("通风口里的牛皮纸包",s.proof.ledger[1]+"\n"+s.proof.half[1],"陆明封存　/　退回印签 × 2")
	elif item=="dumpling":
		Bag.spend(s,item)
		g.fx("eat_dumpling")
		g.tension(-18)
		g.hint("一碗八个。真的没有韭菜。")
	elif item=="tool" and tag.begins_with("brick"):brick(g,tag)
	elif item=="tool" and tag=="mirror" and can_clear(s,tag) and Kit.spend(s):
		g.fx("glass_stress","mirror")
		s.ghosts.erase("mirror")
		s.spared=true
		g.hint("裂纹只留在那张笑脸上。")
	elif item=="tool" and tag=="trash" and can_clear(s,tag) and Kit.spend(s):
		s.trash=""
		g.fx("chips","door")


static func act(g,id:String)->void:
	var s:Dictionary=g.s
	if s.page=="draft":
		Favors.act(g,id)
		return
	if id=="take_tool":
		if s.page=="drawer" and s.drawer=="cabinet" and Kit.discover(s):
			g.fx("desk_setdown","cabinet")
			g.dismiss()
		return
	if id.begins_with("take_"):
		var k:=id.substr(5)
		if s.drawer=="desk":g.take(k,0)
		else:
			g.take(k,3 if k=="incense" else 1)
			if k=="smoke":g.mark("carton")
			if k=="tape":g.mark("found_tape")
			if k=="money":g.mark("banknote")
		g.dismiss()
		return
	if id.begins_with("power_"):
		toggle(g,id.substr(6))
		grid(g)
		return
	match id:
		"sleep":sleep(g)
		"chain":
			s.locked=not s.locked
			g.fx("door_chain" if s.locked else "door_unchain","door")
			g.hint("门链扣紧了。" if s.locked else "门链悬在门框上。")
			g.dismiss()
		"look":g.read_note("楼道","楼道灯暗了。铁门始终没有打开。")
		"right":
			g.mark("shoes")
			g.proof("milk","五〇四鲜奶押条","每日两瓶。五〇四，陈福来。最后一个“来”字，收笔往上拐。")
			g.read_note("鞋尖朝外",s.proof.milk[1],"鞋底　/　鲜奶押条")
		"cup":g.dismiss();g.Door.cup(g)
		"table":table(g)
		"diary":
			g.fx("calendar_flip","table")
			g.mark("read"+str(s.night))
			g.done("calendar")
			g.show("diary","陆明",g.book.diary[s.night],[["table","翻回正面"],["close","放下"]],B.NIGHTS[s.night][0])
		"handover":
			g.mark("handover")
			g.read_note("404 室短住交接联","\n".join(g.book.handover),"幸福小区　/　四栋","table")
		"letter":
			g.proof("letter","裁口夹信",B.LETTER)
			g.fx("calendar_flip","table")
			g.read_note("零四号，急件",B.LETTER,"六道裁口　/　台历夹信","table")
		"ledger":
			if "ledger" in s.proof and "burn" in s.proof:
				g.proof("whole","王桂兰的十四页账","2003—2004　免租、订奶。2005　罚款三万，欠款六万八。\n第十三页　老李二十，陈叔四十。2012 年 11 月 8 日债清。\n第十四页　11 月 9 日，罗妻来领九百，非本人不退，当天招租。上周五，陆明出事前一天，王桂兰已贴好新广告。")
				g.read_note("账本摊平了",s.proof.whole[1],"书桌　/　14 页")
			else:g.read_note("缺页","断在第十二页。油墨里混着一丝焦味。")
		"supplement":
			g.mark("supplement")
			g.read_note("补签 / 退租协议","今收到押金玖佰元整。\n签名处　＿＿＿＿＿\n纸背摸起来硌手，右下角让一只拇指按得发亮。","王桂兰　/　周日")
		"align":
			g.fx("calendar_glass","table")
			g.proof("aligned","孙建国的错行红票","上联　本人已领回押金玖佰元。\n下联　本人自愿留房，以工抵扣，期满自动续租。\n相同的签名，在下联正好低了一行。")
			if g.has("tape"):g.award(12)
			g.read_note("压在玻璃板下的两联",s.proof.aligned[1],"本人押金联 × 孙建国红票","table")
		"stow","stow_1","stow_2","stow_3":
			var chosen:int=s.selected
			var slot:int=chosen if id=="stow" else int(id.right(1))
			if s.drawer=="desk" and Bag.put_away(s,slot):
				Bag.select(s,chosen)
				g.fx("desk_setdown","desk")
				drawer(g,"desk")
		"search_coat":drawer(g,"coat")
		"wage":
			g.proof("wage","守夜人工资单","关某，应卯二十年。应发一栏填得密密麻麻，实发一栏全是横线。")
			g.read_note("关某的工资单",s.proof.wage[1],"未结　/　香炉底")
		"hide":
			s.hiding=true
			g.dismiss()
			g.hint("柜门合上了。")
		"peel_leg":
			s.fifth=false
			s.anomaly=""
			g.fx("notice_peel","stool")
			g.award(10)
			g.read_note("第五条凳腿","揭开的复写纸又薄又蓝。四条腿，正好落在四个灰圈里。")
		"move":
			g.Door.seat(g)
			g.dismiss()
		"plug":
			if s.wet and s.circuits.tv:
				g.fx("strip_fault","strip")
				g.fail("带水试电","积水浸过了通电的排插。","屋里所有的灯一起暗了。最后亮起来的是门下那张收据。")
			else:g.hint("开关弹回原位。");g.dismiss()
		"bag":
			g.done("bin")
			s.bagged=true
			g.fx("bag_out","bin")
			g.dismiss()
		"keep_notice":
			g.proof("coupon"+str(s.night),"四栋节电联　"+B.NIGHTS[s.night][0],B.RED_NOTICE)
			g.fx("paper_offer","bin")
			g.dismiss()
		"peel":
			s.notice="NTC_REAL"
			s.notice_text=B.POWER[s.night]
			g.done("notice")
			g.fx("notice_peel","bin")
			if s.night==4:g.proof("blue407","四〇七号双联通告","红色长方代章压在蓝圆凹章上。蓝章原文：四〇七号，只留香炉。")
			g.read_note("业委会通告",B.POWER[s.night],"右下角　/　蓝圆凹章")
		"meter":g.read_note("民用表　2188","四〇四民用表。\n纸边留下一枚带着红漆的指纹。","床沿")
		"accept","decline":
			if id=="accept":
				g.bond("bed")
				g.mark("sun")
				g.take("smoke")
				g.proof("box","红白盒上的名字","电视修理，孙建国。侧面画了两瓶鲜奶。")
			g.fx("bed_token","bed")
			g.finish_event()
			if id=="accept":g.note("孙建国","老弟，给你。见着我闺女，让她慢点下楼。","bed")
		"clear_mirror":
			s.ghosts.erase("mirror")
			s.spared=true
			g.fx("mirror_turn","mirror")
			g.dismiss()
		"feed","rehearse":
			if s.ghosts.get("mirror")=="fake":
				g.fail("镜中空碗","把热面递给了空碗歪颈的倒影。","他终于有东西吃了。你站进玻璃里，等下一位租客。")
				return
			if id=="feed":Bag.spend(s,"hot")
			s.spared=true
			g.bond("mirror")
			g.mark("interview")
			s.ghosts.erase("mirror")
			g.Diary.teatime(g)
			g.fx("mirror_meal","mirror")
			var words:="HR 说，周明，你的上半身很适合我们公司。我一高兴，站起来拿充电器，忘了关摄像头。她说，下半身那两条鱼，也挺有活力。"
			g.read_note("模拟面试",words,"周明　/　白衬衫和鱼纹睡裤")
			g.speak("mirror",words)
		"sign":
			g.fail({"ads":"住户代签","pink":"终身入职","qr":"代缴成功"}.get(s.trash,"住户代签"),"来件并非本人所有。","门底那张纸被人抽走了。收件人一栏，多了你的名字。",true)
		"reject":s.trash="";g.fx("paper_offer","door");g.dismiss()
