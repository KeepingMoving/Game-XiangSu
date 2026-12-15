extends RefCounted
## Each observation is a consequence of an act. Paper stays in the folio.
## Passing movement or sound lasts no longer than the reply it accompanies.
const PRINTS:={
	"pipes":["纸边上的水圈","上头回两下，楼下也回两下。陈福来用指甲在湿纸上压了一对月牙。"],
	"badge":["胸牌拓痕","透明套里有两张卡。底下那张贴着玻璃，露出一个“四”字。"],
	"shift_form":["值班表的一角","交班栏里写了我的门牌。没干的墨沾到了手背上。"],
	"dispatch":["西沟误工单","张强把送餐单撕了一半留给我。单号末四位 7162，下面那张招工纸上也印了 7162。"],
	"left_hand":["签收底联","张强用铅笔描了个左手印。手心留白，拇指肚有一圈蓝。"],
	"paper_edge":["快印店裁口","上联没动，底下一张往下错了一行。两个钉孔不在一条线上。"],
	"copy":["陆明压平的纸","指缝下露出两行相同的小字。第一行是收据，第二行是续租。"],
	"fine":["夜巡留底","四栋四层，递烟一支。罚款五十，抄送经手人。"],
	"erase":["五〇四销户联","见证人签完字，住户栏跟着空了。连我这份也一样。"]
}
const SIGNS:={
	"deposit":"隔壁那张押金联，也盖了三次章。",
	"landing":"楼道灯应声亮了。他抬头看了眼门牌。",
	"rehearsal":"他拿拇指压住最后一张。钉孔打偏了。",
	"ticket":"收银时间，23:20。下面夹着张修电脑的工单。",
	"breakfast":"门底多了几张拆过钉的白纸。",
	"goodnight":"脚步声停在四〇三。一沓纸从门缝里抽走了。",
	"echo":"屋里有个人，学会了我的尾音。",
	"laundry":"楼上有一角红布搭在了窗外。",
	"basin":"鞋底的水里，泡着两根白棉线。",
	"leak":"他捏紧了围裙，水滴到了鞋帮上。",
	"address":"他把借条上的“五”又描了一遍。",
	"declined":"对门的门铃响了。借条还在他手上。",
	"bluff":"他收起了借条。墙机的拨盘自己走了一格。",
	"parrot":"我听见她照着我的尾音，又念了一遍。",
	"roster":"她松开了手。胸牌底下，一张卡滑到了地上。",
	"caught":"我摸了摸兜里的借条。纸角还粘着那片花布。",
	"dry":"天花板正好滴下一滴水。",
	"knocks":"门板里面又响了一下。",
	"seen":"他把左手亮给我看了。红柄，没缠布。",
	"tap":"楼上又回了两下。门外的人没动。",
	"package":"他低头去翻箱子，膝盖磕上了门框。",
	"check_1":"听筒挂回墙上。楼下有人打开了值班室的门。",
	"digits":"电话尾号写在外卖单上。最后一个二被水洇开了。",
	"rider_note":"底单贴在粉纸上，两行小字透了过来。",
	"downstairs":"毛巾还在屋里。张强在裤腿上抹了抹手。",
	"call_help":"楼梯下传来老钱那串钥匙的响动。",
	"farewell":"他带走了最后半张底单。",
	"check_liu":"听筒里钉了三十七下。停了一会儿，又钉了一下。",
	"leaked":"听筒里的回声慢了半拍。那个人还在练。",
	"arrival":"空楼道里多了一声很远的报站。",
	"unsealed":"门链还垂着。纸上的手印换了个方向。"
}

static func clear(s:Dictionary)->void:
	s.exchange=[]
	s.impression=""
	s.reply_id=""
	s.change_from=s.vigilance

static func paper(g,key:String)->void:
	if key in PRINTS:
		var sheet:Array=PRINTS[key]
		g.proof(key,sheet[0],sheet[1])
	if key in g.s.proof:g.s.exchange=g.s.proof[key].duplicate()

static func apply(g,action:String)->void:
	var s:Dictionary=g.s
	s.impression=SIGNS.get(action,"")
	if action in PRINTS:paper(g,action)
	match action:
		"loan","cigarette":paper(g,action)
		"warn":paper(g,"towel_tag")
		"lost":paper(g,"erase")
		"seat":paper(g,"lu")
		"bluff":
			g.mark(action)
			g.fx("dial_contact","phone")
		"leaked","rider_note","caught","dry","left_hand","leak","arrival","roster","knocks":
			g.mark(action)
		"check_liu":
			if not g.has("proofread"):s.impression="那边是键盘声。门外却响起了订书机的声音。"
		"call_help":
			g.mark(action)
			g.fx("dial_contact","phone")
			g.later(.82,"door_handle","door")
		"shift_form","dispatch","copy","ticket":
			g.fx("paper_offer","door")
		"return_seal":s.impression="纸上盖了个红戳。退回印签还剩 %d 枚。"%s.seal
		"return":s.impression="单子成了纸屑。清障工具还剩 %d 次。"%s.f.tool_uses
		"fine":g.mark("patrol_fine")

static func recollect(g)->void:
	var s:Dictionary=g.s
	match s.event:
		"chen":
			if s.turn==2:
				if "milk" in s.proof:s.cue="“来”字往上一挑，和鞋里的押条一样。"
				elif "stub" in s.proof:s.cue="我在第三十八张报修单上见过这个签名。"
				elif "crossed" in s.proof:s.cue="姓氏和那张被我裁掉的报修单对得上。后面那两个字呢？"
		"nurse":
			if s.turn==2 and "badge" in s.proof:s.cue="两张胸牌里，有一张贴着我的门牌号。"
		"copy":
			if g.has("seen"):s.cue="他的左手一直藏在身后。露出来一小截红柄。"
			if s.turn==0:
				if g.has("bluff"):s.cue="他把耳朵贴在门上，像在等那部没通线的电话响。"
				elif "void_milk" in s.proof:s.cue="他手里捏着我销掉的那张退瓶联。红字还没干。"
				elif "return_stub" in s.proof or "loan" in s.proof:s.cue="柄尾光秃秃的。一根花线都没有。"
			elif s.turn==1:
				if "pipes" in s.proof:s.cue="我记得纸上那两弯月牙。管子只响了一声。"
				elif g.has("leak") and g.has("dry"):s.cue="两天前还漏了半屋子水。"
			elif s.turn==2 and g.has("knocks"):s.cue="第三下敲门声，从我背后传了过来。"
		"zhang":
			if s.turn==3 and g.has("rider_note"):s.cue="那张招工纸上，也印着七一六二。"
			elif s.turn==3 and g.has("call_help"):s.cue="他靠着门等老钱上楼。"
		"double":
			if s.turn==0 and "dispatch" in s.proof:s.cue="粉纸上的 7162，和张强留下的半张单子一模一样。"
		"lu":
			if s.turn==0 and g.has("leaked"):s.cue="门里那声“听得见吗”，连换气的地方都跟我一样。"
			elif s.turn==4 and g.has("arrival"):s.cue="楼道那头，开往医院的头班车五点四十到站。"

static func allowance(g,base:float)->float:
	# Earned details give time to think. Bad leads take time on later rounds.
	var s:Dictionary=g.s
	if s.event=="copy":
		if s.turn==0 and (g.has("bluff") or "void_milk" in s.proof):return base-.8
		if s.turn>=1 and (g.has("caught") or "pipes" in s.proof):return base+2.
	if s.event=="nurse" and s.turn==2 and "badge" in s.proof:return base+1.5
	if s.event=="double" and "dispatch" in s.proof:return base+2.
	if s.event=="lu":
		if s.turn==0 and g.has("leaked"):return base-.8
		if s.turn==3 and "paper_edge" in s.proof:return base+1.5
	return base
