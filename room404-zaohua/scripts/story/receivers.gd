extends RefCounted
## Receivers own their playback windows. A cut call or tape cannot create testimony.
const B:=preload("res://scripts/story/almanac.gd")
const Bag:=preload("res://scripts/lease/inventory.gd")

static func ready(g)->bool:
	return ("drawing" in g.s.proof or "loan" in g.s.proof) and "blue407" in g.s.proof and "aligned" in g.s.proof

static func missing(g)->String:
	var names:=PackedStringArray()
	if "drawing" not in g.s.proof and "loan" not in g.s.proof:names.append("五〇四的楼层草图或借条")
	if "blue407" not in g.s.proof:names.append("四〇七号蓝章双联通告")
	if "aligned" not in g.s.proof:names.append("与押联叠齐的孙建国错行红票")
	return "、".join(names)

static func phone(g)->void:
	var s:Dictionary=g.s
	if s.night<5:
		g.show("phone","墙上电话","听筒里没电。墙上贴着一张维修单，周五恢复。",[["close","放回听筒"]],"四栋内线　/　维修单")
		g.fx("disconnect","phone")
		return
	if not s.off_hook:g.fx("lift","phone")
	s.off_hook=true
	s.ringing=0.
	s.dial=""
	var rows:Array=[["dial","拨号"],["zero","拨 0 转值班室"]]
	if s.event=="double":rows.push_front(["incoming","接通来电"])
	if s.night==6:
		rows.append(["messages","两条留言"])
		if g.has("qing") and g.has("tape") and not g.has("sent"):rows.append(["send","请许青给小满捎句话"])
	if s.night==7:rows.append(["extensions","四楼分机　%d / 8"%s.confirmed.size()])
	rows.append(["close","放回听筒"])
	g.show("phone","墙上电话","门卫老钱　0　　　市民热线　12345" if s.night>=6 else "值班室　0　　　查号台　114",rows,"幸福小区　/　四栋内线")

static func pad(g)->void:
	var s:Dictionary=g.s
	var rows:Array=[]
	for n:int in [1,2,3,4,5,6,7,8,9,0]:rows.append(["key"+str(n),str(n)])
	rows.append(["erase","退格"])
	rows.append(["call","拨出","",not s.dial.is_empty()])
	rows.append(["phone","返回"])
	g.show("phone","转动拨盘",s.dial if s.dial else "等待拨号",rows,"拨号盘")

static func operator(g)->void:
	var rows:Array=[]
	for i:int in range(1,6):
		if i==4 and g.s.night<6:continue
		rows.append(["dial0"+str(i),str(i)+"　"+["","查送餐","查检修","转护士站","补查旧档","查五楼"][i]])
	rows.append(["phone","返回"])
	g.show("operator","值班室　·　老钱",B.DESK,rows,"0　/　内线")
	g.speak("operator",B.DESK,"phone")

static func extensions(g)->void:
	var rows:Array=[]
	for i:int in range(401,409):
		var num:=str(i)
		rows.append(["dial"+num,num+("　已通话" if num in g.s.confirmed else "　拨通")])
	rows.append(["phone","返回"])
	g.show("operator","四楼分机",""+str(g.s.confirmed.size())+" / 8　　退租前再听他们说句话。",rows,"内线簿")

static func dial(g,num:String)->void:
	var s:Dictionary=g.s
	if s.night<5 or not s.off_hook:return
	g.cancel_receiver_cues()
	g.fx("dial_contact","phone")
	if num=="0":operator(g);return
	var words:=""
	var actor:="operator"
	var pending:=""
	if s.night==7 and num in ["401","402","403","404","405","406","407","408"]:
		words=B.EXTS[num.to_int()-400]
		pending=num
		actor={"401":"aunt","402":"wife","403":"liu","404":"tenant","405":"luo","406":"","407":"operator","408":"elder"}[num]
		if num=="406":g.fx("phone_guard","phone");g.later(1.59,"guard_chalk","phone",true)
		if num=="405":g.fx("desk_iron","phone")
	elif num=="12345":
		actor="hotline"
		if g.has("report"):words="四栋四〇四室，你的举报已受理。周日六点五十五，请在屋里等。"
		elif s.night!=6:words="请在周六值班时携带原件报案。"
		elif not ready(g):words="还差"+missing(g)+"。要原件，有人替你抄过的那份不作数。"
		else:
			words="三件原件齐全。四栋四〇四，举报正式受理。周日六点五十五，我们上门点名。"
			pending="report"
	elif num in B.CALLS and not (num=="04" and s.night<6):
		words=B.CALLS[num]
		pending=num
		actor={"03":"nurse","404":"tenant","504":"elder","403":"liu","10086":"hotline"}.get(num,"operator")
	elif num=="incoming" and s.event=="double":
		actor="liu"
		words="哥们儿，我在公司加班，睡了就别回。你门口怎么会有人？"
		pending="double"
	elif num=="message1":
		actor="mother"
		words="小明，上礼拜你说汤漏了。我套了两层袋，热的，快吃。"
	elif num=="message2":
		actor="mother"
		words="他那个陆是大写的六。找不着没事，明早五点四十我再来。"
	elif num=="send" and g.has("tape") and g.has("qing"):
		words="我替你告诉小满。见着她爸，先叫他数鞋。放心，我一个字都不改。"
		pending="sent"
		actor="qing"
	else:words="您拨的号码未接通。";g.fx("busy_line","phone")
	s.dial=num
	s.pending=pending
	s.busy=clampf(float(words.length())*.125,1.5,9.)
	s.duration=s.busy
	var label:="通话中　·　"+num if num.is_valid_int() else ("许青" if num=="send" else ("小刘" if num=="incoming" else "陆母来电"))
	g.show("call",label,words,[["close","挂断"]],"墙机　/　四栋")
	if actor:g.speak(actor,words,"phone")

static func completed(g)->void:
	var s:Dictionary=g.s
	var key:String=s.pending
	s.pending=""
	match key:
		"01":g.mark("check_1")
		"02":g.mark("check_2")
		"03":g.mark("nurse_call")
		"04":g.proof("blue407","四〇七号双联通告","门卫底联　　蓝圆凹章。周四只留电子香炉。")
		"05":g.mark("chen_call")
		"double":g.mark("check_liu")
		"sent":g.mark("sent");g.proof("sent","许青的便条","已转告小满。叫他数鞋。")
		"report":
			if s.night==6 and ready(g):
				g.mark("report")
				s.report=true
				g.proof("report","市民热线受理回执","四栋 404 室。原件三份核收。周日 06:55 上门点名。")
		"404":
			if s.night<7:g.tension(8)
	if s.night==7 and key.is_valid_int() and int(key) in range(401,409) and key not in s.confirmed:
		s.confirmed.append(key)
		if s.confirmed.size()==8:g.award(18)
	s.log.append(["墙机",s.body])
	s.list=[["extensions","再拨分机"],["close","挂断"]] if s.night==7 else [["phone","再拨一个"],["close","挂断"]]
	s.title="通话结束" if not key=="report" else "市民热线　·　已受理"
	s.duration=0.
	g.revision+=1

static func radio(g,hz:int=0)->void:
	var s:Dictionary=g.s
	g.cancel_receiver_cues()
	g.fx("tuner" if hz else "radio_click","radio")
	g.speak("","","stop")
	s.radio_left=0.
	s.tape_left=0.
	s.duration=0.
	s.radio=hz
	s.broadcast_finished=false
	var text:="老式收音机，刻度盘磨掉了半边。按下预选键，就能切换电台。"
	var station:="床头收音机"
	var rows:Array=[["fm988","98.8　业委会"],["fm875","87.5　旧电台"],["fm404","40.4　短波"],["fm0","关掉电台"],["close","放下"]]
	if hz:station="FM　%.1f"%(hz*.1)
	if s.night==1 and hz:text=B.FM[1]
	elif hz==988:
		text=B.FM[s.night]
		s.radio_left=g.sheet.duration("committee",text)+.34
		s.duration=s.radio_left
		g.speak("committee",text,"radio")
	elif hz==875:
		text=B.NURSE if s.night==3 else (B.CORRECTION if g.has("answered_copy") else B.REWIND)
		if text==B.REWIND:g.later(maxf(.1,g.sheet.duration("station",text)-.62),"reel_drag","radio",true)
		if text==B.CORRECTION:
			s.radio_left=g.sheet.duration("station",text)+.28
			s.duration=s.radio_left
		g.speak("station",text,"radio")
	elif hz==404:
		if s.night!=6:text="刻度转到底，只听到一阵摩擦声。"
		elif not g.has("qing"):text="右边缺了一只压带轮。有人在背面画了一截蓝铅笔。"
		elif "cassette" not in s.proof:text="压带轮装好了。标签是 40，剩下半截在哪儿？"
		elif s.circuits.light:text="灯管的电流把人声盖住了。标签背面写着“关主灯”。"
		else:
			text=B.TAPE
			s.tape_left=14.
			s.duration=14.
			g.speak("bed",text,"tape")
	if hz and not s.tape_left and (hz!=404 or s.circuits.light):g.later(.18,"tuner_lock","radio",true)
	s.station=text
	g.show("radio",station,text,rows,"四栋　/　收听")

static func tv(g,channel:int=0)->void:
	var s:Dictionary=g.s
	var ch:int=channel if channel!=0 else s.channel
	g.speak("","","stop")
	if channel and channel!=s.channel:
		g.fx("channel_cut","tv")
		s.snow_exposure=0.
	var rows:Array=[]
	for i:int in range(1,5):
		rows.append(["ch"+str(i),["","一台　民生","二台　港剧","三台　监控","四台　试播"][i]])
	var text:="此频道尚未开通。"
	if not s.circuits.tv:text="电视没电。右墙电表箱里有单独的电视闸。"
	elif s.event=="drama":
		ch=2
		text="第一〇二集　·　大结局\n非会员观看惊吓，需等待 119 秒。\n屏幕边上的手正一点点伸出来。"
		rows=[["skip_ad","跳过广告"],["turn","移开视线"]]
	elif ch==1:
		text=B.NEWS[s.night]
		if s.night<6:g.speak("station" if s.night in [1,3] else "landlady",text,"tv")
	elif ch==2 and s.night>=2:
		text=B.DRAMA
		g.speak("dramaf",text,"tv")
	elif ch==3 and s.night>=4:
		text="楼道空着。门槛的影子搭在第四级台阶上。"
		if s.visitor:
			text={"copy":"他的右手盘着一只转动的眼球。左手藏在背后，握着一柄沾血的红柄起子。",
				"double":"鞋尖落在门外，影子却朝门里伸。","zhang":"泥水只沾了右脚鞋底，左腿一直没落地。","guard":"红袖章，黑板。鞋底和影子都在。",
				"lu":"楼道里只有一个人。可声音从四面八方传来。"}.get(s.event,"鞋底着地，影子跟着脚走。")
			if s.event=="copy":g.mark("seen")
	elif ch==4 and s.night>=3:
		text="彩条试播卡　·　请勿调节" if s.night==3 else ("样张　　〇三号　陆明" if s.night==4 else "雪花里站着一个人。它正看向我的位置。")
	if s.event!="drama":
		rows.append(["toggle_tv","关闭电视" if s.circuits.tv else "接通电视"])
		rows.append(["close","移开视线"])
	s.channel=ch
	s.program=text
	g.show("tv","电视　/　%02d"%ch,text,rows,"老式显像管")

static func act(g,id:String)->void:
	var s:Dictionary=g.s
	if id.begins_with("key"):
		if s.dial.length()<5:
			s.dial+=id.right(1)
			g.fx("dial_contact","phone")
		pad(g)
	elif id.begins_with("fm"):radio(g,int(id.substr(2)))
	elif id.begins_with("ch"):tv(g,int(id.substr(2)))
	elif id.begins_with("dial") and id.length()>4:dial(g,id.substr(4))
	else:
		match id:
			"phone":g.speak("","","stop");phone(g)
			"dial":s.dial="";pad(g)
			"erase":s.dial=s.dial.left(-1);pad(g)
			"call":dial(g,s.dial)
			"zero":dial(g,"0")
			"incoming","send","message1","message2":dial(g,id)
			"messages":g.show("message","陆母的留言","同一个号码，两通没接的电话。",[["message1","上周六"],["message2","今天"],["phone","返回"]])
			"extensions":extensions(g)
			"toggle_tv":
				g.Room.toggle(g,"tv")
				if s.mode=="room":tv(g)
			"skip_ad":g.fail("尊贵的大冤种","替别人跳过广告，须自行承担会员费。","“我追了一百零二集，就差这十秒！”林晓雪把续费单塞进门缝。")
			"turn":g.dismiss();g.hint("我听见了刘海被拨开的沙沙声。转过身去。")

static func listen(g,dt:float)->void:
	var s:Dictionary=g.s
	if s.radio_left<=0.:return
	s.radio_left=maxf(0.,s.radio_left-dt)
	if s.radio_left>0.:return
	s.broadcast_finished=true
	if s.radio==988:
		g.done("radio")
		g.mark("fm"+str(s.night))
	elif s.radio==875 and g.has("answered_copy") and g.has("cup4") and not g.has("lost"):
		g.award(14)
	s.duration=0.

static func tick(g,dt:float,target:String)->void:
	var s:Dictionary=g.s
	if s.busy>0.:
		s.busy=maxf(0.,s.busy-dt)
		if s.busy==0.:completed(g)
	if s.tape_left>0.:
		s.tape_left=maxf(0.,s.tape_left-dt)
		if s.tape_left==0.:
			s.broadcast_finished=true
			g.mark("tape")
			s.tape_heard=true
			s.duration=0.
			g.fx("tape_end","radio")
			g.proof("tape","十四秒的磁带",B.TAPE)
			if "aligned" in s.proof:g.award(12)
	if s.event=="drama":
		s.ad_left=maxf(0.,s.ad_left-dt)
		if s.page=="" and target not in ["tv","tv_surround"]:s.away+=dt
		else:s.away=0.
		if s.ad_left<=0. and s.away>=1.8:
			s.ad_on_air=false
			g.bond("tv")
			g.mark("fringe")
			g.mark("ad_watched")
			g.finish_event()
			g.note("林晓雪","你这刘海自己剪的吧？左长右短。别回头，最后十秒我替你看。","tv",8.)
			g.fx("tv_occupant","tv")
			g.Diary.teatime(g)
	if s.tv_after and s.circuits.tv and s.channel==4 and (s.page=="tv" or (not s.page and target=="tv")):
		s.snow_exposure+=dt
		if s.snow_exposure>=3.-.00001:
			g.fail("四台留影","凌晨两点后连续直视四台雪花三秒。","人影从显像管里退了出去。留在屏幕里的那一个，穿着你的白衬衫。")
	else:s.snow_exposure=0.
	if s.ringing>0. and not s.off_hook:
		s.ringing+=dt
		if s.ringing>5.:
			s.ringing=1.
			g.fx("wall_ring","phone")
	if s.visitor and not s.visited:
		s.alarm+=dt
		if s.alarm>=13. and not s.page:
			s.alarm=0.
			g.fx(B.KNOCK.get(s.event,"knock_normal"),"door")
