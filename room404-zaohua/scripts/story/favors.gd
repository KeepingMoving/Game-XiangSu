extends RefCounted
## A parcel is an object on the mat. A kind answer can open a second
## interaction, but the player must do the work and pick up the goods.
const Supper:=preload("res://scripts/story/supper.gd")

static func parcel(g)->bool:
	var day:=str(g.s.night)
	if g.has("parcel_"+day) or g.has("collected_"+day):return false
	if g.s.items.noodles or g.s.items.hot:return false
	g.mark("parcel_"+day)
	Supper.provisions(g.s)
	g.later(.38,"paper_offer","door")
	return g.s.stock.packet

static func cigarette_receipt(delivered:bool)->Array:
	var note:="烟收到了。起子的事回头再说。陈福来。"
	if delivered:note+="烟盒底下压着一包面。"
	return ["烟盒上的回执",note]

static func on_return(g,who:String)->void:
	match who:
		"liu":
			if g.has("breakfast"):
				g.mark("draft")
				g.s.trash="ads"
				g.later(.27,"paper_offer","door")
		"chen":
			if g.has("loan"):
				var note:="借用螺丝刀一把，明早归还。五〇四，陈福来。\n纸角粘着块碎花布。"
				if parcel(g):note+="门垫上搁了一包面。"
				g.proof("loan","五〇四借条",note)
			elif g.has("cigarette"):
				var receipt:=cigarette_receipt(parcel(g))
				g.proof("cigarette",receipt[0],receipt[1])
		"meter":
			if _bills_pending(g):
				g.s.trash="ads"
				g.later(.22,"paper_offer","door")
		"zhang":
			if g.has("warn"):
				var note:="张强　尾号 7162。背面洇着几个蓝指印。"
				if parcel(g):note+="\n毛巾裹着一包泡面放回门垫上了。"
				g.proof("towel_tag","沾泥的小票",note)

static func _bills_pending(g)->bool:
	return g.s.night==3 and g.has("unsorted") and not g.has("billed")

static func remove_flyer(g)->void:
	# The nurse's code covers any unfinished meter slips until removed.
	g.s.trash="ads" if g.s.trash=="qr" and _bills_pending(g) else ""

static func on_mat(g)->bool:
	if g.s.trash!="ads":return false
	if _bills_pending(g):
		g.fx("paper_offer","door")
		g.show("draft","两张粘连的电费单","锈钉撬开了，撕走半个户号。\n老李的牛皮纸袋上写着「商用联送水箱，民用联留本户」。里面还装着他值夜的干粮。",
			[["res_bill","留下二一八八"],["biz_bill","留下八〇三一"],["close","先夹回去"]],"抄表底联　/　四栋")
		return true
	if g.s.night!=1 or not g.has("draft") or g.has("draft_returned"):return false
	g.fx("paper_offer","door")
	g.show("draft","转正答辩稿","本月上门 37 户，修复电脑 38 台。\n末页的住户栏空着，地址写着「水箱」。收据背面透出半个陈字。"+("第三十八台，他背到这儿就停了。" if g.has("rehearsal") else "订书机也从门缝里推了进来。"),
		[["cross_ticket","划去空单，改成三十七台"],["keep_ticket","末张另订，添一栏「水箱」"],["close","压在门垫下"]],"四〇三　/　铅笔稿")
	return true

static func bottles(g)->void:
	if g.s.night!=2 or g.s.mode!="room" or g.s.event_index<1:return
	if not "milk" in g.s.proof or g.has("parcel_2") or g.has("collected_2") or g.has("returned"):return
	g.show("draft","奶站退瓶联","鞋里的存根一天两瓶。上面那户从暖气管后面放下一张同号的押条，落款的「来」字也往上挑。\n代收栏盖着「四楼止」。",
		[["pair","合订两联，补上「陈福来」"],["void_pair","照代收章，销掉楼上那联"],["close","夹在杯沿"]],"奶站　/　补录")

static func act(g,id:String)->void:
	var s:Dictionary=g.s
	match id:
		"keep_ticket","cross_ticket":
			if s.night!=1 or not g.has("draft") or g.has("draft_returned"):return
			g.mark("draft_returned")
			s.trash=""
			g.fx("paper_offer","door")
			if id=="keep_ticket":
				g.mark("proofread")
				g.bond("liu")
				var note:="住户栏原来写着陈福来。器材一栏填的是水箱，门牌是 504。"
				if parcel(g):note+="便笺和一包泡面一起推了回来。"
				g.proof("stub","第三十八张报修单",note)
				g.read_note("答辩稿的存根",s.proof.stub[1],"小刘　/　四〇三")
			else:
				g.tension(11)
				g.proof("crossed","裁下的第三十八张","小刘把退回来的白纸折了两折，塞进自己口袋。地上只剩半个“陈”字。")
				g.read_note("漏订的纸角",s.proof.crossed[1],"四〇三　/　废稿")
				g.later(.48,"door_chain","door")
		"res_bill","biz_bill":
			if s.trash!="ads" or not _bills_pending(g):return
			g.mark("billed")
			s.trash=""
			g.fx("paper_offer","door")
			if id=="res_bill":
				var note:="民 404 · 2188　　商 504 · 8031\n水箱那一联给抽走了。"
				if parcel(g):note+="老李把面饼留在了纸袋里。"
				g.proof("meter","老李的抄表底单",note)
				g.read_note("抄表单的存根",s.proof.meter[1],"四栋　/　撕口")
			else:
				g.tension(9)
				g.proof("misfile","电费存根","四〇四　八〇三一。抄表员的名字被锈钉穿了个洞。")
				g.read_note("抄表单的存根",s.proof.misfile[1],"四栋　/　撕口")
		"cloth":
			if s.night!=5 or g.has("warn") or g.has("towel"):return
			g.mark("towel")
			g.fx("clothes","window")
			g.dismiss()
		"curtain":
			s.curtain=not s.curtain
			g.fx("curtain_pull","window")
			g.dismiss()
		"pair","void_pair":
			if s.night!=2 or g.has("returned"):return
			g.mark("returned")
			g.fx("paper_offer","table")
			if id=="pair":
				var note:="陈福来。退瓶两只。押条上粘了根花线，和楼上起子柄的花布同色。"
				if parcel(g):note="陈福来。退瓶两只，折抵一包面。门垫上的包角缝了一针花布，和楼上的起子柄一个花色。"
				g.proof("return_stub","奶站回执",note)
				g.read_note("退瓶联的背面",s.proof.return_stub[1],"奶站　/　补录")
			else:
				g.tension(12)
				g.proof("void_milk","奶站销单","押条上湿漉漉的红字印到了手上。四楼以上，退瓶不计。暖气管里只响了一下。")
				g.read_note("退瓶联的背面",s.proof.void_milk[1],"奶站　/　销单")
				g.later(.55,"pipe_return","ceiling")

static func all_pages(g)->bool:
	for i:int in range(1,7):
		if not g.has("read"+str(i)):return false
	return true
